import QtQuick

// A row of choices with one travelling highlight.
Item {
    id: s
    property var options: []      // [{ key, text }]
    property string current: ""
    signal picked(string key)
    implicitHeight: 34
    implicitWidth: row.width + 6
    readonly property int index: { for (let i = 0; i < options.length; ++i) if (options[i].key === current) return i; return -1 }
    Rectangle { anchors.fill: parent; radius: 9; color: Theme.inkRaised }
    Rectangle {
        readonly property Item target: s.index >= 0 && rep.count > s.index ? rep.itemAt(s.index) : null
        visible: target !== null
        x: target ? target.x + 3 : 0; y: 3
        width: target ? target.width : 0
        height: s.height - 6
        radius: 7
        color: "#3a3349"
        Behavior on x { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        Behavior on width { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    }
    Row {
        id: row
        x: 3; height: parent.height
        Repeater {
            id: rep
            model: s.options
            Tap {
                required property var modelData
                label: modelData.text
                width: t.implicitWidth + 24; height: s.height
                focusInset: 2
                onClicked: s.picked(modelData.key)
                Label {
                    id: t
                    anchors.centerIn: parent
                    text: parent.modelData.text
                    font.pixelSize: 13
                    color: parent.modelData.key === s.current ? Theme.cream : parent.hovered ? Theme.cream : Theme.creamSoft
                }
            }
        }
    }
}
