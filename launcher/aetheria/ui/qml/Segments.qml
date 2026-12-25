import QtQuick

// A few choices side by side, with one marker that travels between them.
Item {
    id: s
    property var options: []      // [{ key, text }]
    property string current: ""
    signal picked(string key)
    implicitHeight: 28
    implicitWidth: row.width + 4
    readonly property int index: options.findIndex(o => o.key === current)
    Rectangle { anchors.fill: parent; radius: Theme.radius + 1; color: Theme.hover }
    Rectangle {
        readonly property Item target: rep.count > s.index && s.index >= 0 ? rep.itemAt(s.index) : null
        visible: target !== null
        x: target ? target.x + 2 : 0; y: 2
        width: target ? target.width : 0
        height: s.height - 4
        radius: Theme.radius - 1
        color: Theme.controlHover
        Behavior on x { enabled: s.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
        Behavior on width { enabled: s.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    }
    Row {
        id: row
        x: 2; y: 2
        Repeater {
            id: rep
            model: s.options
            Tap {
                id: seg
                required property var modelData
                readonly property bool here: modelData.key === s.current
                label: modelData.text
                Accessible.role: Accessible.RadioButton
                Accessible.checked: here
                width: words.implicitWidth + 26; height: s.height - 4
                focusRadius: Theme.radius - 1
                onClicked: s.picked(modelData.key)
                Label {
                    id: words
                    anchors.centerIn: parent
                    text: seg.modelData.text
                    font.weight: Font.Medium
                    color: seg.here || seg.hovered ? Theme.text : Theme.textSoft
                    Behavior on color { ColorAnimation { duration: Theme.quick } }
                }
            }
        }
    }
}
