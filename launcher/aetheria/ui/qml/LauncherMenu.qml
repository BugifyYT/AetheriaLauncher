import QtQuick
import Aetheria.Core

// An update of the launcher itself. The modpack has its own page.
Menu {
    id: menu
    panelWidth: 320
    panelHeight: col.height + 36
    readonly property bool failed: Updater.state === "failed"
    readonly property bool busy: Game.phase !== "idle" || Modpack.phase === "working"
    Column {
        id: col
        x: 18; y: 18; width: parent.width - 36
        Label { width: parent.width; font.pixelSize: Theme.large; strong: true; text: menu.failed ? qsTr("The update did not finish") : qsTr("Aetheria Launcher %1").arg(Updater.latest) }
        Item { width: 1; height: 4 }
        Label { width: parent.width; font.pixelSize: Theme.small; color: Theme.textSoft; text: qsTr("You have %1. The modpack is not changed.").arg(Updater.version) }
        Item { width: 1; height: 14 }
        Label {
            width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.3; maximumLineCount: 10
            visible: text !== ""
            textFormat: menu.failed ? Text.PlainText : Text.MarkdownText
            linkColor: Theme.accent
            onLinkActivated: (l) => Shell.openUrl(l)
            text: menu.failed ? Updater.error : Updater.notes.replace(/^\s*[-*] /gm, "\u2022 ").replace(/\n/g, "  \n")
        }
        Item { width: 1; height: 18 }
        Item {
            width: parent.width; height: 28
            Button {
                anchors.right: parent.right
                prominent: true
                visible: Updater.state !== "downloading"
                enabled: Updater.state !== "ready" || !menu.busy
                text: Updater.state !== "ready" ? (menu.failed ? qsTr("Try Again") : qsTr("Update")) : menu.busy ? qsTr("Finish Playing First") : qsTr("Restart and Install")
                label: Updater.state === "ready" ? text : qsTr("Update launcher")
                onClicked: Updater.state === "ready" ? Updater.install() : Updater.download()
            }
            Meter { visible: Updater.state === "downloading"; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 52; progress: Updater.progress }
            Label { visible: Updater.state === "downloading"; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.floor(Updater.progress * 100) + "%"; font.features: { "tnum": 1 } color: Theme.textSoft }
        }
    }
}
