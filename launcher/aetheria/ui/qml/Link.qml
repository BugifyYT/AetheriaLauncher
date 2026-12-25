import QtQuick

// A quiet alternative next to a button.
Tap {
    id: l
    property string text: ""
    property color color: Theme.textSoft
    label: text
    implicitWidth: words.implicitWidth
    implicitHeight: 28
    opacity: enabled ? 1 : 0.4
    Label {
        id: words
        anchors.verticalCenter: parent.verticalCenter
        text: l.text
        font.weight: Font.Medium
        color: l.hovered ? Theme.text : l.color
        Behavior on color { ColorAnimation { duration: Theme.quick } }
    }
}
