import QtQuick

// Flickable with eased wheel travel and a scroll indicator that keeps quiet.
Flickable {
    id: f
    property real target: contentY
    signal moved() // by the reader, not by go()
    onMovementStarted: moved()
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    interactive: contentHeight > height
    acceptedButtons: Qt.NoButton
    function go(y) {
        target = Math.max(0, Math.min(contentHeight - height, y))
        travel.to = target
        travel.restart()
    }
    NumberAnimation {
        id: travel
        target: f; property: "contentY"
        duration: Theme.still ? 0 : 340
        easing.type: Easing.OutCubic
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (e) => {
            if (f.contentHeight <= f.height) return
            f.moved()
            if (e.pixelDelta.y !== 0) {
                travel.stop()
                f.contentY = Math.max(0, Math.min(f.contentHeight - f.height, f.contentY - e.pixelDelta.y))
            } else {
                f.go((travel.running ? f.target : f.contentY) - e.angleDelta.y * 0.9)
            }
        }
    }
    Rectangle {
        parent: f
        z: 5
        x: f.width - 7
        width: 3; radius: 1.5
        readonly property real ratio: f.height / Math.max(1, f.contentHeight)
        visible: ratio < 1
        height: Math.max(28, f.height * ratio)
        y: (f.height - height) * (f.contentY / Math.max(1, f.contentHeight - f.height))
        color: Theme.cream
        opacity: f.moving || travel.running || lane.hovered ? 0.4 : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
    }
    HoverHandler { id: lane }
}
