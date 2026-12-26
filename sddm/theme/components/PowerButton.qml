import QtQuick

Image {
    id: root
    property string action // "shutdown", "reboot" or "suspend"
    property string label
    signal clicked()

    width: 22
    height: 22
    sourceSize: Qt.size(44, 44)
    fillMode: Image.PreserveAspectFit
    source: Qt.resolvedUrl("../images/system-" + action + (area.pressed ? "-pressed" : area.containsMouse ? "-hover" : "") + ".svg")

    Text {
        anchors { top: parent.bottom; topMargin: 8; right: parent.right }
        visible: area.containsMouse
        text: root.label
        color: "white"
        font.pixelSize: 14
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
