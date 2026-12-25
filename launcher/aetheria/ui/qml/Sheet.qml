import QtQuick
import QtQuick.Effects

// For the few things that need an answer before anything else.
FocusScope {
    id: s
    property bool open: false
    property real sheetWidth: 420
    property alias sheetHeight: panel.height
    default property alias content: panel.data
    signal dismissed()
    anchors.fill: parent
    visible: panel.opacity > 0.01
    enabled: open
    onOpenChanged: if (open) forceActiveFocus()
    Keys.onEscapePressed: dismissed()
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: s.open ? 0.45 : 0; Behavior on opacity { NumberAnimation { duration: Theme.base } } }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onWheel: (w) => w.accepted = true }
    RectangularShadow { anchors.fill: panel; radius: panel.radius; blur: 48; offset.y: 16; color: "#8c000000"; opacity: panel.opacity; scale: panel.scale }
    Rectangle {
        id: panel
        width: s.sheetWidth
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) * 0.45)
        radius: 12; color: Theme.raised
        border { width: 1; color: Theme.line }
        opacity: s.open ? 1 : 0
        scale: s.open || Theme.still ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: s.open ? Theme.base : Theme.quick } }
        Behavior on scale { enabled: s.open; NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    }
}
