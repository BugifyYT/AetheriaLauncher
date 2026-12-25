import QtQuick
import QtQuick.Effects

// A panel that opens above whatever asked for it, in the lower left where the account and updates live.
FocusScope {
    id: m
    property bool open: false
    property real bottomEdge: height - 62
    property real panelWidth: 280
    property alias panelHeight: panel.height
    default property alias content: panel.data
    signal dismissed()
    anchors.fill: parent
    visible: panel.opacity > 0.01
    enabled: open
    onOpenChanged: if (open) forceActiveFocus()
    Keys.onEscapePressed: dismissed()
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onPressed: m.dismissed(); onWheel: (w) => w.accepted = true }
    RectangularShadow { anchors.fill: panel; radius: panel.radius; blur: 28; offset.y: 8; color: "#80000000"; opacity: panel.opacity; scale: panel.scale; transformOrigin: Item.BottomLeft }
    Rectangle {
        id: panel
        x: 10
        y: Math.round(m.bottomEdge - height)
        width: m.panelWidth
        radius: Theme.groupRadius
        color: Theme.raised
        border { width: 1; color: Theme.line }
        clip: true
        transformOrigin: Item.BottomLeft
        opacity: m.open ? 1 : 0
        scale: m.open || Theme.still ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
        Behavior on scale { enabled: m.open; NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    }
}
