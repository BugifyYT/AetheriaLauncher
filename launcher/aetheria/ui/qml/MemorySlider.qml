import QtQuick
import Aetheria.Core

// Memory as a wall of blocks, half a gigabyte each. Drag, click or use the arrow keys.
FocusScope {
    id: m
    property int value: 4096
    property int maximum: 16384
    property int recommended: 4096
    signal moved(int mib)
    signal committed(int mib)
    readonly property int step: maximum > 32768 ? 1024 : 512
    readonly property int count: Math.max(4, Math.floor(maximum / step))
    readonly property real gap: count > 48 ? 1 : 3
    readonly property real cell: (width + gap) / count
    readonly property int filled: Math.round(value / step)
    height: 34
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: qsTr("Memory for Minecraft")
    function pick(x) { const v = Math.max(2, Math.min(count, Math.ceil(x / cell))) * step; if (v !== value) moved(v) }
    Keys.onRightPressed: { moved(Math.min(count * step, value + step)); committed(value) }
    Keys.onLeftPressed: { moved(Math.max(2 * step, value - step)); committed(value) }
    Repeater {
        model: m.count
        Rectangle {
            id: b
            required property int index
            readonly property bool on: index < m.filled
            readonly property bool heavy: (index + 1) * m.step > m.maximum * 0.75
            x: index * m.cell; width: m.cell - m.gap
            height: on ? 26 : 18
            anchors.bottom: parent.bottom
            color: on ? (heavy ? Theme.ember : Theme.lamp) : (area.containsMouse && area.mouseX > x ? "#3a3349" : Theme.inkHover)
            Behavior on height { NumberAnimation { duration: Theme.still ? 0 : 180 + b.index * 2; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: Theme.quick } }
        }
    }
    Rectangle { anchors { fill: parent; margins: -6 } visible: m.activeFocus && Shell.keyboardNavigation; color: "transparent"; radius: 8; border { width: 2; color: Theme.lamp } }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: (e) => m.pick(e.x)
        onPositionChanged: (e) => { if (pressed) m.pick(e.x) }
        onReleased: m.committed(m.value)
    }
}
