import QtQuick
import Aetheria.Core

Item {
    id: home
    signal signInRequested()
    readonly property bool working: Modpack.phase === "working"
    readonly property bool preparing: Game.phase === "preparing"
    readonly property bool running: Game.phase === "running"
    readonly property bool absent: Modpack.phase === "absent"
    readonly property bool offerUpdate: Modpack.phase === "ready" && Modpack.updateAvailable && !preparing && !running

    function mib(b) { return b >= 1073741824 ? qsTr("%1 GB").arg((b / 1073741824).toFixed(1)) : qsTr("%1 MB").arg(Math.max(1, Math.round(b / 1048576))) }
    function clock(s) {
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, x = s % 60
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(x).padStart(2, "0")
    }

    Column {
        id: stage
        x: Theme.margin
        anchors { bottom: parent.bottom; bottomMargin: 52 }

        Wordmark {
            id: mark
            block: home.width >= 1500 && home.height >= 860 ? 5 : home.width < 1040 ? 3 : 4
            working: home.working
            built: home.working ? Modpack.progress : home.absent ? 0 : 1
        }
        Item { width: 1; height: 22 }

        // One line that always tells the truth about the realm.
        Item {
            width: 560; height: 22
            Label {
                id: line
                property string want: {
                    if (home.working) return Modpack.statusText
                    if (home.running) return Game.playerName !== "" ? qsTr("%1 is in the realm").arg(Game.playerName) : qsTr("The realm is open")
                    if (home.preparing) return Game.statusText
                    if (home.absent) return Modpack.latestVersion !== ""
                        ? qsTr("%1 mods on Minecraft %2, %3 to download").arg(Modpack.modCount).arg(Modpack.mcVersion).arg(home.mib(Modpack.downloadSize))
                        : qsTr("A modded survival realm, one download away")
                    if (home.offerUpdate) return Modpack.changelog !== "" ? Modpack.changelog : qsTr("Modpack %1 is ready").arg(Modpack.latestVersion)
                    return Game.played !== ""
                        ? qsTr("Modpack %1 on Minecraft %2, played for %3").arg(Modpack.version).arg(Modpack.mcVersion).arg(Game.played)
                        : qsTr("Modpack %1 on Minecraft %2").arg(Modpack.version).arg(Modpack.mcVersion)
                }
                width: parent.width
                font.pixelSize: 15
                font.features: { "tnum": 1 }
                color: Theme.cream
                opacity: 0.84
                Component.onCompleted: text = want
                onWantChanged: {
                    // Numbers tick in place; a change of subject cross-fades.
                    if (want.replace(/[\d.]+/g, "#") === text.replace(/[\d.]+/g, "#") || Theme.still) text = want
                    else swap.restart()
                }
                SequentialAnimation {
                    id: swap
                    NumberAnimation { target: line; property: "opacity"; to: 0; duration: 110 }
                    ScriptAction { script: line.text = line.want }
                    NumberAnimation { target: line; property: "opacity"; to: 0.84; duration: 220 }
                }
            }
        }
        Item { width: 1; height: 22 }

        Row {
            spacing: 26
            Key {
                id: key
                text: home.working ? Math.floor(Modpack.progress * 100) + "%"
                    : home.running ? home.clock(Game.elapsed)
                    : home.preparing ? qsTr("Opening")
                    : home.absent ? qsTr("Install Aetheria")
                    : home.offerUpdate ? qsTr("Update to %1").arg(Modpack.latestVersion)
                    : qsTr("Play")
                meter: home.working || (home.preparing && Game.progress >= 0)
                progress: home.working ? Modpack.progress : Game.progress
                busy: home.preparing && Game.progress < 0
                lit: !home.running
                onClicked: {
                    if (home.absent) Modpack.install()
                    else if (home.offerUpdate) Modpack.update()
                    else if (Accounts.count === 0) home.signInRequested()
                    else Game.play()
                }
            }
            Row { // the quieter things you might want instead
                anchors.verticalCenter: parent.verticalCenter
                spacing: 24
                TextAction {
                    visible: home.working && Modpack.canCancel
                    text: qsTr("Cancel")
                    onClicked: Modpack.cancel()
                }
                TextAction {
                    visible: home.offerUpdate
                    text: qsTr("Play %1 instead").arg(Modpack.version)
                    onClicked: Accounts.count === 0 ? home.signInRequested() : Game.play()
                }
                TextAction {
                    visible: !home.offerUpdate && !home.working && !home.preparing && !home.running && !home.absent && Library.lastWorldName !== ""
                    text: qsTr("Continue in %1").arg(Library.lastWorldName)
                    onClicked: Accounts.count === 0 ? home.signInRequested() : Game.playWorld(Library.lastWorldFolder)
                }
                TextAction {
                    visible: home.running || home.preparing
                    text: home.running ? qsTr("Stop") : qsTr("Cancel")
                    onClicked: Game.stop()
                }
                TextAction {
                    visible: home.running
                    text: qsTr("Game log")
                    onClicked: Game.openPage("console")
                }
            }
        }
    }
}
