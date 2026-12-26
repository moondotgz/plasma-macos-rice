import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.draganddrop as DragDrop
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.private.desktopcontainment.folder as Folder

PlasmoidItem {
    id: root

    // Reuse the stock widget's translations.
    readonly property string domain: "plasma_applet_org.kde.plasma.trash"
    property int count: 0
    readonly property bool hasContents: count > 0
    property bool acceptableDrag: false

    // Only real files: ignores web links, app launchers and things already in the trash.
    function trashable(urls) {
        return Array.from(urls).map(u => u.toString()).filter(u => u.startsWith("file:///") && u.length > 8);
    }

    function shellQuote(s) {
        return "'" + s.replace(/'/g, "'\\''") + "'";
    }

    function trashUrls(urls) {
        runner.connectSource("kioclient move " + urls.map(shellQuote).join(" ") + " trash:/");
    }

    function emptyTrash() {
        const pt = Qt.locale().name.startsWith("pt");
        const question = pt ? "Apagar para sempre os itens da lixeira? Isso não pode ser desfeito."
                            : "Permanently delete the items in the trash? This can't be undone.";
        runner.connectSource("kdialog --icon user-trash-full --title " + shellQuote(Plasmoid.title)
            + " --warningcontinuecancel " + shellQuote(question)
            + " --continue-label " + shellQuote(pt ? "Esvaziar" : "Empty")
            + " || exit 0; ktrash6 --empty && { canberra-gtk-play -i trash-empty 2>/dev/null || true; }");
    }

    function openTrash() {
        runner.connectSource("kstart --application org.kde.dolphin --url trash:/");
    }

    Plasmoid.title: i18ndc(domain, "@title the name of the Trash widget", "Trash")
    Plasmoid.icon: hasContents ? "user-trash-full" : "user-trash"
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.onActivated: openTrash()
    toolTipMainText: Plasmoid.title
    toolTipSubText: hasContents
        ? i18ndcp(domain, "@info:status The trash contains this many items in it", "One item", "%1 items", count)
        : i18ndc(domain, "@info:status The trash is empty", "Empty")

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18ndc(root.domain, "@action:inmenu Open the trash", "Open")
            icon.name: "document-open-symbolic"
            onTriggered: root.openTrash()
        },
        PlasmaCore.Action {
            text: i18ndc(root.domain, "@action:inmenu Empty the trash", "Empty")
            icon.name: "trash-empty-symbolic"
            enabled: root.hasContents
            onTriggered: root.emptyTrash()
        },
        PlasmaCore.Action {
            text: i18ndc(root.domain, "@action:inmenu", "Trash Settings…")
            icon.name: "configure-symbolic"
            onTriggered: KCM.KCMLauncher.open("kcm_trash")
        }
    ]

    Component.onCompleted: Plasmoid.removeInternalAction("configure")

    // trash:/ covers the home trash and the trash folders on other drives.
    Folder.FolderModel {
        id: trashModel
        url: "trash:/"
        usedByContainment: false
        showHiddenFiles: true
        previews: false
        onListingCompleted: root.count = rowCount()
    }

    Connections {
        target: trashModel
        function onRowsInserted() { root.count = trashModel.rowCount(); }
        function onRowsRemoved() { root.count = trashModel.rowCount(); }
        function onModelReset() { root.count = trashModel.rowCount(); }
    }

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source, data) => {
            if (data["exit code"] !== 0) {
                console.warn("macostrash: command failed:", data["stderr"]);
            }
            disconnectSource(source);
        }
    }

    preferredRepresentation: fullRepresentation
    fullRepresentation: MouseArea {
        id: mouseArea

        activeFocusOnTab: true
        hoverEnabled: true
        onClicked: Plasmoid.activated()

        Keys.onPressed: event => {
            if ([Qt.Key_Space, Qt.Key_Enter, Qt.Key_Return, Qt.Key_Select].includes(event.key)) {
                Plasmoid.activated();
            }
        }
        Accessible.name: Plasmoid.title
        Accessible.description: root.toolTipSubText
        Accessible.role: Accessible.Button

        DragDrop.DropArea {
            anchors.fill: parent
            preventStealing: true
            onDragEnter: event => root.acceptableDrag = root.trashable(event.mimeData.urls).length > 0
            onDragLeave: root.acceptableDrag = false
            onDrop: event => {
                root.acceptableDrag = false;
                const urls = root.trashable(event.mimeData.urls);
                if (urls.length > 0) {
                    root.trashUrls(urls);
                    event.accept(Qt.MoveAction);
                } else {
                    event.accept(Qt.IgnoreAction); // stops Plasma from adding a widget
                }
            }
        }

        Kirigami.Icon {
            anchors.fill: parent
            source: Plasmoid.icon
            active: mouseArea.containsMouse || root.acceptableDrag
        }

        PlasmaCore.ToolTipArea {
            anchors.fill: parent
            mainText: root.toolTipMainText
            subText: root.toolTipSubText
        }
    }
}
