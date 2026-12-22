import QtQuick

// Drops from the bar, anchored to whatever opened it.
Item {
    id: p
    property bool open: false
    property real rightEdge: 0
    property real panelWidth: 300
    property alias panelHeight: panel.height
    default property alias content: panel.data
    signal dismissed()
    anchors.fill: parent
    visible: panel.opacity > 0.01
    enabled: open
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: p.dismissed(); onWheel: (w) => w.accepted = true }
    Keys.onEscapePressed: p.dismissed()
    onOpenChanged: if (open) forceActiveFocus()
    Rectangle { // a single, tight contact shadow
        anchors.fill: panel; anchors.margins: -1
        radius: panel.radius + 1; color: "#000000"; opacity: 0.35 * panel.opacity; scale: panel.scale; transformOrigin: Item.TopRight
        transform: Translate { y: 3 }
    }
    Rectangle {
        id: panel
        x: Math.round(Math.max(12, Math.min(p.width - width - 12, p.rightEdge - width)))
        y: Theme.barHeight - 4
        width: p.panelWidth
        radius: 12
        color: Theme.inkRaised
        clip: true
        transformOrigin: Item.TopRight
        opacity: p.open ? 1 : 0
        scale: p.open ? 1 : 0.94
        Behavior on opacity { NumberAnimation { duration: p.open ? 140 : 110 } }
        Behavior on scale { NumberAnimation { duration: Theme.still ? 0 : p.open ? 320 : 110; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        Behavior on height { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    }
}
