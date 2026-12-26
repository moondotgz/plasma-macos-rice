import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.sessions as Sessions
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.coreaddons as KCoreAddons

PlasmoidItem {
    id: root

    Plasmoid.icon: "start-here-kde-symbolic"
    toolTipMainText: ""
    toolTipSubText: ""

    // English by default, Portuguese when the system is.
    function tr(en, pt) { return Qt.locale().name.startsWith("pt") ? pt : en; }

    Sessions.SessionManagement { id: session }
    KCoreAddons.KUser { id: user }
    P5Support.DataSource { id: runner; engine: "executable"; onNewData: source => disconnectSource(source) }

    function run(what) {
        root.expanded = false;
        switch (what) {
        case "about": runner.connectSource("kstart --application org.kde.kinfocenter"); break;
        case "settings": runner.connectSource("kstart --application systemsettings"); break;
        case "store": runner.connectSource("kstart --application org.kde.discover"); break;
        case "kill": runner.connectSource("qdbus6 org.kde.KWin /KWin org.kde.KWin.killWindow"); break;
        case "sleep": session.suspend(); break;
        case "restart": session.requestReboot(); break;
        case "shutdown": session.requestShutdown(); break;
        case "lock": session.lock(); break;
        case "logout": session.requestLogout(); break;
        }
    }

    readonly property var entries: [
        { text: tr("About This Mac", "Sobre Este Mac"), id: "about" },
        null,
        { text: tr("System Settings…", "Ajustes do Sistema…"), id: "settings" },
        { text: "App Store…", id: "store" },
        null,
        { text: tr("Force Quit…", "Forçar Encerrar…"), id: "kill" },
        null,
        { text: tr("Sleep", "Repouso"), id: "sleep" },
        { text: tr("Restart…", "Reiniciar…"), id: "restart" },
        { text: tr("Shut Down…", "Desligar…"), id: "shutdown" },
        null,
        { text: tr("Lock Screen", "Bloquear Tela"), id: "lock" },
        { text: tr("Log Out ", "Encerrar Sessão de ") + (user.fullName || user.loginName) + "…", id: "logout" }
    ]

    fullRepresentation: Item {
        Layout.minimumWidth: 250
        Layout.preferredWidth: 250
        Layout.maximumWidth: 250
        Layout.minimumHeight: list.implicitHeight
        Layout.preferredHeight: list.implicitHeight
        Layout.maximumHeight: list.implicitHeight

        Column {
            id: list
            width: parent.width
            Repeater {
                model: root.entries
                Item {
                    id: row
                    required property var modelData
                    width: list.width
                    height: modelData ? 26 : 11
                    Rectangle {
                        visible: !row.modelData
                        anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter }
                        height: 1
                        color: Kirigami.Theme.textColor
                        opacity: 0.15
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        visible: row.modelData && area.containsMouse
                        color: "#0a84ff"
                    }
                    PC3.Label {
                        visible: !!row.modelData
                        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                        text: row.modelData?.text ?? ""
                        color: area.containsMouse ? "white" : Kirigami.Theme.textColor
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        enabled: !!row.modelData
                        hoverEnabled: true
                        onClicked: root.run(row.modelData.id)
                    }
                }
            }
        }
    }
}
