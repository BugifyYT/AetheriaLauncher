import QtQuick
import Aetheria.Core

Page {
    id: page
    title: qsTr("Settings")
    scrolled: view.contentY > 0
    property string tab: "game"
    onOpenChanged: if (open) Prefs.reload()
    onTabChanged: view.contentY = 0

    Segments {
        id: tabs
        z: 2
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4
        options: [{ key: "game", text: qsTr("Game") }, { key: "java", text: qsTr("Java") }, { key: "look", text: qsTr("Appearance") }, { key: "launcher", text: qsTr("Launcher") }]
        current: page.tab
        onPicked: (k) => page.tab = k
    }
    Flickable {
        id: view
        anchors { fill: parent; topMargin: 48 }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        acceptedButtons: Qt.NoButton
        contentHeight: form.height + 40
        Glide { view: view }
        Item {
            id: form
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(580, view.width - 2 * Theme.margin)
            height: childrenRect.height

            component Tab: Column {
                property string key: ""
                width: form.width
                spacing: 24
                topPadding: 4
                visible: page.tab === key
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.base } }
            }

            Tab {
                key: "game"
                height: visible ? implicitHeight : 0
                Group {
                    title: qsTr("Memory")
                    note: mem.warn ? qsTr("This leaves little for everything else on this computer.") : mem.value < 3072 ? qsTr("Aetheria can stutter with less than 4 GB.")
                        : qsTr("This computer has %1 GB. Aetheria runs well with 4 to 6 GB.").arg(Math.round(Prefs.systemMemory / 1024))
                    Item {
                        width: parent.width; height: 52
                        Slider {
                            id: mem
                            anchors { left: parent.left; leftMargin: 14; right: amount.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                            from: 1024; to: Math.max(2048, Math.floor(Prefs.systemMemory / 512) * 512); step: 512
                            value: Prefs.maxMemory
                            warn: value > Prefs.systemMemory * 0.75
                            label: qsTr("Memory for Minecraft"); valueText: amount.text
                            onMoved: (v) => Prefs.maxMemory = v
                        }
                        Label { id: amount; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: 56; horizontalAlignment: Text.AlignRight; font.weight: Font.Medium; font.features: { "tnum": 1 } text: qsTr("%1 GB").arg((mem.value / 1024).toFixed(mem.value % 1024 ? 1 : 0)) }
                    }
                }
                Group {
                    title: qsTr("Window")
                    FormRow { title: qsTr("Start maximized"); Toggle { label: qsTr("Start maximized"); checked: Prefs.launchMaximized; onToggled: (v) => Prefs.launchMaximized = v } }
                    FormRow {
                        title: qsTr("Size"); note: Prefs.launchMaximized ? qsTr("Used when the game is not maximized") : ""
                        Row {
                            spacing: 8
                            Field { width: 64; label: qsTr("Width"); text: Prefs.windowWidth; input.validator: IntValidator { bottom: 320; top: 16384 } input.horizontalAlignment: Text.AlignHCenter; onEdited: (t) => { if (input.acceptableInput) Prefs.windowWidth = parseInt(t) } }
                            Label { text: "×"; color: Theme.textSoft; anchors.verticalCenter: parent.verticalCenter }
                            Field { width: 64; label: qsTr("Height"); text: Prefs.windowHeight; input.validator: IntValidator { bottom: 240; top: 16384 } input.horizontalAlignment: Text.AlignHCenter; onEdited: (t) => { if (input.acceptableInput) Prefs.windowHeight = parseInt(t) } }
                        }
                    }
                }
                Group {
                    title: qsTr("While Playing")
                    FormRow { title: qsTr("Close the launcher"); note: qsTr("It comes back when you quit the game"); Toggle { label: qsTr("Close the launcher while playing"); checked: Prefs.closeAfterLaunch; onToggled: (v) => Prefs.closeAfterLaunch = v } }
                    FormRow { title: qsTr("Show the game log"); note: qsTr("Opens a second window each time you play"); Toggle { label: qsTr("Show the game log"); checked: Prefs.showConsole; onToggled: (v) => Prefs.showConsole = v } }
                }
            }
            Tab {
                key: "java"
                height: visible ? implicitHeight : 0
                Group {
                    FormRow { title: qsTr("Choose Java automatically"); note: qsTr("Finds or downloads the version Minecraft needs"); Toggle { label: qsTr("Choose Java automatically"); checked: Prefs.automaticJava; onToggled: (v) => Prefs.automaticJava = v } }
                    FormRow { visible: !Prefs.automaticJava; title: qsTr("Java"); note: Prefs.javaPath !== "" ? Prefs.javaPath : qsTr("None chosen"); Button { text: qsTr("Choose"); label: qsTr("Choose Java"); onClicked: Prefs.browseJava() } }
                }
                Group {
                    title: qsTr("Extra Arguments")
                    note: qsTr("Passed to Java when Minecraft starts. Leave this empty unless you know you need it.")
                    Item { width: parent.width; height: 52; Field { anchors { fill: parent; margins: 12 } label: qsTr("Extra Java arguments"); placeholder: "-XX:+UseZGC"; text: Prefs.jvmArgs; onEdited: (t) => Prefs.jvmArgs = t } }
                }
            }
            Tab {
                key: "look"
                height: visible ? implicitHeight : 0
                Group {
                    title: qsTr("The Realm")
                    Item {
                        width: parent.width; height: 62 + preview.height
                        Item {
                            id: preview
                            x: 14; y: 14; width: parent.width - 28; height: Math.round(width * 0.36)
                            clip: true
                            PaintedScene { anchors.fill: parent; live: false }
                        }
                        Segments {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
                            options: [{ key: "clock", text: qsTr("Follow Clock") }, { key: "dawn", text: qsTr("Dawn") }, { key: "day", text: qsTr("Day") }, { key: "dusk", text: qsTr("Dusk") }, { key: "night", text: qsTr("Night") }]
                            current: Prefs.skyMode
                            onPicked: (k) => Prefs.skyMode = k
                        }
                    }
                }
                Group { // only once there is a choice to make
                    visible: Scenes.list.length > 1
                    title: qsTr("Scene")
                    note: qsTr("Scenes made in Blender live in the scenes folder.")
                    Repeater {
                        model: Scenes.list
                        Tap {
                            id: scene
                            required property var modelData
                            required property int index
                            width: parent.width; height: 40
                            label: modelData.name; ringInside: true; focusRadius: Theme.groupRadius
                            Accessible.role: Accessible.RadioButton
                            Accessible.checked: modelData.id === Scenes.current
                            onClicked: Scenes.current = modelData.id
                            Rectangle { visible: scene.index > 0; x: 14; width: parent.width - 14; height: 1; color: Theme.line }
                            Label { x: 14; width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; text: scene.modelData.name }
                            Symbol { visible: scene.modelData.id === Scenes.current; name: "check"; color: Theme.accent; weight: 1.6; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } }
                        }
                    }
                }
                Group { FormRow { title: qsTr("Reduce motion"); note: qsTr("Keeps the realm still and skips transitions"); Toggle { label: qsTr("Reduce motion"); checked: Prefs.reduceMotion; onToggled: (v) => Prefs.reduceMotion = v } } }
            }
            Tab {
                key: "launcher"
                height: visible ? implicitHeight : 0
                Group {
                    FormRow {
                        height: 58
                        title: ({ "available": qsTr("Launcher %1 is available").arg(Updater.latest), "downloading": qsTr("Downloading launcher %1").arg(Updater.latest), "ready": qsTr("Launcher %1 is ready").arg(Updater.latest),
                                  "checking": qsTr("Checking for updates"), "failed": qsTr("The launcher could not update") })[Updater.state] ?? qsTr("Aetheria Launcher %1").arg(Updater.version)
                        note: Updater.state === "downloading" ? Math.floor(Updater.progress * 100) + "%" : Updater.state === "failed" ? Updater.error : Updater.state === "available" || Updater.state === "ready" ? qsTr("You have %1").arg(Updater.version)
                            : Updater.state === "current" ? qsTr("Up to date") : qsTr("Updates to this app are separate from the modpack")
                        Row {
                            Button { visible: Updater.state === "available"; prominent: true; text: qsTr("Update"); label: qsTr("Update launcher"); onClicked: Updater.download() }
                            Button { visible: Updater.state === "ready"; prominent: true; enabled: Game.phase === "idle" && Modpack.phase !== "working"; text: qsTr("Restart"); label: qsTr("Restart and install"); onClicked: Updater.install() }
                            Button { visible: !["available", "ready", "downloading"].includes(Updater.state); enabled: Updater.state !== "checking"; text: Updater.state === "failed" ? qsTr("Try Again") : qsTr("Check Now"); label: qsTr("Check for launcher updates"); onClicked: Updater.check(true) }
                        }
                    }
                    Item { visible: Updater.state === "downloading"; width: parent.width; height: 18; Meter { x: 14; width: parent.width - 28; progress: Updater.progress } }
                }
                Group {
                    FormRow { title: qsTr("Advanced settings"); note: qsTr("Language, proxy, custom commands and tools"); Button { text: qsTr("Open"); label: qsTr("Open advanced settings"); onClicked: Shell.openAdvancedSettings() } }
                    FormRow { title: qsTr("Data folder"); Button { text: qsTr("Show"); label: qsTr("Show data folder"); onClicked: Shell.openDataFolder() } }
                    FormRow { title: qsTr("Launcher log"); Button { text: qsTr("Show"); label: qsTr("Show launcher log"); onClicked: Shell.openLogs() } }
                }
                Group {
                    title: qsTr("About")
                    note: qsTr("Aetheria Launcher is free software under the GNU GPL, version 3. It is an independent fork of Prism Launcher and is not affiliated with it, Mojang or Microsoft.")
                    FormRow { title: qsTr("Source code"); Button { text: "GitHub"; label: qsTr("Open the source code on GitHub"); icon: "out"; onClicked: Shell.openUrl("https://github.com/BugifyYT/AetheriaLauncher") } }
                    FormRow { title: qsTr("Credits and licenses"); Button { text: qsTr("Show"); label: qsTr("Show credits and licenses"); onClicked: Shell.openAbout() } }
                }
            }
        }
    }
}
