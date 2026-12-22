import QtQuick

Item {
    id: r
    property string title: ""
    property string note: ""
    default property alias control: slot.data
    width: parent ? parent.width : 0
    height: Math.max(58, words.height + 24)
    Column {
        id: words
        anchors { left: parent.left; right: slot.left; rightMargin: 24; verticalCenter: parent.verticalCenter }
        spacing: 5
        Label { width: parent.width; text: r.title; strong: true }
        Label { visible: r.note !== ""; width: parent.width; text: r.note; wrapMode: Text.WordWrap; font.pixelSize: 13; lineHeight: 1.3; color: Theme.creamSoft }
    }
    Item {
        id: slot
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: childrenRect.width; height: childrenRect.height
    }
}
