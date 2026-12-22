import QtQuick

FocusScope {
    id: f
    property alias text: input.text
    property alias input: input
    property string placeholder: ""
    property string icon: ""
    property bool wrong: false
    signal accepted()
    signal edited(string text)
    implicitHeight: 38
    implicitWidth: 260
    Rectangle {
        anchors.fill: parent
        radius: 9
        color: Theme.inkRaised
        border.width: input.activeFocus || f.wrong ? 1.5 : 0
        border.color: f.wrong ? Theme.ember : "#6d6480"
    }
    HoverHandler { cursorShape: Qt.IBeamCursor }
    Glyph { id: ic; visible: f.icon !== ""; name: f.icon; color: Theme.creamFaint; x: 12; anchors.verticalCenter: parent.verticalCenter }
    TextInput {
        id: input
        focus: true
        activeFocusOnTab: true
        anchors { fill: parent; leftMargin: f.icon !== "" ? 36 : 13; rightMargin: 13 }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Theme.cream
        selectionColor: Theme.lamp
        selectedTextColor: Theme.lampInk
        selectByMouse: true
        font { family: Theme.sans; pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
        onAccepted: f.accepted()
        onTextEdited: f.edited(text)
        Accessible.name: f.placeholder
        Label {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            text: f.placeholder
            color: Theme.creamFaint
            visible: input.text === "" && input.preeditText === ""
        }
    }
}
