import QtQuick
import Aetheria.Core

FocusScope {
    id: root
    focus: true
    property string page: "play"
    readonly property bool covered: menu !== "" || question.open || signIn.open || viewer.open
    property string menu: ""
    readonly property var pages: ({ "play": home, "worlds": worlds, "screenshots": screenshots, "modpack": modpack, "settings": settings })

    function go(p) { menu = ""; page = pages[p] ? p : "play" }
    function askToSignIn() { menu = "account" }
    // What this spot does to the window: "caption" drags it, "maximize" is that button, "" is ours.
    function zoneAt(x, y) {
        if (controls.isMaximize(x, y)) return "maximize"
        if (y >= Theme.barHeight || covered || controls.holds(x, y)) return ""
        return x > Theme.sidebarWidth && pages[page].busyAt(x - Theme.sidebarWidth, y) ? "" : "caption"
    }

    Shortcut { sequences: ["Ctrl+1"]; onActivated: root.go("play") }
    Shortcut { sequences: ["Ctrl+2"]; onActivated: root.go("worlds") }
    Shortcut { sequences: ["Ctrl+3"]; onActivated: root.go("screenshots") }
    Shortcut { sequences: ["Ctrl+4"]; onActivated: root.go("modpack") }
    Shortcut { sequences: ["Ctrl+,", "Ctrl+5"]; onActivated: root.go("settings") }
    Shortcut { enabled: !root.covered && root.page !== "play" && !(root.page === "modpack" && modpack.query !== ""); sequences: ["Esc"]; onActivated: root.go("play") }
    Shortcut { enabled: !root.covered && root.page === "modpack"; sequences: ["Ctrl+F"]; onActivated: modpack.find() }

    Rectangle { anchors.fill: parent; color: Theme.window }

    Item {
        id: place
        anchors { fill: parent; leftMargin: Theme.sidebarWidth }
        HomePage { id: home; open: root.page === "play"; onSignInRequested: root.askToSignIn() }
        WorldsPage { id: worlds; open: root.page === "worlds"; onSignInRequested: root.askToSignIn() }
        ScreenshotsPage { id: screenshots; open: root.page === "screenshots"; onPicked: (index, from) => viewer.show(index, from) }
        ModpackPage { id: modpack; open: root.page === "modpack" }
        SettingsPage { id: settings; open: root.page === "settings" }
    }

    Sidebar {
        id: sidebar
        width: Theme.sidebarWidth; height: parent.height
        page: root.page
        onNavigate: (p) => root.go(p)
        onAccountPressed: root.menu = "account"
        onLauncherPressed: root.menu = "launcher"
    }

    AccountMenu { open: root.menu === "account"; onDismissed: root.menu = ""; onSignIn: Accounts.beginMicrosoft() }
    LauncherMenu { open: root.menu === "launcher"; bottomEdge: sidebar.launcherTop - 6; onDismissed: root.menu = "" }

    Toast { id: toast; anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: Theme.sidebarWidth / 2; top: parent.top; topMargin: Theme.barHeight + 8 } }
    Viewer { id: viewer }
    SignInSheet { id: signIn }
    QuestionSheet { id: question }
    WindowControls { id: controls; anchors.right: parent.right }

    Connections {
        target: Shell
        function onNotice(text) { toast.say(text) }
        function onProblem(title, body) { question.show({ title: title, body: body, copyable: true, accept: qsTr("Close") }) }
        function onPageRequested(page) { root.go(page) }
        function onSignInRequested() { root.go("play"); root.askToSignIn() }
        function onQuitQuestioned() {
            question.show({ title: qsTr("Quit while downloading?"), body: qsTr("The modpack is not finished yet. If you quit now, the download starts over next time."),
                accept: qsTr("Quit"), cancel: qsTr("Keep Downloading"), action: () => Shell.quitAnyway() })
        }
    }
    Connections {
        target: Modpack
        function onRepairOffered() {
            question.show({ title: qsTr("Some game files are missing"),
                body: qsTr("Aetheria is up to date, but a few files are missing or damaged. Repairing downloads only those. Your worlds, screenshots and settings stay as they are."),
                accept: qsTr("Repair"), cancel: qsTr("Not Now"), action: () => Modpack.repair() })
        }
    }
    Connections {
        target: Game
        function onCrashed(reason) {
            question.show({ title: qsTr("Minecraft stopped unexpectedly"), body: qsTr("%1\n\nThe game log usually says why.").arg(reason),
                accept: qsTr("Open Game Log"), cancel: qsTr("Close"), action: () => Game.openPage("console") })
        }
        function onStopQuestioned() {
            question.show({ title: qsTr("Stop Minecraft?"), body: qsTr("The game closes immediately and anything since the last save is lost. If it still responds, quit from its own menu instead."),
                accept: qsTr("Stop Minecraft"), cancel: qsTr("Keep Playing"), action: () => Game.stopNow() })
        }
    }
    Connections {
        target: Accounts
        function onRemovalAsked(index, name) {
            root.menu = ""
            question.show({ title: qsTr("Remove %1?").arg(name), body: qsTr("The account is only removed from this launcher. You can add it again at any time."),
                accept: qsTr("Remove"), cancel: qsTr("Cancel"), action: () => Accounts.confirmRemove(index) })
        }
    }
}
