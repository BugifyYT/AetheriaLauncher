import QtQuick

// A destination: a title in the window's top strip, its tools beside it, and the content below.
Item {
    id: p
    property bool open: false
    property string title: ""
    property bool scrolled: false
    property alias tools: tools.data
    default property alias content: body.data
    anchors.fill: parent
    enabled: open
    visible: opacity > 0
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: p.open ? Theme.base : 80 } }
    // Is this spot in the top strip one of the tools?
    function busyAt(x, y) { const q = tools.mapFromItem(p, x, y); return q.x >= -4 && q.x <= tools.width + 4 && q.y >= -4 && q.y <= tools.height + 4 }

    Label { x: Theme.margin; height: Theme.barHeight; verticalAlignment: Text.AlignVCenter; text: p.title; font.pixelSize: Theme.large; strong: true; Accessible.role: Accessible.Heading; Accessible.name: text }
    Row {
        id: tools
        anchors { right: parent.right; rightMargin: Theme.controlsWidth + 14 }
        y: (Theme.barHeight - height) / 2
        spacing: 8
    }
    Rectangle { y: Theme.barHeight - 1; width: parent.width; height: 1; color: Theme.line; opacity: p.scrolled ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.quick } } }
    Item {
        id: body
        anchors { fill: parent; topMargin: Theme.barHeight }
        transform: Translate {
            y: p.open ? 0 : 6
            Behavior on y { enabled: p.open; NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        }
    }
}
