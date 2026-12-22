import QtQuick

// A line that rises, says its piece and leaves.
Item {
    id: n
    property var queue: []
    function say(text) { label.text = text; show.restart() }
    height: 40
    width: label.implicitWidth + 54
    opacity: 0
    visible: opacity > 0
    Rectangle { anchors.fill: parent; radius: 9; color: Theme.ink }
    Star { x: 16; anchors.verticalCenter: parent.verticalCenter }
    Label { id: label; x: 36; anchors.verticalCenter: parent.verticalCenter }
    transform: Translate { id: rise; y: 16 }
    SequentialAnimation {
        id: show
        ParallelAnimation {
            NumberAnimation { target: n; property: "opacity"; to: 1; duration: 180 }
            NumberAnimation { target: rise; property: "y"; from: Theme.still ? 0 : 16; to: 0; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide }
        }
        PauseAnimation { duration: 3600 }
        NumberAnimation { target: n; property: "opacity"; to: 0; duration: 260 }
    }
}
