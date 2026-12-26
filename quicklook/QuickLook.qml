import QtQuick
import QtQuick.Window
import QtQuick.Controls as QQC2
import QtMultimedia
import QtQuick.Pdf
import org.kde.kirigami as Kirigami

Window {
    id: win

    readonly property var args: Qt.application.arguments.slice(-3)
    readonly property url file: args[0]
    readonly property string mime: args[1]
    readonly property real bytes: Number(args[2])
    readonly property string name: decodeURIComponent(args[0].split("/").pop())
    readonly property string kind: {
        if (mime === "image/gif") return "gif";
        if (mime.startsWith("image/")) return "image";
        if (mime.startsWith("video/")) return "video";
        if (mime.startsWith("audio/")) return "audio";
        if (mime === "application/pdf") return "pdf";
        const texty = mime.startsWith("text/") || /(json|xml|javascript|x-shellscript|toml|yaml)$/.test(mime);
        return texty && bytes <= 1024 * 1024 ? "text" : "info";
    }
    readonly property real maxW: Screen.width * 0.7
    readonly property real maxH: Screen.height * 0.75
    readonly property int bar: 36
    property size natural: Qt.size(0, 0)
    property bool wasActive: false

    function sizeText(b) {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (b >= 1000 && i < u.length - 1) { b /= 1000; i++; }
        return (i ? b.toFixed(1) : b) + " " + u[i];
    }

    width: kind === "pdf" || kind === "text" ? Math.min(900, maxW) : 520
    height: kind === "pdf" || kind === "text" ? maxH : 260

    title: name
    // Media is shown once its size is known and never enlarged past it, so it opens centred at the right size.
    visible: !["image", "gif", "video"].includes(kind)
    onNaturalChanged: {
        if (natural.width <= 0 || natural.height <= 0) return;
        const fit = Math.min(1, maxW / natural.width, (maxH - bar) / natural.height);
        width = Math.max(360, natural.width * fit);
        height = Math.max(200, natural.height * fit) + bar;
        visible = true;
    }
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint
    onActiveChanged: active ? wasActive = true : wasActive && Qt.quit()

    // Broken or slow files still get a window.
    Timer { interval: 1500; running: true; onTriggered: win.visible = true }

    Shortcut { sequences: ["Space", "Escape"]; onActivated: Qt.quit() }
    Shortcut { sequence: "Return"; onActivated: { Qt.openUrlExternally(win.file); Qt.quit(); } }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.94)
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.18)

        Item {
            id: header
            width: parent.width
            height: win.bar
            DragHandler { target: null; onActiveChanged: if (active) win.startSystemMove() }
            Rectangle {
                x: 12; anchors.verticalCenter: parent.verticalCenter
                width: 13; height: 13; radius: 7; color: "#ff5f57"
                TapHandler { onTapped: Qt.quit() }
            }
            QQC2.Label {
                anchors.centerIn: parent
                width: parent.width - 80
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                textFormat: Text.PlainText
                font.bold: true
                text: win.name
            }
        }

        Loader {
            anchors { fill: parent; topMargin: win.bar; leftMargin: 1; rightMargin: 1; bottomMargin: 10 }
            sourceComponent: ({ image: imageView, gif: gifView, video: mediaView, audio: mediaView,
                                pdf: pdfView, text: textView })[win.kind] ?? infoView
        }
    }

    Component {
        id: imageView
        Image {
            source: win.file
            asynchronous: true
            autoTransform: true
            fillMode: Image.PreserveAspectFit
            // Vectors have no real size, so draw those large; photos keep their own.
            sourceSize: win.mime.startsWith("image/svg") ? Qt.size(800, 800) : undefined
            onStatusChanged: {
                if (status === Image.Ready) win.natural = Qt.size(implicitWidth, implicitHeight);
                else if (status === Image.Error) console.warn("quicklook: cannot show", win.name);
            }
        }
    }
    Component {
        id: gifView
        AnimatedImage {
            source: win.file
            fillMode: Image.PreserveAspectFit
            onStatusChanged: if (status === Image.Ready) win.natural = Qt.size(implicitWidth, implicitHeight)
        }
    }
    Component {
        id: mediaView
        Item {
            MediaPlayer {
                id: player
                source: win.file
                videoOutput: video
                audioOutput: AudioOutput {}
                Component.onCompleted: play()
            }
            VideoOutput {
                id: video
                anchors { fill: parent; bottomMargin: 34 }
                onSourceRectChanged: if (sourceRect.width > 0) win.natural = Qt.size(sourceRect.width, sourceRect.height + 44)
            }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 96; height: 96
                visible: win.kind === "audio"
                source: "audio-x-generic"
            }
            QQC2.Slider {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
                to: Math.max(1, player.duration)
                value: player.position
                onMoved: player.position = value
            }
            TapHandler {
                onTapped: player.playbackState === MediaPlayer.PlayingState ? player.pause() : player.play()
            }
        }
    }
    Component {
        id: pdfView
        PdfMultiPageView {
            clip: true
            document: PdfDocument { source: win.file }
            Component.onCompleted: scaleToWidth(win.width - 48, height)
        }
    }
    Component {
        id: textView
        QQC2.ScrollView {
            QQC2.TextArea {
                id: area
                readOnly: true
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.Wrap
                font.family: "monospace"
                background: null
                Component.onCompleted: {
                    const x = new XMLHttpRequest();
                    x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE) area.text = x.responseText; };
                    x.open("GET", win.file);
                    x.send();
                }
            }
        }
    }
    Component {
        id: infoView
        Row {
            padding: 30
            spacing: 24
            Kirigami.Icon {
                width: 128; height: 128
                source: win.mime === "inode/directory" ? "folder" : win.mime.replace("/", "-")
                fallback: "application-octet-stream"
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: 290
                spacing: 6
                QQC2.Label { width: parent.width; text: win.name; textFormat: Text.PlainText; wrapMode: Text.WrapAnywhere; maximumLineCount: 3; font.bold: true }
                QQC2.Label { text: win.mime; opacity: 0.7 }
                QQC2.Label { text: win.sizeText(win.bytes); opacity: 0.7; visible: win.mime !== "inode/directory" }
            }
        }
    }
}
