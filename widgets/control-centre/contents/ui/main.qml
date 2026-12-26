import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.icon: Qt.resolvedUrl("../images/control-centre.svg")
    toolTipMainText: Qt.locale().name.startsWith("pt") ? "Central de Controle" : "Control Centre"
    toolTipSubText: ""
    compactRepresentation: MouseArea {
        onClicked: root.expanded = !root.expanded
        Kirigami.Icon { anchors.centerIn: parent; width: 16; height: 16; source: Plasmoid.icon; isMask: true; color: Kirigami.Theme.textColor }
    }
    fullRepresentation: Panel {
        Layout.minimumWidth: 330
        Layout.preferredWidth: 330
        Layout.maximumWidth: 330
        Layout.minimumHeight: implicitHeight
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        onCloseRequested: root.expanded = false
    }
}
