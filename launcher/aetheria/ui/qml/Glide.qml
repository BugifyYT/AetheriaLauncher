import QtQuick

// Smooth wheel travel and a scroll bar that shows up only while it is useful.
Item {
    id: g
    required property Flickable view
    readonly property real first: view.originY - view.topMargin
    readonly property real last: Math.max(first, view.originY + view.contentHeight + view.bottomMargin - view.height)
    readonly property bool scrolls: last > first + 1
    property real target: 0
    parent: view
    anchors.fill: parent
    z: 5
    function go(y) {
        target = Math.max(first, Math.min(last, y))
        travel.to = target
        travel.restart()
    }
    NumberAnimation { id: travel; target: g.view; property: "contentY"; duration: Theme.still ? 0 : 280; easing.type: Easing.OutCubic }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (e) => {
            if (!g.scrolls) return
            if (e.pixelDelta.y !== 0) {
                travel.stop()
                g.view.contentY = Math.max(g.first, Math.min(g.last, g.view.contentY - e.pixelDelta.y))
            } else {
                g.go((travel.running ? g.target : g.view.contentY) - e.angleDelta.y * 0.9)
            }
            linger.restart()
        }
    }
    Timer { id: linger; interval: 700 }
    Rectangle {
        id: bar
        readonly property real room: g.height - 8
        readonly property bool awake: linger.running || travel.running || lane.hovered || drag.active
        visible: g.scrolls
        x: g.width - width - 3
        y: 4 + (room - height) * Math.max(0, Math.min(1, (g.view.contentY - g.first) / Math.max(1, g.last - g.first)))
        width: lane.hovered || drag.active ? 8 : 5
        height: Math.max(32, room * g.height / Math.max(1, g.last - g.first + g.height))
        radius: width / 2
        color: "#ffffff"
        opacity: awake ? 0.32 : 0
        Behavior on opacity { NumberAnimation { duration: 240 } }
        Behavior on width { NumberAnimation { duration: Theme.quick } }
    }
    Item {
        visible: g.scrolls
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 14
        HoverHandler { id: lane }
        DragHandler {
            id: drag
            target: null
            property real start: 0
            onActiveChanged: if (active) { travel.stop(); start = g.view.contentY }
            onTranslationChanged: if (active) g.view.contentY = Math.max(g.first, Math.min(g.last, start + translation.y / Math.max(1, bar.room - bar.height) * (g.last - g.first)))
        }
    }
}
