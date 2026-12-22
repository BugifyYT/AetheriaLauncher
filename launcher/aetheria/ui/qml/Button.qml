import QtQuick

// Solid button. `tone` decides who is speaking: "lamp" (the realm),
// "roof" (the launcher) or "plain".
Tap {
    id: b
    property string text: ""
    property string tone: "plain"
    property string icon: ""
    property int size: 14
    label: text
    focusRadius: 13
    implicitHeight: 38
    implicitWidth: row.width + 34
    opacity: enabled ? 1 : 0.45
    readonly property color face: tone === "lamp" ? Theme.lamp : tone === "roof" ? Theme.roof : Theme.inkHover
    readonly property color ink: tone === "plain" ? Theme.cream : tone === "roof" ? "#141a3c" : Theme.lampInk
    Rectangle {
        anchors.fill: parent
        radius: 9
        color: b.hovered ? Qt.lighter(b.face, b.tone === "plain" ? 1.28 : 1.06) : b.face
        scale: b.pressed ? 0.97 : 1
        Behavior on color { ColorAnimation { duration: Theme.quick } }
        Behavior on scale { NumberAnimation { duration: b.pressed ? 70 : 240; easing.type: Easing.OutBack } }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Glyph { visible: b.icon !== ""; name: b.icon; color: b.ink; anchors.verticalCenter: parent.verticalCenter }
            Label { text: b.text; strong: true; font.pixelSize: b.size; color: b.ink }
        }
    }
}
