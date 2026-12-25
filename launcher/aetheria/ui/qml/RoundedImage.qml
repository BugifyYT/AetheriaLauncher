import QtQuick

// A picture with clean round corners, cropped to fill.
Item {
    id: r
    property alias source: img.source
    property alias sourceSize: img.sourceSize
    property alias status: img.status
    property real radius: Theme.radius
    property bool crisp: false
    Image { id: img; visible: false; asynchronous: true; smooth: !r.crisp; mipmap: !r.crisp }
    ShaderEffect {
        anchors.fill: parent
        visible: opacity > 0
        opacity: img.status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
        property var source: img
        property vector2d size: Qt.vector2d(width, height)
        property real radius: r.radius
        readonly property real ratio: (img.implicitWidth / Math.max(1, img.implicitHeight)) / (width / Math.max(1, height))
        property vector2d crop: ratio > 1 ? Qt.vector2d(1 / ratio, 1) : Qt.vector2d(1, ratio)
        fragmentShader: "../shaders/rounded.frag.qsb"
    }
}
