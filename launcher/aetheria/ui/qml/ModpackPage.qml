import QtQuick
import Aetheria.Core

Page {
    id: page
    title: qsTr("Modpack")
    scrolled: list.contentY > 0
    readonly property bool working: Modpack.phase === "working"
    readonly property bool absent: Modpack.phase === "absent"
    readonly property bool offer: Modpack.phase === "ready" && Modpack.updateAvailable
    property string query: ""
    onOpenChanged: if (open) list.contentY = 0
    onQueryChanged: list.contentY = 0
    function find() { search.forceActiveFocus() }
    function size(b) {
        return b >= 1073741824 ? qsTr("%1 GB").arg((b / 1073741824).toFixed(1)) : b >= 1048576 ? qsTr("%1 MB").arg((b / 1048576).toFixed(b < 10485760 ? 1 : 0))
             : qsTr("%1 KB").arg(Math.max(1, Math.round(b / 1024)))
    }
    tools: Field { id: search; width: 200; icon: "search"; placeholder: qsTr("Find a Mod"); onEdited: (t) => page.query = t.trim().toLowerCase(); Keys.onEscapePressed: { text = ""; page.query = ""; list.forceActiveFocus() } }

    Flickable {
        id: list
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        acceptedButtons: Qt.NoButton
        contentHeight: head.height + 28
        Glide { view: list }
        Column {
            id: head
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(680, list.width - 2 * Theme.margin)
            topPadding: 8
            Group {
                visible: page.query === ""
                FormRow {
                    title: page.working ? (Modpack.job === "update" ? qsTr("Updating") : Modpack.job === "repair" ? qsTr("Repairing") : qsTr("Installing"))
                        : page.absent ? qsTr("Not installed")
                        : page.offer ? qsTr("Modpack %1 is ready").arg(Modpack.latestVersion)
                        : Modpack.checking ? qsTr("Checking for updates")
                        : Modpack.checkError !== "" ? qsTr("Could not check for updates")
                        : qsTr("Up to date")
                    note: page.working ? Modpack.statusText
                        : page.absent ? (Modpack.downloadSize > 0 ? qsTr("%1 to download, plus Minecraft itself").arg(page.size(Modpack.downloadSize)) : Modpack.checkError !== "" ? Modpack.checkError : qsTr("Connect to the internet to install"))
                        : page.offer ? qsTr("%1 to download. Your worlds and settings stay as they are.").arg(page.size(Modpack.downloadSize))
                        : Modpack.checkError !== "" ? Modpack.checkError
                        : Modpack.lastChecked !== "" ? qsTr("Checked %1").arg(Modpack.lastChecked) : ""
                    height: 58
                    Row {
                        Button { visible: page.offer || page.absent; prominent: true; enabled: Game.phase === "idle"; text: page.offer ? qsTr("Update") : qsTr("Install"); label: page.offer ? qsTr("Update modpack") : qsTr("Install modpack"); onClicked: page.offer ? Modpack.update() : Modpack.install() }
                        Button { visible: !page.offer && Modpack.phase === "ready"; enabled: !Modpack.checking; text: qsTr("Check Now"); label: qsTr("Check for modpack updates"); onClicked: Modpack.check() }
                        Button { visible: page.working && Modpack.canCancel; text: qsTr("Cancel"); onClicked: Modpack.cancel() }
                    }
                }
                Item { visible: page.working; width: parent.width; height: 18; Meter { x: 14; width: parent.width - 28; progress: Modpack.progress } }
                Fact { name: qsTr("Version"); value: Modpack.version !== "" ? Modpack.version : Modpack.latestVersion }
                Fact { name: qsTr("Minecraft"); value: Modpack.mcVersion }
                Fact { name: qsTr("Fabric"); value: Modpack.fabricVersion }
            }
            Item { width: 1; height: 24; visible: news.visible }
            Group {
                id: news
                visible: page.query === "" && Modpack.changelog !== ""
                title: page.offer ? qsTr("What’s New in %1").arg(Modpack.latestVersion) : qsTr("What’s New")
                Label { width: parent.width; padding: 14; topPadding: 12; bottomPadding: 12; text: Modpack.changelog; wrapMode: Text.WordWrap; lineHeight: 1.35; elide: Text.ElideNone }
            }
            Item { width: 1; height: page.query === "" ? 24 : 4 }
            Item {
                width: parent.width; height: 26
                Label { x: 12; strong: true; text: page.query === "" ? qsTr("Mods") : qsTr("Mods matching “%1”").arg(search.text.trim()) }
                Label { anchors { right: parent.right; rightMargin: 12 } color: Theme.textSoft; font.features: { "tnum": 1 } text: mods.count }
            }
            Rectangle {
                width: parent.width; height: rows.height
                radius: Theme.groupRadius; color: Theme.group
                Column {
                    id: rows
                    width: parent.width
                    Repeater {
                        id: mods
                        model: page.query === "" ? Modpack.mods : Modpack.mods.filter(m => m.name.toLowerCase().includes(page.query) || m.file.toLowerCase().includes(page.query))
                        Item {
                            id: mod
                            required property var modelData
                            required property int index
                            width: rows.width; height: 36
                            Rectangle { visible: mod.index > 0; x: 14; width: parent.width - 14; height: 1; color: Theme.line }
                            Label { x: 14; width: parent.width - 120; anchors.verticalCenter: parent.verticalCenter; text: mod.modelData.name }
                            Label { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: page.size(mod.modelData.size); color: Theme.textSoft; font.features: { "tnum": 1 } }
                        }
                    }
                }
            }
            Label {
                x: 12; width: parent.width - 24; topPadding: 8
                font.pixelSize: Theme.small; color: Theme.textSoft; wrapMode: Text.WordWrap
                text: mods.count > 0 ? qsTr("Mods are installed and updated together with the modpack.") : page.query !== "" ? qsTr("No mod has that name.") : qsTr("The mods appear once the modpack has been found online.")
            }
        }
    }

    component Fact: FormRow {
        property string name: ""
        property string value: ""
        visible: value !== ""
        title: name; height: 36
        Label { text: parent.parent.value; color: Theme.textSoft; font.features: { "tnum": 1 } }
    }
}
