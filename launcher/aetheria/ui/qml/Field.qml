import QtQuick

FocusScope {
    id: f
    property alias text: input.text
    property alias input: input
    property string placeholder: ""
    property string icon: ""
    property string label: placeholder
    signal accepted()
    signal edited(string text)
    implicitHeight: 28
    implicitWidth: 220
    Rectangle {
        anchors { fill: parent; margins: -3 }
        radius: Theme.radius + 3
        color: Qt.alpha(Theme.accent, 0.45)
        opacity: input.activeFocus ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
    }
    Rectangle { anchors.fill: parent; radius: Theme.radius; color: Theme.window }
    Rectangle { anchors.fill: parent; radius: Theme.radius; color: Theme.selected }
    HoverHandler { cursorShape: Qt.IBeamCursor }
    Symbol { visible: f.icon !== ""; name: f.icon; color: Theme.textSoft; x: 8; width: 14; height: 14; anchors.verticalCenter: parent.verticalCenter }
    TextInput {
        id: input
        focus: true
        activeFocusOnTab: true
        anchors { fill: parent; leftMargin: f.icon !== "" ? 28 : 9; rightMargin: 9 }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Theme.text
        selectionColor: Theme.accent
        selectedTextColor: Theme.accentInk
        selectByMouse: true
        font { family: Theme.sans; pixelSize: Theme.body; hintingPreference: Font.PreferNoHinting }
        onAccepted: f.accepted()
        onTextEdited: f.edited(text)
        Accessible.name: f.label
        Label {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: input.horizontalAlignment
            text: f.placeholder
            color: Theme.textFaint
            visible: input.text === "" && input.preeditText === ""
        }
    }
}
