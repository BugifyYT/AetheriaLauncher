import QtQuick

// A full-height sheet of ink that slides over the hillside. Content follows a beat later.
Item {
    id: p
    property bool open: false
    property real planeWidth: 700
    default property alias content: inner.data
    width: planeWidth
    visible: x > -planeWidth + 0.5
    enabled: open
    x: open ? 0 : -planeWidth
    Behavior on x { NumberAnimation { duration: Theme.still ? 0 : p.open ? 760 : 520; easing.type: Easing.BezierSpline; easing.bezierCurve: p.open ? Theme.glide : Theme.travel } }
    Rectangle { anchors.fill: parent; color: Theme.ink }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => w.accepted = true }
    Item {
        id: inner
        anchors { fill: parent; topMargin: Theme.barHeight }
        opacity: p.open ? 1 : 0
        transform: Translate {
            x: p.open ? 0 : -46
            Behavior on x { NumberAnimation { duration: Theme.still ? 0 : 900; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        }
        Behavior on opacity { NumberAnimation { duration: p.open ? Theme.slow : Theme.quick } }
    }
}
