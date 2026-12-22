import QtQuick
import Aetheria.Core

// Everything about updating the app itself. Never mentions mods.
Popover {
    id: pop
    panelWidth: 360
    panelHeight: col.height + 40
    Column {
        id: col
        x: 20; y: 20; width: parent.width - 40
        Label { width: parent.width; font.pixelSize: 18; strong: true
            text: Updater.state === "failed" ? qsTr("The update did not finish") : qsTr("Launcher %1").arg(Updater.latest) }
        Item { width: 1; height: 8 }
        Label { width: parent.width; font.pixelSize: 13; color: Theme.creamSoft; wrapMode: Text.WordWrap; lineHeight: 1.35
            text: qsTr("An update for this app, you have %1. Your modpack is not touched.").arg(Updater.version) }
        Item { width: 1; height: 14 }
        Label {
            width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.4; maximumLineCount: 9
            visible: text !== ""
            textFormat: Text.MarkdownText
            linkColor: Theme.roof
            onLinkActivated: (l) => Shell.openUrl(l)
            text: Updater.state === "failed" ? Updater.error : Updater.notes
            color: Updater.state === "failed" ? Theme.ember : Theme.cream
        }
        Item { width: 1; height: 20 }
        Item {
            width: parent.width; height: 38
            Button {
                tone: "roof"; width: parent.width
                visible: Updater.state !== "downloading"
                enabled: Updater.state !== "ready" || (Game.phase === "idle" && Modpack.phase !== "working")
                text: Updater.state === "ready" ? (enabled ? qsTr("Restart and install") : qsTr("Finish playing first")) : Updater.state === "failed" ? qsTr("Try again") : qsTr("Update launcher")
                onClicked: Updater.state === "ready" ? Updater.install() : Updater.download()
            }
            Item {
                anchors.fill: parent
                visible: Updater.state === "downloading"
                Label { text: qsTr("Downloading, %1%").arg(Math.floor(Updater.progress * 100)); font.features: { "tnum": 1 } }
                Rectangle { y: 28; width: parent.width; height: 4; radius: 2; color: Theme.roofDeep
                    Rectangle { height: 4; radius: 2; color: Theme.roof; width: parent.width * Updater.progress; Behavior on width { NumberAnimation { duration: Theme.base } } } }
            }
        }
    }
}
