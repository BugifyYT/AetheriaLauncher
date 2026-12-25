import QtQuick
import Aetheria.Core

Page {
    id: page
    title: qsTr("Screenshots")
    scrolled: grid.contentY > grid.originY
    signal picked(int index, rect from)
    onOpenChanged: if (open) Library.refresh()
    tools: [
        Button { text: qsTr("Manage"); enabled: Modpack.phase === "ready"; onClicked: Game.openPage("shots") },
        IconButton { icon: "folder"; label: qsTr("Open screenshots folder"); enabled: Modpack.phase !== "absent"; onClicked: Library.openFolder("shots") }
    ]

    Empty { visible: grid.count === 0; icon: "screenshots"; title: qsTr("No screenshots yet"); text: qsTr("Press F2 in the game to take one.") }

    GridView {
        id: grid
        readonly property int gap: 14
        readonly property int columns: Math.max(2, Math.floor((width + gap) / 250))
        anchors { fill: parent; leftMargin: Theme.margin; rightMargin: Theme.margin - gap }
        clip: true
        model: Library.screenshots
        cellWidth: Math.floor(width / columns)
        cellHeight: Math.round((cellWidth - gap) * 9 / 16) + 36
        boundsBehavior: Flickable.StopAtBounds
        acceptedButtons: Qt.NoButton
        topMargin: 4; bottomMargin: 12
        Glide { view: grid; anchors.rightMargin: -(Theme.margin - grid.gap) }
        delegate: Tap {
            id: shot
            required property var modelData
            required property int index
            width: grid.cellWidth - grid.gap; height: grid.cellHeight - 10
            label: qsTr("Screenshot, %1").arg(modelData.name)
            ringInside: true
            onClicked: { const p = frame.mapToItem(null, 0, 0); page.picked(index, Qt.rect(p.x, p.y, frame.width, frame.height)) }
            Rectangle {
                id: frame
                width: parent.width; height: Math.round(width * 9 / 16)
                radius: Theme.radius; color: Theme.group
                RoundedImage { anchors.fill: parent; source: shot.modelData.url; sourceSize.width: 520 }
                Rectangle { anchors.fill: parent; radius: Theme.radius; color: "#ffffff"; opacity: shot.hovered ? 0.08 : 0; Behavior on opacity { NumberAnimation { duration: Theme.quick } } }
            }
            Label { anchors { top: frame.bottom; topMargin: 6 } width: parent.width; text: shot.modelData.name.charAt(0).toUpperCase() + shot.modelData.name.slice(1); font.pixelSize: Theme.small; color: Theme.textSoft }
        }
    }
}
