import QtQuick
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// Round button that switches something, with a label that opens its settings.
Item {
    id: root
    property bool on
    property string icon
    property string title
    property string status
    property color onColor: "#0a84ff"
    signal toggled()
    signal openSettings()

    height: 40

    Rectangle {
        id: circle
        width: 34; height: 34; radius: 17
        anchors.verticalCenter: parent.verticalCenter
        color: root.on ? root.onColor : Qt.alpha(Kirigami.Theme.textColor, 0.16)
        Behavior on color { ColorAnimation { duration: 150 } }
        scale: press.pressed ? 0.92 : 1
        Kirigami.Icon { anchors.centerIn: parent; width: 18; height: 18; source: root.icon; isMask: true; color: root.on ? "white" : Kirigami.Theme.textColor }
        MouseArea { id: press; anchors.fill: parent; onClicked: root.toggled() }
    }
    Column {
        anchors { left: circle.right; leftMargin: 9; right: parent.right; verticalCenter: parent.verticalCenter }
        PC3.Label { width: parent.width; text: root.title; font.weight: Font.DemiBold; elide: Text.ElideRight }
        PC3.Label { width: parent.width; text: root.status; visible: text !== ""; font.pointSize: Kirigami.Theme.smallFont.pointSize; opacity: 0.65; elide: Text.ElideRight; textFormat: Text.PlainText }
    }
    MouseArea { anchors { fill: parent; leftMargin: 40 } onClicked: root.openSettings() }
}
