import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    Plasmoid.icon: "search-symbolic"
    toolTipMainText: "Spotlight"
    toolTipSubText: ""
    P5Support.DataSource { id: runner; engine: "executable"; onNewData: source => disconnectSource(source) }
    Plasmoid.onActivated: runner.connectSource("vicinae toggle")
    preferredRepresentation: fullRepresentation
    fullRepresentation: MouseArea {
        hoverEnabled: true
        onClicked: Plasmoid.activated()
        Kirigami.Icon { anchors.centerIn: parent; width: 16; height: 16; source: Plasmoid.icon; active: parent.containsMouse }
    }
}
