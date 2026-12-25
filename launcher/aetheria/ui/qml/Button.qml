import QtQuick

// `prominent` is for the one thing a screen wants from you. Everything else is plain.
Tap {
    id: b
    property string text: ""
    property string icon: ""
    property bool prominent: false
    property bool big: false
    readonly property color ink: prominent ? Theme.accentInk : Theme.text
    label: text
    focusRadius: face.radius
    implicitHeight: big ? 40 : 28
    implicitWidth: Math.max(big ? 128 : 60, row.width + (big ? 44 : 26))
    opacity: enabled ? 1 : 0.4
    Behavior on opacity { NumberAnimation { duration: Theme.quick } }
    Rectangle {
        id: face
        anchors.fill: parent
        radius: b.big ? 9 : Theme.radius
        color: b.prominent ? (b.pressed ? Theme.accentPress : b.hovered ? Theme.accentHover : Theme.accent)
             : (b.pressed ? Theme.controlPress : b.hovered ? Theme.controlHover : Theme.control)
        Behavior on color { ColorAnimation { duration: b.pressed ? 0 : Theme.quick } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: b.big ? 8 : 6
        Symbol { visible: b.icon !== ""; name: b.icon; color: b.ink; width: b.big ? 16 : 14; height: width; anchors.verticalCenter: parent.verticalCenter }
        Label { text: b.text; color: b.ink; font.weight: b.prominent ? Font.DemiBold : Font.Medium; font.pixelSize: b.big ? Theme.large : Theme.body; anchors.verticalCenter: parent.verticalCenter }
    }
}
