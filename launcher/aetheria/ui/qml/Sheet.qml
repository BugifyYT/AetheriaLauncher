import QtQuick

// Centre-stage sheet for the few things that deserve full attention.
FocusScope {
    id: s
    property bool open: false
    property bool dismissable: true
    property real sheetWidth: 460
    property alias sheetHeight: panel.height
    default property alias content: panel.data
    signal dismissed()
    anchors.fill: parent
    visible: panel.opacity > 0.01
    enabled: open
    onOpenChanged: if (open) forceActiveFocus()
    Keys.onEscapePressed: if (dismissable) dismissed()
    Rectangle { anchors.fill: parent; color: "#08060c"; opacity: s.open ? 0.62 : 0; Behavior on opacity { NumberAnimation { duration: Theme.base } } }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onPressed: if (s.dismissable) s.dismissed(); onWheel: (w) => w.accepted = true }
    Rectangle {
        id: panel
        width: s.sheetWidth
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2) + (s.open ? 0 : 26)
        radius: 14; color: Theme.ink
        opacity: s.open ? 1 : 0
        Behavior on y { NumberAnimation { duration: Theme.still ? 0 : s.open ? 520 : 160; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        Behavior on opacity { NumberAnimation { duration: s.open ? Theme.base : 120 } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    }
}
