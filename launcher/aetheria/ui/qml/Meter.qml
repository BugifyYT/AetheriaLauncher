import QtQuick

Rectangle {
    id: m
    property real progress: 0
    implicitHeight: 4
    radius: height / 2
    color: Theme.control
    Accessible.role: Accessible.ProgressBar
    Accessible.name: Math.round(progress * 100) + "%"
    Rectangle {
        height: parent.height; radius: parent.radius
        width: parent.width * Math.max(0, Math.min(1, m.progress))
        color: Theme.accent
        Behavior on width { NumberAnimation { duration: Theme.still ? 0 : 400; easing.type: Easing.OutCubic } }
    }
}
