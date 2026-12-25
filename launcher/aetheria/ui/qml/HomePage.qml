import QtQuick
import Aetheria.Core

// The realm above, and on the shelf below it the one thing to do next.
Item {
    id: home
    property bool open: true
    signal signInRequested()
    anchors.fill: parent
    enabled: open
    visible: opacity > 0
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: home.open ? Theme.base : 80 } }
    function busyAt(x, y) { return false }

    readonly property bool working: Modpack.phase === "working"
    readonly property bool absent: Modpack.phase === "absent"
    readonly property bool preparing: Game.phase === "preparing"
    readonly property bool running: Game.phase === "running"
    readonly property bool idle: !working && !preparing && !running
    readonly property bool offer: idle && Modpack.phase === "ready" && Modpack.updateAvailable
    readonly property real progress: working ? Modpack.progress : preparing && Game.progress >= 0 ? Game.progress : -1
    readonly property int recents: absent ? 0 : Math.min(width < 780 ? 2 : 3, Library.worlds.length)

    function size(b) { return b >= 1073741824 ? qsTr("%1 GB").arg((b / 1073741824).toFixed(1)) : qsTr("%1 MB").arg(Math.max(1, Math.round(b / 1048576))) }
    function clock(s) {
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, two = (n) => String(n).padStart(2, "0")
        return (h > 0 ? h + ":" + two(m) : m) + ":" + two(s % 60)
    }
    function play(world) {
        if (Accounts.count === 0) home.signInRequested()
        else if (world) Game.playWorld(world)
        else Game.play()
    }

    Stage {
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: shelf.top }
        clip: true
        live: home.open
        life: home.absent ? 0 : home.working && Modpack.job === "install" ? 0.04 + 0.96 * Modpack.progress : 1
        dim: home.running ? 0.4 : 0
    }

    Rectangle {
        id: shelf
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 128 + (home.recents > 0 ? 77 : 0)
        color: Theme.window

        Rectangle { // the horizon doubles as the progress line
            width: parent.width; height: 3
            color: Theme.control
            opacity: home.progress >= 0 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.base } }
            Rectangle {
                height: parent.height
                width: parent.width * Math.max(0, home.progress)
                color: Theme.accent
                Behavior on width { enabled: home.progress > 0; NumberAnimation { duration: Theme.still ? 0 : 400; easing.type: Easing.OutCubic } }
            }
        }

        Column {
            anchors { left: parent.left; leftMargin: Theme.margin; right: act.left; rightMargin: 24 }
            y: 20
            spacing: 8
            Wordmark { built: home.working && Modpack.job === "install" ? Modpack.progress : home.absent ? 0 : 1 }
            Label {
                id: line
                width: parent.width
                color: Theme.textSoft
                font.features: { "tnum": 1 }
                readonly property string want: home.working ? Modpack.statusText
                    : home.running ? (Game.playerName !== "" ? qsTr("%1 is playing, %2").arg(Game.playerName).arg(home.clock(Game.elapsed)) : qsTr("Playing, %1").arg(home.clock(Game.elapsed)))
                    : home.preparing ? Game.statusText
                    : home.absent ? (Modpack.latestVersion !== "" ? qsTr("Minecraft %1 with %2 mods. The modpack is %3, plus the game itself.").arg(Modpack.mcVersion).arg(Modpack.modCount).arg(home.size(Modpack.downloadSize)) : Modpack.checkError !== "" ? Modpack.checkError : qsTr("Looking for the modpack"))
                    : home.offer ? (Modpack.changelog !== "" ? Modpack.changelog : qsTr("Modpack %1 is ready").arg(Modpack.latestVersion))
                    : Game.played !== "" ? qsTr("Modpack %1, Minecraft %2, played for %3").arg(Modpack.version).arg(Modpack.mcVersion).arg(Game.played)
                    : qsTr("Modpack %1, Minecraft %2").arg(Modpack.version).arg(Modpack.mcVersion)
                Component.onCompleted: text = want
                onWantChanged: { // numbers tick in place, a new subject fades over
                    const shape = (t) => t.replace(/[\d.:]+/g, "#")
                    if (Theme.still || shape(want) === shape(text)) text = want; else swap.restart()
                }
                SequentialAnimation {
                    id: swap
                    NumberAnimation { target: line; property: "opacity"; to: 0; duration: 90 }
                    ScriptAction { script: line.text = line.want }
                    NumberAnimation { target: line; property: "opacity"; to: 1; duration: 160 }
                }
            }
        }

        Row {
            id: act
            anchors { right: parent.right; rightMargin: Theme.margin }
            y: 38; height: 40
            spacing: 20
            Link { visible: home.offer; anchors.verticalCenter: parent.verticalCenter; text: qsTr("Play Without Updating"); onClicked: home.play() }
            Link { visible: home.running; anchors.verticalCenter: parent.verticalCenter; text: qsTr("Game Log"); onClicked: Game.openPage("console") }
            Label { visible: home.progress >= 0; anchors.verticalCenter: parent.verticalCenter; text: Math.floor(Math.max(0, home.progress) * 100) + "%"; font.pixelSize: Theme.large; font.weight: Font.Medium; font.features: { "tnum": 1 } }
            Button {
                big: true; visible: !home.idle && (!home.working || Modpack.canCancel)
                text: home.running ? qsTr("Stop") : qsTr("Cancel")
                onClicked: home.working ? Modpack.cancel() : Game.stop()
            }
            Button {
                id: main
                big: true; prominent: true; visible: home.idle
                icon: home.absent || home.offer ? "download" : "play"
                text: home.absent ? qsTr("Install") : home.offer ? qsTr("Update to %1").arg(Modpack.latestVersion) : qsTr("Play")
                onClicked: home.absent ? Modpack.install() : home.offer ? Modpack.update() : home.play()
            }
        }

        Rectangle { visible: home.recents > 0; x: Theme.margin; y: 128; width: parent.width - 2 * x; height: 1; color: Theme.line }
        Row { // the last few worlds, one click away
            id: recent
            x: Theme.margin - 10; y: 137
            visible: home.recents > 0
            enabled: home.idle
            opacity: enabled ? 1 : 0.4
            Behavior on opacity { NumberAnimation { duration: Theme.base } }
            readonly property real cell: (shelf.width - 2 * x) / Math.max(2, home.recents)
            Repeater {
                model: Library.worlds.slice(0, home.recents)
                Tap {
                    id: w
                    required property var modelData
                    width: recent.cell; height: 56
                    label: qsTr("Play %1").arg(modelData.name)
                    ringInside: true
                    onClicked: home.play(modelData.folder)
                    Rectangle { anchors { fill: parent; rightMargin: 4 } radius: 8; color: Theme.hover; opacity: w.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.quick } } }
                    WorldIcon { id: pic; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; source: w.modelData.icon; hot: w.hovered }
                    Column {
                        anchors { left: pic.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        Label { width: parent.width; text: w.modelData.name; font.weight: Font.Medium }
                        Label { width: parent.width; text: w.modelData.detail; font.pixelSize: Theme.small; color: Theme.textSoft }
                    }
                }
            }
        }
    }
}
