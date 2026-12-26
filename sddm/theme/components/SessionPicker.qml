import QtQuick
import QtQuick.Controls

// Desktop / window manager picker: shows the current session, click to change it.
Item {
    id: root

    property int currentIndex: sessionModel.lastIndex
    readonly property string currentName: names.count > 0 && names.itemAt(currentIndex) ? names.itemAt(currentIndex).label : ""
    property alias menuOpen: popup.visible
    signal picked()

    function pick(i) {
        currentIndex = i;
        popup.close();
        picked();
    }

    implicitWidth: row.width
    implicitHeight: 22

    // Invisible, only used to look names up by index.
    Repeater {
        id: names
        model: sessionModel
        Item { required property var model; readonly property string label: model.name }
    }

    Row {
        id: row
        spacing: 6
        opacity: area.containsMouse || popup.visible ? 1 : 0.85
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.currentName
            color: "white"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
        Image { width: 22; height: 22; source: "../images/conf.svg"; fillMode: Image.PreserveAspectFit }
    }
    MouseArea {
        id: area
        anchors.fill: row
        hoverEnabled: true
        onClicked: popup.visible ? popup.close() : popup.open()
    }

    Popup {
        id: popup
        x: root.width - width
        y: root.height + 10
        width: 260
        padding: 6
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        background: Rectangle { color: "#e6262628"; radius: 12; border.color: "#33ffffff" }
        contentItem: Column {
            Repeater {
                model: sessionModel
                Rectangle {
                    id: entry
                    required property var model
                    required property int index
                    width: 248
                    height: 32
                    radius: 7
                    color: hover.containsMouse ? "#0a84ff" : "transparent"
                    Image {
                        x: 9
                        anchors.verticalCenter: parent.verticalCenter
                        width: 14; height: 14
                        sourceSize: Qt.size(28, 28)
                        source: "../images/palomita.svg"
                        visible: entry.index === root.currentIndex
                    }
                    Text {
                        anchors { left: parent.left; right: parent.right; leftMargin: 32; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        text: entry.model.name
                        elide: Text.ElideRight
                        color: "white"
                        font.pixelSize: 14
                    }
                    MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: root.pick(entry.index) }
                }
            }
        }
    }
}
