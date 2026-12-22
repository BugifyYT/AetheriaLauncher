import QtQuick

// A block that slides in a slot. Square, because everything here is.
Tap {
    id: t
    property bool checked: false
    signal toggled(bool value)
    implicitWidth: 42; implicitHeight: 24
    Accessible.role: Accessible.CheckBox
    Accessible.checked: checked
    onClicked: toggled(!checked)
    Rectangle {
        anchors.fill: parent
        radius: 6
        color: t.checked ? Theme.lamp : (t.hovered ? "#3a3349" : "#2f293d")
        Behavior on color { ColorAnimation { duration: Theme.base } }
        Rectangle {
            id: knob
            y: 4; width: t.pressed ? 20 : 16; height: 16
            radius: 3
            x: t.checked ? parent.width - width - 4 : 4
            color: t.checked ? Theme.lampInk : Theme.creamSoft
            Behavior on x { SpringAnimation { spring: Theme.still ? 100 : 5; damping: Theme.still ? 1 : 0.42; epsilon: 0.1 } }
            Behavior on width { NumberAnimation { duration: Theme.quick } }
            Behavior on color { ColorAnimation { duration: Theme.base } }
        }
    }
}
