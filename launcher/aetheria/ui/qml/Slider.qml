import QtQuick
import Aetheria.Core

FocusScope {
    id: s
    property int from: 0
    property int to: 100
    property int step: 1
    property int value: 0
    property string label: ""
    property string valueText: value
    property bool warn: false
    signal moved(int value)
    implicitHeight: 24
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Accessible.description: valueText
    readonly property real fraction: Math.max(0, Math.min(1, (value - from) / Math.max(1, to - from)))
    function offer(v) { const n = Math.max(from, Math.min(to, Math.round(v / step) * step)); if (n !== value) moved(n) }
    Keys.onRightPressed: offer(value + step)
    Keys.onLeftPressed: offer(value - step)
    Rectangle { // track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 4; radius: 2
        color: Theme.control
        Rectangle {
            height: 4; radius: 2
            width: knob.x + knob.width / 2
            color: s.warn ? Theme.danger : Theme.accent
            Behavior on color { ColorAnimation { duration: Theme.base } }
        }
    }
    Rectangle {
        id: knob
        x: s.fraction * (s.width - width)
        anchors.verticalCenter: parent.verticalCenter
        width: 18; height: 18; radius: 9
        color: "#ffffff"
        scale: area.pressed ? 1.08 : 1
        Behavior on x { NumberAnimation { duration: Theme.still ? 0 : 90; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.quick } }
        Rectangle { anchors { fill: parent; margins: -3 } radius: 12; color: "transparent"; border { width: 3; color: Qt.alpha(Theme.accent, 0.6) } visible: s.activeFocus && Shell.keyboardNavigation }
    }
    MouseArea {
        id: area
        anchors { fill: parent; topMargin: -4; bottomMargin: -4 }
        preventStealing: true
        function at(x) { s.offer(s.from + (x - knob.width / 2) / Math.max(1, s.width - knob.width) * (s.to - s.from)) }
        onPressed: (e) => at(e.x)
        onPositionChanged: (e) => at(e.x)
    }
}
