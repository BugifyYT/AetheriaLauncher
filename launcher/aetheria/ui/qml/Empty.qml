import QtQuick

// What a page says while there is nothing on it.
Column {
    id: e
    property string icon: ""
    property string title: ""
    property string text: ""
    anchors.centerIn: parent
    width: 320
    spacing: 6
    Symbol { anchors.horizontalCenter: parent.horizontalCenter; name: e.icon; width: 32; height: 32; weight: 1; color: Theme.textFaint }
    Item { width: 1; height: 4 }
    Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: e.title; font.pixelSize: Theme.large; strong: true }
    Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: e.text; color: Theme.textSoft; wrapMode: Text.WordWrap; lineHeight: 1.3 }
}
