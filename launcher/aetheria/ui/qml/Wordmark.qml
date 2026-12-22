import QtQuick

// "Aetheria", block by block. While something is being installed the blocks are the progress.
Item {
    id: w
    property real built: 1
    property bool working: false
    property int block: 4
    implicitWidth: 127 * block
    implicitHeight: 31 * block
    Accessible.role: Accessible.Graphic
    Accessible.name: "Aetheria"
    Behavior on built { NumberAnimation { duration: Theme.still ? 0 : 500; easing.type: Easing.OutCubic } }
    property real glow: working ? 1 : 0
    Behavior on glow { NumberAnimation { duration: Theme.still ? 0 : 1400 } }
    property real reveal: Theme.still ? 1 : 0
    NumberAnimation on reveal { running: !Theme.still; from: 0; to: 1; duration: 1500; easing.type: Easing.OutSine }
    Image { id: maskTex; source: "../assets/wordmark.png"; visible: false; smooth: false }
    ShaderEffect {
        anchors.fill: parent
        property var mask: maskTex
        property real reveal: w.reveal
        property real built: w.built
        property real glow: w.glow
        property vector2d cells: Qt.vector2d(127, 31)
        property color tone: Theme.cream
        property color lamp: "#ffc95c"
        fragmentShader: "../shaders/wordmark.frag.qsb"
    }
}
