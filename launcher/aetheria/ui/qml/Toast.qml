import QtQuick
import QtQuick.Effects

// Says one thing and leaves.
Item {
    id: n
    function say(text) { label.text = text; show.restart() }
    height: 36
    width: label.implicitWidth + 32
    opacity: 0
    visible: opacity > 0
    RectangularShadow { anchors.fill: parent; radius: 18; blur: 24; offset.y: 6; color: "#80000000" }
    Rectangle { anchors.fill: parent; radius: 18; color: Theme.raised; border { width: 1; color: Theme.line } }
    Label { id: label; anchors.centerIn: parent; Accessible.role: Accessible.AlertMessage; Accessible.name: text }
    transform: Translate { id: rise }
    SequentialAnimation {
        id: show
        ParallelAnimation {
            NumberAnimation { target: n; property: "opacity"; to: 1; duration: Theme.base }
            NumberAnimation { target: rise; property: "y"; from: Theme.still ? 0 : -10; to: 0; duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease }
        }
        PauseAnimation { duration: 3200 }
        NumberAnimation { target: n; property: "opacity"; to: 0; duration: Theme.base }
    }
}
