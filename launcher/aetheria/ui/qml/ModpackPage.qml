import QtQuick
import Aetheria.Core

Plane {
    id: page
    property string shelf: "worlds"
    signal signInRequested()
    readonly property int pad: Theme.margin + 12
    readonly property bool working: Modpack.phase === "working"
    readonly property bool installed: Modpack.phase === "ready" || (working && Modpack.version !== "")
    onOpenChanged: if (open) Library.refresh()

    function mib(b) { return b >= 1073741824 ? qsTr("%1 GB").arg((b / 1073741824).toFixed(1)) : b >= 1048576 ? qsTr("%1 MB").arg((b / 1048576).toFixed(b < 10485760 ? 1 : 0)) : qsTr("%1 KB").arg(Math.max(1, Math.round(b / 1024))) }

    Column {
        id: head
        x: page.pad; y: 26
        width: page.planeWidth - page.pad - 40

        Label {
            text: page.installed ? qsTr("Aetheria %1").arg(Modpack.version) : "Aetheria"
            font.pixelSize: 30; strong: true
            font.letterSpacing: -0.4
            font.features: { "tnum": 0 }
        }
        Item { width: 1; height: 8 }
        Label {
            width: parent.width
            color: Theme.creamSoft
            text: Modpack.mcVersion === "" ? "" : qsTr("Minecraft %1 with Fabric %2 and %3 mods").arg(Modpack.mcVersion).arg(Modpack.fabricVersion).arg(Modpack.modCount)
        }
        Item { width: 1; height: 24 }

        // The modpack's own update line. Always here, always in lamplight.
        Item {
            width: parent.width; height: 64
            readonly property bool offer: Modpack.phase === "ready" && Modpack.updateAvailable
            id: status
            Rectangle {
                anchors.fill: parent; radius: 10
                color: status.offer ? Theme.lamp : Theme.inkRaised
                Behavior on color { ColorAnimation { duration: Theme.slow } }
            }
            Item { // progress as a rising floor of light
                clip: true
                width: page.working ? parent.width * Modpack.progress : 0; height: parent.height
                visible: page.working
                Behavior on width { NumberAnimation { duration: Theme.still ? 0 : 420; easing.type: Easing.OutCubic } }
                Rectangle { width: status.width; height: status.height; radius: 10; color: "#4a3b35" }
            }
            Column {
                anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter; right: act.left; rightMargin: 16 }
                spacing: 5
                Label {
                    width: parent.width
                    strong: true
                    color: status.offer ? Theme.lampInk : Theme.cream
                    text: page.working ? (Modpack.job === "update" ? qsTr("Updating the modpack") : Modpack.job === "repair" ? qsTr("Repairing the modpack") : qsTr("Installing the modpack"))
                        : Modpack.phase === "absent" ? qsTr("Not installed yet")
                        : status.offer ? qsTr("Modpack %1 is ready").arg(Modpack.latestVersion)
                        : Modpack.checking ? qsTr("Looking for a newer modpack")
                        : Modpack.checkError !== "" ? qsTr("Could not check for a newer modpack")
                        : qsTr("The modpack is up to date")
                }
                Label {
                    width: parent.width
                    font.pixelSize: 13
                    font.features: { "tnum": 1 }
                    color: status.offer ? "#6b4a4a" : Theme.creamSoft
                    text: page.working ? Modpack.statusText
                        : Modpack.phase === "absent" ? (Modpack.downloadSize > 0 ? qsTr("%1 to download").arg(page.mib(Modpack.downloadSize)) : qsTr("Connect to the internet to install"))
                        : status.offer ? qsTr("%1 to download. Worlds and settings stay as they are.").arg(page.mib(Modpack.downloadSize))
                        : Modpack.checkError !== "" ? Modpack.checkError
                        : Modpack.lastChecked !== "" ? qsTr("Checked %1").arg(Modpack.lastChecked) : ""
                }
            }
            Item {
                id: act
                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                width: childrenRect.width; height: 38
                Button {
                    visible: status.offer || (Modpack.phase === "absent")
                    text: status.offer ? qsTr("Update modpack") : qsTr("Install")
                    tone: status.offer ? "plain" : "lamp"
                    enabled: Game.phase === "idle"
                    onClicked: status.offer ? Modpack.update() : Modpack.install()
                }
                TextAction {
                    visible: !status.offer && Modpack.phase === "ready"
                    enabled: !Modpack.checking
                    height: 38
                    text: qsTr("Check now")
                    onClicked: Modpack.check()
                }
                TextAction {
                    visible: page.working && Modpack.canCancel
                    height: 38
                    text: qsTr("Cancel")
                    onClicked: Modpack.cancel()
                }
            }
        }
        Item { width: 1; height: 16; visible: news.visible }
        Label {
            id: news
            visible: Modpack.changelog !== ""
            width: parent.width
            wrapMode: Text.WordWrap; maximumLineCount: 3; lineHeight: 1.35
            color: Theme.creamSoft
            text: Modpack.changelog
        }
        Item { width: 1; height: 26 }

        Item {
            width: parent.width; height: 34
            Segments {
                id: seg
                options: [{ key: "worlds", text: qsTr("Worlds") }, { key: "shots", text: qsTr("Screenshots") }, { key: "mods", text: qsTr("Mods") }]
                current: page.shelf
                onPicked: (k) => page.shelf = k
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 22
                visible: page.installed
                TextAction {
                    size: 13; icon: "folder"; text: qsTr("Open folder")
                    onClicked: Library.openFolder(page.shelf)
                }
                TextAction {
                    size: 13; text: qsTr("Manage")
                    enabled: !page.working
                    onClicked: Game.openPage(page.shelf)
                }
            }
        }
        Item { width: 1; height: 14 }
    }

    // --- shelves ---
    Item {
        id: shelves
        anchors { left: parent.left; leftMargin: page.pad - 12; right: parent.right; rightMargin: 16; top: head.bottom; bottom: parent.bottom }

        component Empty: Label {
            x: 12; y: 18; width: parent.width - 60
            color: Theme.creamFaint; wrapMode: Text.WordWrap; lineHeight: 1.35
        }

        ListView {
            id: worlds
            anchors.fill: parent
            visible: page.shelf === "worlds"
            clip: true
            model: Library.worlds
            boundsBehavior: Flickable.StopAtBounds
            bottomMargin: 24
            Empty { visible: worlds.count === 0; text: qsTr("Worlds you create show up here, ready to jump straight back into.") }
            delegate: Tap {
                id: wrow
                required property var modelData
                width: worlds.width - 12; height: 64
                focusInset: 0
                enabled: Game.phase === "idle" && !page.working
                label: qsTr("Play %1").arg(modelData.name)
                onClicked: Accounts.count === 0 ? page.signInRequested() : Game.playWorld(modelData.folder)
                Rectangle { anchors.fill: parent; radius: 9; color: Theme.inkRaised; opacity: wrow.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.quick } } }
                Rectangle {
                    id: thumb
                    x: 12; width: 44; height: 44; anchors.verticalCenter: parent.verticalCenter; color: "#2f3d33"
                    Image { anchors.fill: parent; source: wrow.modelData.icon; sourceSize: Qt.size(88, 88); asynchronous: true; smooth: true }
                }
                Column {
                    anchors { left: thumb.right; leftMargin: 14; right: go.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 5
                    Label { width: parent.width; text: wrow.modelData.name; strong: true }
                    Label { width: parent.width; text: wrow.modelData.detail; font.pixelSize: 13; color: Theme.creamSoft }
                }
                Label {
                    id: go
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    text: qsTr("Play"); strong: true; color: Theme.lamp
                    opacity: wrow.hovered || wrow.activeFocus ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.quick } }
                }
            }
        }

        GridView {
            id: shots
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            visible: page.shelf === "shots"
            clip: true
            model: Library.screenshots
            cellWidth: Math.floor(width / 3); cellHeight: Math.round((cellWidth - 10) * 9 / 16) + 10
            boundsBehavior: Flickable.StopAtBounds
            bottomMargin: 24
            Empty { x: 0; visible: shots.count === 0; text: qsTr("Press F2 in the game to take a screenshot. They collect here.") }
            delegate: Tap {
                id: shot
                required property var modelData
                width: shots.cellWidth - 10; height: shots.cellHeight - 10
                label: modelData.name
                focusInset: -2
                onClicked: Library.openFile(modelData.path)
                Rectangle {
                    anchors.fill: parent; color: Theme.inkRaised; clip: true
                    Image {
                        anchors.fill: parent
                        source: shot.modelData.url
                        sourceSize.width: 420
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        opacity: status === Image.Ready ? 1 : 0
                        scale: shot.hovered ? 1.05 : 1
                        Behavior on opacity { NumberAnimation { duration: Theme.base } }
                        Behavior on scale { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }

        Item {
            anchors.fill: parent
            visible: page.shelf === "mods"
            Field {
                id: find
                x: 12; width: parent.width - 36
                icon: "search"
                placeholder: qsTr("Find a mod")
            }
            ListView {
                id: mods
                anchors { fill: parent; topMargin: 48 }
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                bottomMargin: 24
                model: { const q = find.text.trim().toLowerCase(); return q === "" ? Modpack.mods : Modpack.mods.filter(m => m.name.toLowerCase().includes(q) || m.file.toLowerCase().includes(q)) }
                Empty { visible: mods.count === 0; text: find.text !== "" ? qsTr("No mod matches that.") : qsTr("The mod list appears once the modpack has been reached online.") }
                delegate: Item {
                    required property var modelData
                    width: mods.width - 12; height: 36
                    Label { x: 12; width: parent.width - 120; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.name }
                    Label { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: page.mib(parent.modelData.size); font.pixelSize: 13; font.features: { "tnum": 1 } color: Theme.creamFaint }
                }
            }
        }
    }
}
