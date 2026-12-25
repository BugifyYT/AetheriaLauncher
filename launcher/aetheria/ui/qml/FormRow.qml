import QtQuick

Item {
    id: r
    property string title: ""
    property string note: ""
    property color noteColor: Theme.textSoft
    property bool divided: true // a line above, unless this row comes first
    default property alias control: slot.data
    width: parent ? parent.width : 0
    height: Math.max(44, words.height + 22)
    Rectangle { visible: r.divided && r.y > 0; x: 14; width: parent.width - 14; height: 1; color: Theme.line }
    Column {
        id: words
        anchors { left: parent.left; leftMargin: 14; right: slot.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
        spacing: 3
        Label { width: parent.width; text: r.title }
        Label { visible: r.note !== ""; width: parent.width; text: r.note; wrapMode: Text.WordWrap; maximumLineCount: 4; font.pixelSize: Theme.small; lineHeight: 1.2; color: r.noteColor }
    }
    Item {
        id: slot
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        width: childrenRect.width; height: childrenRect.height
    }
}
