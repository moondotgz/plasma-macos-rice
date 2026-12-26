import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kitemmodels as KItemModels
import org.kde.kirigami as Kirigami

// macOS "fan": files spring out of the dock icon along a curve.
PlasmaCore.Dialog {
    id: fan

    required property var files
    required property var activeJobs // running downloads, shown closest to the dock
    property bool open: false
    property double closedAt: 0
    property bool dragging: false
    signal openFolder()
    signal cancelJob(int row)

    readonly property int step: 64
    readonly property int maxItems: Math.max(3, Math.min(10, Math.floor((Screen.height - 260) / step)))
    readonly property int fileSlots: Math.max(1, maxItems - activeJobs.length)
    readonly property int total: activeJobs.length + shown.count + 1

    backgroundHints: PlasmaCore.Dialog.NoBackground
    location: Plasmoid.location
    hideOnWindowDeactivate: false
    flags: Qt.WindowStaysOnTopHint

    function show() {
        limited.invalidateFilter();
        closing.stop();
        visible = true;
        requestActivate();
        Qt.callLater(() => fan.open = true);
    }
    function close() {
        if (!open) return;
        open = false;
        closedAt = Date.now();
        closing.restart();
    }
    onActiveChanged: if (!active && open && !dragging) close()

    property Timer closing: Timer { interval: 330; onTriggered: fan.visible = false }

    property KItemModels.KSortFilterProxyModel limited: KItemModels.KSortFilterProxyModel {
        id: limited
        sourceModel: fan.files
        filterRowCallback: (row, parent) => row < fan.fileSlots
    }
    onFileSlotsChanged: limited.invalidateFilter()

    mainItem: Item {
        id: stage
        width: 660
        height: fan.step * (fan.maxItems + 1) + 100
        focus: true
        Keys.onEscapePressed: fan.close()

        MouseArea { anchors.fill: parent; onClicked: fan.close() }

        Repeater {
            model: fan.activeJobs
            FanItem {
                required property var modelData
                required property int index
                slot: index
                label: modelData.percentage + "% · " + modelData.name
                icon: "folder-download"
                progress: modelData.percentage
                cancellable: modelData.killable
                onCancelled: fan.cancelJob(modelData.row)
            }
        }
        Repeater {
            id: shown
            model: fan.limited
            FanItem {
                required property var model
                required property int index
                slot: fan.activeJobs.length + index
                label: model.fileName || model.display || ""
                icon: model.decoration
                url: String(model.url || "")
                onActivated: { fan.files.run(index); fan.close(); }
                onDraggingChanged: { fan.dragging = dragging; if (!dragging) fan.close(); }
            }
        }
        FanItem {
            slot: fan.activeJobs.length + shown.count
            label: Qt.locale().name.startsWith("pt") ? "Abrir no Finder" : "Open in Finder"
            icon: "go-next-symbolic"
            round: true
            onActivated: { fan.openFolder(); fan.close(); }
        }
    }

    component FanItem: Item {
        id: item
        property int slot
        property string label
        property var icon
        property string url
        property int progress: -1
        property bool cancellable: false
        property bool round: false
        readonly property alias dragging: drag.active
        signal activated()
        signal cancelled()

        property real t: 0 // 0 in the dock, 1 in place; overshoots for the spring
        readonly property real pos: (slot + 0.5) * t
        readonly property real angle: Math.atan(2 * 1.15 * pos / fan.step) * 180 / Math.PI

        width: 52
        height: 52
        x: stage.width / 2 - width / 2 + 1.15 * pos * pos + Math.sin(Math.min(1, t) * Math.PI) * -46
        y: stage.height - height / 2 - fan.step * pos - 20
        z: 100 - slot
        rotation: angle + (1 - t) * -200
        scale: 0.25 + 0.75 * Math.min(1.1, t)
        opacity: Math.min(1, t * 3)

        states: State { name: "out"; when: fan.open; PropertyChanges { item.t: 1 } }
        transitions: [
            Transition {
                to: "out"
                SequentialAnimation {
                    PauseAnimation { duration: item.slot * 24 }
                    NumberAnimation { property: "t"; duration: 480; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
                }
            },
            Transition {
                from: "out"
                SequentialAnimation {
                    PauseAnimation { duration: Math.max(0, fan.total - item.slot) * 8 }
                    NumberAnimation { property: "t"; duration: 210; easing.type: Easing.InCubic }
                }
            }
        ]

        Rectangle {
            id: pill
            anchors { right: parent.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            width: Math.min(230, name.implicitWidth) + 22 + (item.cancellable ? 20 : 0)
            height: 27
            radius: 14
            antialiasing: true
            color: hover.hovered ? "#0a84ff" : "#e62a2a2e"
            border.color: "#30ffffff"
            opacity: Math.max(0, (item.t - 0.6) / 0.4)
            Text {
                id: name
                x: 11
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(230, implicitWidth)
                text: item.label
                textFormat: Text.PlainText
                elide: Text.ElideMiddle
                renderType: Text.QtRendering // stays smooth when tilted
                antialiasing: true
                color: "white"
                font.weight: Font.Medium
            }
            Text {
                visible: item.cancellable
                anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
                text: "✕"
                color: "white"
                TapHandler { onTapped: item.cancelled() }
            }
        }

        Rectangle { anchors.fill: parent; visible: item.round; radius: width / 2; color: hover.hovered ? "#0a84ff" : "#e62a2a2e"; border.color: "#30ffffff" }
        Kirigami.Icon {
            anchors { fill: parent; margins: item.round ? 14 : 0 }
            source: item.icon
            isMask: item.round
            color: "white"
            visible: picture.status !== Image.Ready
        }
        Image {
            id: picture
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(156, 156)
            smooth: true
            source: /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(item.label) ? item.url : ""
        }
        Rectangle {
            visible: item.progress >= 0
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
            width: 42; height: 7; radius: 4
            color: "#cc1c1c1e"
            border.color: "#66ffffff"
            Rectangle { x: 1.5; y: 1.5; height: 4; radius: 2; width: Math.max(4, 39 * item.progress / 100); color: "white" }
        }

        // Covers icon and label, so both can be clicked or dragged.
        Item {
            x: -pill.width - 12
            width: pill.width + 12 + item.width
            height: parent.height
            z: item.cancellable ? -1 : 1
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: item.activated() }
            DragHandler { id: drag; target: null; enabled: item.url !== "" }
        }
        Drag.active: drag.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
        Drag.mimeData: ({ "text/uri-list": item.url })
    }
}
