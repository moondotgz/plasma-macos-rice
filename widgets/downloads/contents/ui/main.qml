import QtQuick
import QtQuick.Layouts
import QtCore
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as Notifications
import org.kde.private.desktopcontainment.folder as Folder

PlasmoidItem {
    id: root

    readonly property string folderUrl: StandardPaths.writableLocation(StandardPaths.DownloadLocation).toString()
    property int jobCount: 0
    property int percent: 0
    property var activeJobs: []
    signal finished()

    Plasmoid.icon: "folder-downloads"
    toolTipMainText: "Downloads"
    toolTipSubText: jobCount > 0 ? percent + "%" : ""

    function openFolder() {
        runner.connectSource("kstart --application org.kde.dolphin --url '" + folderUrl.replace(/'/g, "%27") + "'");
    }

    // Anything saving into Downloads, plus browser downloads saved elsewhere. Ordinary file copies don't count.
    function isDownload(entry, details) {
        const dest = String(details?.effectiveDestUrl || details?.destUrl || "");
        return dest.startsWith(folderUrl + "/") || dest === folderUrl
            || /zen|firefox|chrom|brave|vivaldi|opera|edge|helium|browser/i.test(entry ?? "");
    }

    function recount() {
        let n = 0, sum = 0, list = [];
        for (let i = 0; i < tracker.count; i++) {
            const j = tracker.objectAt(i);
            if (j && j.active) { n++; sum += j.percentage; list.push(j); }
        }
        if (n < jobCount) finished();
        if (list.length !== activeJobs.length || list.some((j, i) => j !== activeJobs[i])) activeJobs = list;
        jobCount = n;
        percent = n ? Math.round(sum / n) : 0;
    }

    P5Support.DataSource { id: runner; engine: "executable"; onNewData: source => disconnectSource(source) }

    Notifications.Notifications {
        id: jobs
        showNotifications: false
        showJobs: true
        showExpired: false
        showDismissed: true
    }

    Instantiator {
        id: tracker
        model: jobs
        delegate: QtObject {
            required property var model
            required property int index
            readonly property int row: index
            readonly property int percentage: model.percentage ?? 0
            readonly property bool killable: model.killable ?? false
            readonly property string name: decodeURIComponent(String(model.jobDetails?.effectiveDestUrl || model.jobDetails?.destUrl || "").split("/").pop()) || model.summary || ""
            readonly property bool active: model.jobState !== Notifications.Notifications.JobStateStopped
                && root.isDownload(model.desktopEntry, model.jobDetails)
            onPercentageChanged: root.recount()
            onActiveChanged: root.recount()
        }
        onObjectAdded: Qt.callLater(root.recount)
        onObjectRemoved: Qt.callLater(root.recount)
    }

    Folder.FolderModel {
        id: folderModel
        url: root.folderUrl
        usedByContainment: false
        previews: false
        sortMode: 2 // modified
        sortDesc: true
        sortDirsFirst: false
    }

    preferredRepresentation: fullRepresentation
    fullRepresentation: MouseArea {
        id: compact
        readonly property int divider: 15
        Layout.minimumWidth: height + divider
        Layout.preferredWidth: height + divider
        Layout.maximumWidth: height + divider
        hoverEnabled: true
        // Clicking the icon while the fan is open takes focus from it first, which already closes it.
        onClicked: fan.open ? fan.close() : Date.now() - fan.closedAt > 300 && fan.show()

        Fan {
            id: fan
            visualParent: icon
            files: folderModel
            activeJobs: root.activeJobs
            onOpenFolder: root.openFolder()
            onCancelJob: row => jobs.killJob(jobs.index(row, 0))
        }

        Rectangle {
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: parent.height * 0.85
            color: "white"
            opacity: 0.35
        }

        Kirigami.Icon {
            id: icon
            x: compact.divider
            y: -2 + bounce.offset
            width: parent.height
            height: width
            source: Plasmoid.icon
            active: compact.containsMouse
        }

        Rectangle {
            visible: root.jobCount > 0
            anchors { horizontalCenter: icon.horizontalCenter; bottom: icon.bottom; bottomMargin: 8 }
            width: icon.width * 0.74
            height: 7
            radius: 4
            color: "#cc1c1c1e"
            border.color: "#66ffffff"
            Rectangle {
                x: 1.5; y: 1.5
                height: parent.height - 3
                width: Math.max(height, (parent.width - 3) * root.percent / 100)
                radius: 3
                color: "white"
                Behavior on width { NumberAnimation { duration: 200 } }
            }
        }

        // One dock bounce when a download ends.
        QtObject { id: bounce; property real offset: 0 }
        SequentialAnimation {
            id: jump
            NumberAnimation { target: bounce; property: "offset"; to: -14; duration: 180; easing.type: Easing.OutQuad }
            NumberAnimation { target: bounce; property: "offset"; to: 0; duration: 450; easing.type: Easing.OutBounce }
        }
        Connections { target: root; function onFinished() { jump.restart(); } }
    }
}
