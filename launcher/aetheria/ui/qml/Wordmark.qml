import QtQuick

// "Aetheria", set block by block. While the realm is being installed, the blocks are the progress.
Item {
    id: w
    property real built: 1
    property int block: 2
    implicitWidth: 127 * block
    implicitHeight: 31 * block
    Accessible.role: Accessible.Graphic
    Accessible.name: "Aetheria"
    Behavior on built { NumberAnimation { duration: Theme.still ? 0 : 500; easing.type: Easing.OutCubic } }
    Image { id: maskTex; source: "../assets/wordmark.png"; visible: false; smooth: false }
    ShaderEffect {
        anchors.fill: parent
        property var mask: maskTex
        property real built: w.built
        property vector2d cells: Qt.vector2d(127, 31)
        property color tone: Theme.text
        fragmentShader: "../shaders/wordmark.frag.qsb"
    }
}
