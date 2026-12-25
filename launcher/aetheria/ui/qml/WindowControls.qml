import QtQuick
import Aetheria.Core

// Minimize, maximize and close, where Windows users reach for them. Other systems draw their own.
Row {
    id: c
    visible: Shell.customChrome
    height: Theme.barHeight
    readonly property int cell: 40
    rightPadding: 6
    function holds(x, y) { const p = mapFromItem(null, x, y); return visible && p.x >= 0 && p.y >= 0 && p.y < height }
    function isMaximize(x, y) { const p = mapFromItem(null, x, y); return visible && p.x >= cell && p.x < cell * 2 && p.y >= 0 && p.y < height }
    Repeater {
        model: ["minimize", Shell.maximized ? "restore" : "maximize", "close"]
        Item { // the whole corner is the target, the shape inside is smaller
            id: b
            required property string modelData
            required property int index
            readonly property bool hot: hover.hovered || (index === 1 && Shell.maximizeHovered)
            width: c.cell + (index === 2 ? c.rightPadding : 0); height: c.height
            Rectangle {
                x: (c.cell - width) / 2; anchors.verticalCenter: parent.verticalCenter
                width: 30; height: 28; radius: Theme.radius
                color: b.index === 2 ? "#d9483b" : "#26ffffff"
                opacity: b.hot ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.quick } }
                Symbol { parent: b; x: (c.cell - width) / 2; anchors.verticalCenter: parent.verticalCenter; name: b.modelData; width: 15; height: 15; weight: 1.4 }
            }
            HoverHandler { id: hover }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: b.index === 0 ? Shell.minimize() : b.index === 1 ? Shell.toggleMaximize() : Shell.close() }
            Accessible.role: Accessible.Button
            Accessible.name: [qsTr("Minimize"), Shell.maximized ? qsTr("Restore") : qsTr("Maximize"), qsTr("Close")][index]
        }
    }
}
