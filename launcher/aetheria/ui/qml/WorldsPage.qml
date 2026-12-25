import QtQuick
import Aetheria.Core

Page {
    id: page
    title: qsTr("Worlds")
    scrolled: list.contentY > list.originY
    signal signInRequested()
    readonly property bool ready: Game.phase === "idle" && Modpack.phase !== "working"
    onOpenChanged: if (open) { Library.refresh(); list.currentIndex = -1 }
    function play(folder) { if (Accounts.count === 0) signInRequested(); else Game.playWorld(folder) }
    tools: [
        Button { text: qsTr("Manage"); enabled: Modpack.phase === "ready"; onClicked: Game.openPage("worlds") },
        IconButton { icon: "folder"; label: qsTr("Open worlds folder"); enabled: Modpack.phase !== "absent"; onClicked: Library.openFolder("worlds") }
    ]

    Empty { visible: list.count === 0; icon: "worlds"; title: qsTr("No worlds yet"); text: qsTr("Worlds you create in Minecraft appear here.") }

    ListView {
        id: list
        anchors { fill: parent; leftMargin: Theme.margin - 12; rightMargin: Theme.margin - 12 }
        clip: true
        model: Library.worlds
        currentIndex: -1
        boundsBehavior: Flickable.StopAtBounds
        acceptedButtons: Qt.NoButton
        topMargin: 4; bottomMargin: 20
        spacing: 2
        Glide { view: list; anchors.rightMargin: -(Theme.margin - 12) }
        delegate: Tap {
            id: row
            required property var modelData
            required property int index
            readonly property bool picked: list.currentIndex === index
            width: list.width; height: 60
            label: modelData.name
            ringInside: true
            focusRadius: 8
            onClicked: { list.currentIndex = index; forceActiveFocus() }
            onDoubleClicked: if (page.ready) page.play(modelData.folder)
            Keys.onReturnPressed: if (page.ready) page.play(modelData.folder)
            Rectangle { anchors.fill: parent; radius: 8; color: row.picked ? Theme.selected : Theme.hover; opacity: row.picked || row.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.quick } } }
            WorldIcon { id: pic; x: 12; width: 40; height: 40; anchors.verticalCenter: parent.verticalCenter; source: row.modelData.icon }
            Column {
                anchors { left: pic.right; leftMargin: 14; right: go.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                spacing: 3
                Label { width: parent.width; text: row.modelData.name; font.weight: Font.Medium }
                Label { width: parent.width; text: row.modelData.detail; font.pixelSize: Theme.small; color: Theme.textSoft }
            }
            Button {
                id: go
                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                text: qsTr("Play"); label: qsTr("Play %1").arg(row.modelData.name)
                enabled: page.ready
                opacity: row.hovered || row.picked || activeFocus ? (enabled ? 1 : 0.4) : 0
                onClicked: page.play(row.modelData.folder)
            }
        }
    }
}
