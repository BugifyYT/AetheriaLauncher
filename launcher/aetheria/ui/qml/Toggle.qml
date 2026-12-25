import QtQuick

Tap {
    id: t
    property bool checked: false
    signal toggled(bool value)
    implicitWidth: 38; implicitHeight: 22
    focusRadius: 11
    Accessible.role: Accessible.CheckBox
    Accessible.checked: checked
    onClicked: toggled(!checked)
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: t.checked ? Theme.accent : (t.hovered ? Theme.controlHover : Theme.control)
        Behavior on color { ColorAnimation { duration: Theme.base } }
        Rectangle {
            y: 2; height: 18; width: t.pressed ? 22 : 18
            radius: 9
            x: t.checked ? parent.width - width - 2 : 2
            color: "#ffffff"
            Behavior on x { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
            Behavior on width { NumberAnimation { duration: Theme.quick } }
        }
    }
}
