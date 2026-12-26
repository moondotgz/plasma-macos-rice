import QtQuick
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

Card {
    id: root
    property string title
    property string icon
    property real value // 0 to 1
    signal moved(real value)
    signal iconClicked()

    height: 70

    PC3.Label { x: 14; y: 9; width: parent.width - 28; text: root.title; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }

    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
        height: 24
        radius: 12
        color: Qt.alpha(Kirigami.Theme.textColor, 0.14)
        Rectangle {
            height: parent.height
            width: Math.max(height, parent.width * Math.min(1, root.value))
            radius: 12
            color: "white"
        }
        Kirigami.Icon { x: 5; anchors.verticalCenter: parent.verticalCenter; width: 15; height: 15; source: root.icon; isMask: true; color: "#555" }
        MouseArea {
            anchors.fill: parent
            property bool onIcon: false
            function send(x) { root.moved(Math.max(0, Math.min(1, x / width))); }
            onPressed: mouse => { onIcon = mouse.x < 24; if (!onIcon) send(mouse.x); }
            onPositionChanged: mouse => { onIcon = false; send(mouse.x); }
            onReleased: if (onIcon) root.iconClicked()
            onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
}
