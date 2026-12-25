import QtQuick
import Aetheria.Core

Sheet {
    id: sheet
    property var ask: ({})
    sheetHeight: col.height + 40
    function show(what) { ask = what; open = true }
    function agree() { open = false; if (ask.action) ask.action() }
    onDismissed: open = false
    Keys.onReturnPressed: agree()
    Column {
        id: col
        x: 22; y: 20; width: parent.width - 44
        Label { width: parent.width; text: sheet.ask.title ?? ""; font.pixelSize: Theme.large; strong: true; wrapMode: Text.WordWrap }
        Item { width: 1; height: 8 }
        Flickable {
            id: body
            width: parent.width; height: Math.min(230, words.implicitHeight); contentHeight: words.implicitHeight
            clip: true; boundsBehavior: Flickable.StopAtBounds
            TextEdit {
                id: words
                width: parent.width; readOnly: true; selectByMouse: true; activeFocusOnPress: false
                wrapMode: TextEdit.Wrap
                text: sheet.ask.body ?? ""
                color: Theme.textSoft; selectionColor: Theme.accent; selectedTextColor: Theme.accentInk
                font { family: Theme.sans; pixelSize: Theme.body; hintingPreference: Font.PreferNoHinting }
            }
            Glide { view: body }
        }
        Item { width: 1; height: 20 }
        Item {
            width: parent.width; height: 28
            Link { visible: sheet.ask.copyable === true; text: qsTr("Copy Details"); onClicked: Shell.copy(sheet.ask.title + "\n\n" + sheet.ask.body) }
            Row {
                anchors.right: parent.right; spacing: 8
                Button { visible: (sheet.ask.cancel ?? "") !== ""; text: sheet.ask.cancel ?? ""; onClicked: sheet.dismissed() }
                Button { prominent: true; text: sheet.ask.accept ?? qsTr("Close"); onClicked: sheet.agree() }
            }
        }
    }
}
