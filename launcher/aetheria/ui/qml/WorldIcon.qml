import QtQuick

// A world's own picture. When `hot`, it offers to play.
Item {
    id: w
    property alias source: pic.source
    property bool hot: false
    Rectangle { anchors.fill: parent; radius: Theme.radius; color: Theme.control; Symbol { anchors.centerIn: parent; name: "worlds"; color: Theme.textFaint; visible: pic.status !== Image.Ready && !w.hot } }
    RoundedImage { id: pic; anchors.fill: parent; radius: Theme.radius }
    Rectangle {
        anchors.fill: parent; radius: Theme.radius; color: "#99000000"
        opacity: w.hot ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
        Symbol { anchors.centerIn: parent; name: "play"; color: "#ffffff" }
    }
}
