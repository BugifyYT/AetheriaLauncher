import QtQuick

// Player head, kept crisp: eight pixels are eight pixels.
Rectangle {
    id: f
    property url source: ""
    property string name: ""
    color: "#4a4260"
    Label { // offline players have no skin, so they get their initial
        anchors.centerIn: parent
        visible: f.source.toString() === ""
        text: f.name.charAt(0).toUpperCase()
        strong: true
        font.pixelSize: Math.round(f.height * 0.56)
    }
    Image {
        anchors.fill: parent
        source: f.source
        smooth: false
        cache: false
    }
}
