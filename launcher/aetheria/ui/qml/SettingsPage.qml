import QtQuick
import Aetheria.Core

Plane {
    id: page
    readonly property int pad: Theme.margin + 12
    readonly property var chapters: [
        { key: "game", text: qsTr("Game") }, { key: "java", text: qsTr("Java") },
        { key: "sky", text: qsTr("Appearance") }, { key: "launcher", text: qsTr("Launcher") }, { key: "about", text: qsTr("About") }]
    onOpenChanged: if (open) { Prefs.reload() }

    // Which chapter is under the reader's eye.
    property int chosen: -1 // a clicked chapter stays marked until the reader scrolls away
    readonly property int chapter: {
        if (chosen >= 0) return chosen
        let best = 0
        const y = scroll.contentY + (scroll.contentY >= scroll.contentHeight - scroll.height - 4 ? scroll.height : 90)
        for (let i = 0; i < chapters.length; ++i) if (body.children[i] && body.children[i].y <= y) best = i
        return best
    }

    Column {
        id: index
        x: page.pad; y: 30
        spacing: 2
        Repeater {
            id: links
            model: page.chapters
            Tap {
                id: link
                required property var modelData
                required property int index
                width: 110; height: 32
                label: modelData.text
                focusInset: 0
                onClicked: { scroll.go(body.children[index].y - 4); page.chosen = index }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    x: page.chapter === link.index ? 16 : 0
                    text: link.modelData.text
                    strong: page.chapter === link.index
                    color: page.chapter === link.index || link.hovered ? Theme.cream : Theme.creamSoft
                    Behavior on x { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
    Star {
        width: 8; height: 8
        x: page.pad
        y: index.y + page.chapter * 34 + 12
        Behavior on y { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    }

    component Chapter: Column {
        property string title: ""
        width: body.width
        Label { text: parent.title; font.pixelSize: 22; strong: true; font.letterSpacing: -0.2; bottomPadding: 10 }
    }
    component Rule: Rectangle { width: parent.width; height: 1; color: Theme.line }

    Scroller {
        id: scroll
        onMoved: page.chosen = -1
        anchors { fill: parent; leftMargin: page.pad + 134; topMargin: 0 }
        contentHeight: body.height + 80
        Column {
            id: body
            y: 28
            width: scroll.width - 44
            spacing: 44

            Chapter {
                title: qsTr("Game")
                Item {
                    width: parent.width; height: 128
                    Label { y: 12; text: qsTr("Memory"); strong: true }
                    Label {
                        anchors.right: parent.right; y: 6
                        text: qsTr("%1 GB").arg((mem.value / 1024).toFixed(mem.value % 1024 ? 1 : 0))
                        font.pixelSize: 22; strong: true; font.features: { "tnum": 1 }
                        color: mem.value > Prefs.systemMemory * 0.75 ? Theme.ember : Theme.lamp
                    }
                    MemorySlider {
                        id: mem
                        y: 42; width: parent.width
                        maximum: Prefs.systemMemory
                        value: Prefs.maxMemory
                        onMoved: (v) => Prefs.maxMemory = v
                    }
                    Label {
                        y: 92; width: parent.width; font.pixelSize: 13; color: Theme.creamSoft
                        text: mem.value > Prefs.systemMemory * 0.75 ? qsTr("That leaves little for everything else on this PC.")
                            : mem.value < 3072 ? qsTr("Aetheria can stutter below 4 GB.")
                            : qsTr("This PC has %1 GB. Aetheria is comfortable with 4 to 6.").arg(Math.round(Prefs.systemMemory / 1024))
                    }
                }
                Rule {}
                SettingRow {
                    title: qsTr("Start maximized")
                    Toggle { checked: Prefs.launchMaximized; onToggled: (v) => Prefs.launchMaximized = v }
                }
                Rule {}
                SettingRow {
                    title: qsTr("Window size"); note: Prefs.launchMaximized ? qsTr("Used when the game is not maximized") : ""
                    opacity: Prefs.launchMaximized ? 0.55 : 1
                    Row {
                        spacing: 8
                        Field { width: 72; text: Prefs.windowWidth; input.validator: IntValidator { bottom: 320; top: 16384 } input.horizontalAlignment: Text.AlignHCenter; onEdited: (t) => { if (input.acceptableInput) Prefs.windowWidth = parseInt(t) } }
                        Label { text: qsTr("by"); color: Theme.creamSoft; anchors.verticalCenter: parent.verticalCenter }
                        Field { width: 72; text: Prefs.windowHeight; input.validator: IntValidator { bottom: 240; top: 16384 } input.horizontalAlignment: Text.AlignHCenter; onEdited: (t) => { if (input.acceptableInput) Prefs.windowHeight = parseInt(t) } }
                    }
                }
                Rule {}
                SettingRow {
                    title: qsTr("Close the launcher while playing"); note: qsTr("It comes back when you leave the game")
                    Toggle { checked: Prefs.closeAfterLaunch; onToggled: (v) => Prefs.closeAfterLaunch = v }
                }
                Rule {}
                SettingRow {
                    title: qsTr("Show the game log"); note: qsTr("Opens a second window every time you play")
                    Toggle { checked: Prefs.showConsole; onToggled: (v) => Prefs.showConsole = v }
                }
            }

            Chapter {
                title: qsTr("Java")
                SettingRow {
                    title: qsTr("Manage Java for me"); note: qsTr("Finds or downloads the version Minecraft needs")
                    Toggle { checked: Prefs.automaticJava; onToggled: (v) => Prefs.automaticJava = v }
                }
                Rule {}
                SettingRow {
                    visible: !Prefs.automaticJava
                    title: qsTr("Java program"); note: Prefs.javaPath !== "" ? Prefs.javaPath : qsTr("None chosen")
                    Button { text: qsTr("Choose"); onClicked: Prefs.browseJava() }
                }
                Rule { visible: !Prefs.automaticJava }
                Column {
                    width: parent.width; topPadding: 16; spacing: 10
                    Label { text: qsTr("Extra arguments"); strong: true }
                    Field { width: parent.width; text: Prefs.jvmArgs; placeholder: "-XX:+UseZGC"; onEdited: (t) => Prefs.jvmArgs = t }
                }
            }

            Chapter {
                title: qsTr("Appearance")
                Column {
                    width: parent.width; topPadding: 12; bottomPadding: 18; spacing: 14
                    Label { text: qsTr("Time of day"); strong: true }
                    Segments {
                        options: [{ key: "clock", text: qsTr("Follow my clock") }, { key: "dawn", text: qsTr("Dawn") }, { key: "day", text: qsTr("Day") }, { key: "dusk", text: qsTr("Dusk") }, { key: "night", text: qsTr("Night") }]
                        current: Prefs.skyMode
                        onPicked: (k) => Prefs.skyMode = k
                    }
                }
                Rule {}
                SettingRow {
                    title: qsTr("Reduce motion"); note: qsTr("Keeps the realm still and skips transitions")
                    Toggle { checked: Prefs.reduceMotion; onToggled: (v) => Prefs.reduceMotion = v }
                }
            }

            Chapter {
                title: qsTr("Launcher")
                // The launcher's own update line. The modpack has its own, on its own page.
                Item {
                    width: parent.width; height: 78
                    Rectangle { y: 6; width: parent.width; height: 64; radius: 10; color: Updater.state === "available" || Updater.state === "ready" || Updater.state === "downloading" ? Theme.roofDeep : Theme.inkRaised; Behavior on color { ColorAnimation { duration: Theme.slow } } }
                    Column {
                        x: 18; y: 20; spacing: 5
                        width: parent.width - upd.width - 50
                        Label {
                            width: parent.width; strong: true
                            text: ({ "available": qsTr("Launcher %1 is available").arg(Updater.latest), "downloading": qsTr("Downloading launcher %1").arg(Updater.latest),
                                     "ready": qsTr("Launcher %1 is ready to install").arg(Updater.latest), "checking": qsTr("Looking for a newer launcher"),
                                     "failed": qsTr("The launcher could not update") })[Updater.state] ?? qsTr("Launcher %1").arg(Updater.version)
                        }
                        Label {
                            width: parent.width; font.pixelSize: 13; color: Theme.creamSoft; font.features: { "tnum": 1 }
                            text: Updater.state === "downloading" ? qsTr("%1%").arg(Math.floor(Updater.progress * 100))
                                : Updater.state === "failed" ? Updater.error
                                : Updater.state === "available" || Updater.state === "ready" ? qsTr("You have %1").arg(Updater.version)
                                : Updater.state === "current" ? qsTr("This is the newest version") : qsTr("The app itself, separate from the modpack")
                        }
                    }
                    Row { // only ever one of these at a time
                        id: upd
                        anchors { right: parent.right; rightMargin: 14 }
                        y: 19; height: 38
                        Button { tone: "roof"; visible: Updater.state === "available"; text: qsTr("Update launcher"); onClicked: Updater.download() }
                        Button { tone: "roof"; visible: Updater.state === "ready"; enabled: Game.phase === "idle" && Modpack.phase !== "working"; text: qsTr("Restart now"); onClicked: Updater.install() }
                        TextAction { height: 38; visible: ["idle", "current", "failed", "checking"].includes(Updater.state); enabled: Updater.state !== "checking"; text: Updater.state === "failed" ? qsTr("Try again") : qsTr("Check now"); onClicked: Updater.check(true) }
                    }
                }
                SettingRow {
                    title: qsTr("Folders and logs"); note: qsTr("Handy when something needs a closer look")
                    Row {
                        spacing: 22
                        TextAction { size: 13; text: qsTr("Data folder"); onClicked: Shell.openDataFolder() }
                        TextAction { size: 13; text: qsTr("Launcher log"); onClicked: Shell.openLogs() }
                    }
                }
                Rule {}
                SettingRow {
                    title: qsTr("Every other setting"); note: qsTr("Language, proxy, custom commands, tools and more")
                    Button { text: qsTr("Open advanced settings"); onClicked: Shell.openAdvancedSettings() }
                }
            }

            Chapter {
                title: qsTr("About")
                Label {
                    width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.45; color: Theme.creamSoft
                    text: qsTr("Aetheria Launcher is free software under the GNU GPL, version 3. It is an independent fork of Prism Launcher and is not affiliated with it, Mojang or Microsoft.")
                }
                Item { width: 1; height: 12 }
                Row {
                    spacing: 24
                    TextAction { size: 13; text: qsTr("Source code"); icon: "out"; onClicked: Shell.openUrl("https://github.com/BugifyYT/AetheriaLauncher") }
                    TextAction { size: 13; text: qsTr("Credits and licenses"); onClicked: Shell.openAbout() }
                }
            }
        }
    }
}
