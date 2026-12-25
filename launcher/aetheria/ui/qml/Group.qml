import QtQuick

// Rows that belong together, on one inset surface with a line between them.
Column {
    id: g
    property string title: ""
    property string note: ""
    default property alias rows: body.data
    width: parent ? parent.width : 0
    Label { visible: g.title !== ""; x: 12; text: g.title; strong: true; bottomPadding: 8 }
    Rectangle {
        width: parent.width
        height: body.height
        radius: Theme.groupRadius
        color: Theme.group
        Column { id: body; width: parent.width }
    }
    Label { visible: g.note !== ""; x: 12; width: parent.width - 24; topPadding: 8; text: g.note; font.pixelSize: Theme.small; color: Theme.textSoft; wrapMode: Text.WordWrap; lineHeight: 1.25 }
}
