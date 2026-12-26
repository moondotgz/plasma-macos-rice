import QtQuick
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.networkmanagement as NM
import org.kde.plasma.private.volume as Volume
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.private.sessions as Sessions
import org.kde.notificationmanager as Notifications
import org.kde.bluezqt as BluezQt
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

Item {
    id: panel
    signal closeRequested()

    implicitWidth: 330
    implicitHeight: content.implicitHeight

    readonly property int gap: 10
    readonly property real half: (width - gap) / 2
    readonly property var sink: Volume.PreferredDevice.sink
    readonly property var player: mpris.currentPlayer
    readonly property string wifiName: netStatus.activeConnections.split("\n").find(l => /wi-?fi|wireless|sem fio/i.test(l))?.replace(/^.*?(conectado a|connected to)\s+/i, "") ?? ""
    readonly property var bt: BluezQt.Manager
    readonly property bool btOn: bt.bluetoothOperational
    readonly property bool dnd: { const d = notif.notificationsInhibitedUntil; return !isNaN(d) && d > new Date(); }

    // English by default, Portuguese when the system is.
    function tr(en, pt) { return Qt.locale().name.startsWith("pt") ? pt : en; }
    function kcm(name) { panel.closeRequested(); KCM.KCMLauncher.openSystemSettings(name); }
    function run(cmd) { panel.closeRequested(); runner.connectSource(cmd); }

    NM.Handler { id: nm }
    NM.EnabledConnections { id: enabled }
    NM.NetworkStatus { id: netStatus }
    Mpris.Mpris2Model { id: mpris }
    Sessions.SessionManagement { id: session }
    Notifications.Settings { id: notif }
    Brightness.ScreenBrightnessControl { id: screens; isSilent: true }
    P5Support.DataSource { id: runner; engine: "executable"; onNewData: source => disconnectSource(source) }

    Column {
        id: content
        width: parent.width
        spacing: panel.gap

        Row {
            spacing: panel.gap

            Card {
                width: panel.half
                height: 148
                Column {
                    anchors { fill: parent; margins: 10 }
                    spacing: 4
                    Toggle {
                        width: parent.width
                        title: "Wi-Fi"
                        icon: "network-wireless-symbolic"
                        on: enabled.wirelessEnabled
                        status: !on ? panel.tr("Off", "Desativado") : panel.wifiName || panel.tr("Not connected", "Não conectado")
                        onToggled: nm.enableWireless(!on)
                        onOpenSettings: panel.kcm("kcm_networkmanagement")
                    }
                    Toggle {
                        width: parent.width
                        title: "Bluetooth"
                        icon: "network-bluetooth-symbolic"
                        on: panel.btOn
                        status: !on ? panel.tr("Off", "Desativado") : panel.bt.connectedDevices.length === 1 ? panel.bt.connectedDevices[0].name
                            : panel.bt.connectedDevices.length > 1 ? panel.bt.connectedDevices.length + panel.tr(" devices", " dispositivos") : panel.tr("On", "Ativado")
                        onToggled: {
                            const enable = !on;
                            panel.bt.bluetoothBlocked = !enable;
                            panel.bt.adapters.forEach(a => a.powered = enable);
                        }
                        onOpenSettings: panel.kcm("kcm_bluetooth")
                    }
                    Toggle {
                        width: parent.width
                        title: panel.tr("Focus", "Foco")
                        icon: "notifications-disabled-symbolic"
                        onColor: "#5e5ce6"
                        on: panel.dnd
                        status: on ? panel.tr("Do Not Disturb", "Não perturbe") : panel.tr("Off", "Desativado")
                        onToggled: {
                            if (on) {
                                notif.notificationsInhibitedUntil = undefined;
                                notif.revokeApplicationInhibitions();
                            } else {
                                const d = new Date();
                                d.setFullYear(d.getFullYear() + 1);
                                notif.notificationsInhibitedUntil = d;
                            }
                            notif.save();
                        }
                        onOpenSettings: panel.kcm("kcm_notifications")
                    }
                }
            }

            Card {
                width: panel.half
                height: 148
                clip: true
                Row {
                    x: 12; y: 12
                    spacing: 9
                    Rectangle {
                        width: 48; height: 48; radius: 9
                        color: Qt.alpha(Kirigami.Theme.textColor, 0.12)
                        clip: true
                        Kirigami.Icon { anchors.centerIn: parent; width: 26; height: 26; source: panel.player?.iconName || "emblem-music-symbolic"; visible: art.status !== Image.Ready }
                        Image { id: art; anchors.fill: parent; source: panel.player?.artUrl ?? ""; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(96, 96) }
                    }
                }
                Column {
                    anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 12 }
                    y: 65
                    PC3.Label { width: parent.width; text: panel.player?.track || panel.tr("Not playing", "Nada tocando"); font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
                    PC3.Label { width: parent.width; text: panel.player?.artist ?? ""; opacity: 0.65; font.pointSize: Kirigami.Theme.smallFont.pointSize; elide: Text.ElideRight; textFormat: Text.PlainText }
                }
                Row {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
                    spacing: 20
                    enabled: !!panel.player
                    opacity: enabled ? 1 : 0.35
                    Repeater {
                        model: [
                            { icon: "media-skip-backward-symbolic", act: "Previous" },
                            { icon: "", act: "PlayPause" },
                            { icon: "media-skip-forward-symbolic", act: "Next" }
                        ]
                        Kirigami.Icon {
                            required property var modelData
                            width: 20; height: 20
                            source: modelData.icon || (panel.player?.playbackStatus === Mpris.PlaybackStatus.Playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic")
                            active: mediaArea.containsMouse
                            MouseArea { id: mediaArea; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: panel.player[parent.modelData.act]() }
                        }
                    }
                }
            }
        }

        Repeater {
            model: screens.isBrightnessAvailable ? screens.displays : null
            SliderCard {
                required property var model
                width: content.width
                title: model.label ? panel.tr("Display: ", "Tela: ") + model.label : panel.tr("Display", "Tela")
                icon: "brightness-high-symbolic"
                value: model.maxBrightness > 0 ? model.brightness / model.maxBrightness : 0
                onMoved: v => screens.setBrightness(model.displayName, Math.max(1, Math.round(v * model.maxBrightness)))
            }
        }

        SliderCard {
            width: parent.width
            title: panel.sink ? panel.tr("Sound: ", "Som: ") + panel.sink.description : panel.tr("Sound", "Som")
            icon: !panel.sink || panel.sink.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
            value: panel.sink && !panel.sink.muted ? panel.sink.volume / 65536 : 0
            onMoved: v => { if (panel.sink) { panel.sink.muted = false; panel.sink.volume = Math.round(v * 65536); } }
            onIconClicked: if (panel.sink) panel.sink.muted = !panel.sink.muted
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 16
            Repeater {
                model: [
                    { icon: "camera-photo-symbolic", tip: panel.tr("Screenshot", "Captura de tela"), act: () => panel.run("spectacle --region") },
                    { icon: "accessories-calculator-symbolic", tip: panel.tr("Calculator", "Calculadora"), act: () => panel.run("kstart --application org.kde.kcalc") },
                    { icon: "system-lock-screen-symbolic", tip: panel.tr("Lock screen", "Bloquear tela"), act: () => { panel.closeRequested(); session.lock(); } },
                    { icon: "configure-symbolic", tip: panel.tr("Settings", "Ajustes"), act: () => panel.run("kstart --application systemsettings") }
                ]
                Card {
                    required property var modelData
                    width: 46; height: 46; radius: 23
                    color: Qt.alpha(Kirigami.Theme.textColor, small.containsMouse ? 0.2 : 0.09)
                    Kirigami.Icon { anchors.centerIn: parent; width: 20; height: 20; source: parent.modelData.icon }
                    MouseArea { id: small; anchors.fill: parent; hoverEnabled: true; onClicked: parent.modelData.act() }
                    PC3.ToolTip.text: modelData.tip
                    PC3.ToolTip.visible: small.containsMouse
                    PC3.ToolTip.delay: 600
                }
            }
        }
    }
}
