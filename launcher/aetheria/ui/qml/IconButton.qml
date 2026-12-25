import QtQuick

// A toolbar button without words. `label` is what a screen reader says.
Tap {
    id: b
    property string icon: ""
    implicitWidth: 30; implicitHeight: 28
    opacity: enabled ? 1 : 0.4
    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: b.pressed ? Theme.selected : Theme.hover
        opacity: b.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
    }
    Symbol { anchors.centerIn: parent; name: b.icon; color: b.hovered ? Theme.text : Theme.textSoft }
}
