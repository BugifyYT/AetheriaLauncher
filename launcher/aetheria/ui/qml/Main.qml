import QtQuick
import Aetheria.Core

FocusScope {
    id: root
    focus: true
    property string page: "home"
    property string popover: ""

    function go(p) { popover = ""; page = p }
    function signIn() { popover = "account" }
    // What this spot does to the window: "caption" drags it, "maximize" is the button, "" is ours.
    function zoneAt(x, y) {
        if (bar.isMaximize(x, y)) return "maximize"
        return y < Theme.barHeight && popover === "" && !signInSheet.open && !question.open && !bar.isBusy(x, y) ? "caption" : ""
    }

    Shortcut { sequences: ["Ctrl+,"]; onActivated: root.go("settings") }
    Shortcut { sequences: ["Ctrl+1"]; onActivated: root.go("home") }
    Shortcut { sequences: ["Ctrl+2"]; onActivated: root.go("modpack") }
    Shortcut { sequences: ["Ctrl+3"]; onActivated: root.go("settings") }
    Shortcut { enabled: root.page !== "home" && root.popover === "" && !signInSheet.open && !question.open; sequences: ["Esc"]; onActivated: root.go("home") }

    Rectangle { anchors.fill: parent; color: Theme.ink }

    Sky {
        id: sky
        anchors.fill: parent
        life: Modpack.phase === "absent" ? 0 : Modpack.phase === "working" && Modpack.job === "install" ? 0.04 + 0.96 * Modpack.progress : 1
        // Home looks at the whole valley; the pages turn towards the castle.
        panX: root.page === "home" ? 0.34 : 1.0
        panY: root.page === "home" ? 0.62 : root.page === "modpack" ? 0.34 : 0.10
        zoom: Game.phase === "preparing" ? 1.09 : Game.phase === "running" ? 1.05 : root.page === "settings" ? 1.06 : 1
        dim: Game.phase === "running" ? 0.42 : 0
        pointer: Qt.vector2d(eyeX.v, eyeY.v)
    }
    // Pointer parallax with a little inertia.
    component Inertia: QtObject { property real v: 0; Behavior on v { SmoothedAnimation { velocity: -1; duration: 700 } } }
    Inertia { id: eyeX }
    Inertia { id: eyeY }
    HoverHandler {
        enabled: !Theme.still && Game.phase !== "running"
        onPointChanged: { eyeX.v = (point.position.x / root.width - 0.5) * 2; eyeY.v = (point.position.y / root.height - 0.5) * 2 }
        onHoveredChanged: if (!hovered) { eyeX.v = 0; eyeY.v = 0 }
    }

    HomePage {
        id: home
        anchors.fill: parent
        enabled: root.page === "home"
        opacity: root.page === "home" ? 1 : 0
        visible: opacity > 0
        x: root.page === "home" ? 0 : 60
        Behavior on opacity { NumberAnimation { duration: root.page === "home" ? Theme.slow : Theme.base } }
        onSignInRequested: root.signIn()
    }
    ModpackPage {
        height: parent.height; planeWidth: Math.min(680, parent.width - 260)
        open: root.page === "modpack"
        onSignInRequested: root.signIn()
    }
    SettingsPage {
        height: parent.height; planeWidth: Math.min(740, parent.width - 220)
        open: root.page === "settings"
    }

    TopBar {
        id: bar
        width: parent.width
        page: root.page
        onNavigate: (p) => root.go(p)
        onAccountPressed: root.popover = root.popover === "account" ? "" : "account"
        onLauncherPressed: root.popover = root.popover === "launcher" ? "" : "launcher"
    }

    AccountPopover {
        open: root.popover === "account"
        rightEdge: { bar.width; bar.accountAnchor.x; return root.width - (bar.width - bar.accountAnchor.mapToItem(root, bar.accountAnchor.width, 0).x) - 6 }
        onDismissed: root.popover = ""
        onSignIn: Accounts.beginMicrosoft()
    }
    LauncherPopover {
        open: root.popover === "launcher"
        rightEdge: { bar.width; bar.accountAnchor.width; return bar.launcherAnchor.mapToItem(root, bar.launcherAnchor.width, 0).x - 6 }
        onDismissed: root.popover = ""
    }

    Notice {
        id: notice
        anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 24 }
    }
    SignInSheet { id: signInSheet }
    QuestionSheet { id: question }

    Connections {
        target: Shell
        function onNotice(text) { notice.say(text) }
        function onProblem(title, body) { question.show({ title: title, body: body, copyable: true, accept: qsTr("Close") }) }
        function onPageRequested(page) { root.go(page) }
        function onQuitQuestioned() {
            question.show({ title: qsTr("Quit while downloading?"), body: qsTr("The modpack is not finished yet. If you quit now, the download starts over next time."),
                accept: qsTr("Quit"), cancel: qsTr("Keep downloading"), action: () => Shell.quitAnyway() })
        }
        function onSignInRequested() { root.go("home"); root.signIn() }
    }
    Connections {
        target: Modpack
        function onRepairOffered() {
            question.show({
                title: qsTr("Some game files are missing"),
                body: qsTr("Aetheria is up to date, but a few files are missing or damaged. Repairing fetches only what is needed. Your worlds, screenshots and settings stay as they are."),
                accept: qsTr("Repair"), cancel: qsTr("Not now"), action: () => Modpack.repair() })
        }
    }
    Connections {
        target: Game
        function onCrashed(reason) {
            question.show({ title: qsTr("Minecraft stopped unexpectedly"), body: qsTr("%1\n\nThe game log usually says why.").arg(reason),
                accept: qsTr("Open game log"), cancel: qsTr("Close"), action: () => Game.openPage("console") })
        }
        function onStopQuestioned() {
            question.show({ title: qsTr("Stop Minecraft?"), body: qsTr("It closes on the spot, and anything since the last save is lost. If the game still responds, leave from its own menu instead."),
                accept: qsTr("Stop Minecraft"), cancel: qsTr("Keep playing"), action: () => Game.stopNow() })
        }
    }
    Connections {
        target: Accounts
        function onRemovalAsked(index, name) {
            root.popover = ""
            question.show({ title: qsTr("Remove %1?").arg(name), body: qsTr("The account is only removed from this launcher. You can add it again at any time."),
                accept: qsTr("Remove"), cancel: qsTr("Keep"), action: () => Accounts.confirmRemove(index) })
        }
    }
}
