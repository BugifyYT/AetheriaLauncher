import QtQuick

// A quiet action: words, no box. An underline draws itself on hover.
Tap {
    id: a
    property string text: ""
    property color color: Theme.cream
    property string icon: ""
    property int size: 14
    label: text
    focusInset: -6
    implicitWidth: row.width
    implicitHeight: Math.max(28, row.height + 8)
    opacity: enabled ? 1 : 0.4
    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 7
        Glyph {
            visible: a.icon !== ""
            name: a.icon; color: words.color
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            id: words
            text: a.text
            strong: true
            font.pixelSize: a.size
            color: a.color
            opacity: a.hovered || a.activeFocus ? 1 : 0.86
            Rectangle {
                y: parent.height + 1
                height: 1.5
                width: a.hovered ? parent.width : 0
                color: parent.color
                Behavior on width { NumberAnimation { duration: Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
            }
        }
    }
}
