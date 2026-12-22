import QtQuick
import Aetheria.Core

// One reusable sheet for problems and for the rare question.
Sheet {
    id: sheet
    property var ask: ({})
    sheetWidth: 480
    sheetHeight: col.height + 60
    function show(what) { ask = what; open = true }
    onDismissed: { open = false }
    Column {
        id: col
        x: 32; y: 30; width: parent.width - 64
        Label { width: parent.width; text: sheet.ask.title ?? ""; font.pixelSize: 20; strong: true; font.letterSpacing: -0.2; wrapMode: Text.WordWrap }
        Item { width: 1; height: 12 }
        Flickable {
            width: parent.width; height: Math.min(230, bodyText.implicitHeight); contentHeight: bodyText.implicitHeight
            clip: true; boundsBehavior: Flickable.StopAtBounds
            TextEdit {
                id: bodyText
                width: parent.width; readOnly: true; selectByMouse: true
                wrapMode: TextEdit.Wrap
                text: sheet.ask.body ?? ""
                color: Theme.creamSoft; selectionColor: Theme.lamp; selectedTextColor: Theme.lampInk
                font { family: Theme.sans; pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
            }
        }
        Item { width: 1; height: 26 }
        Item {
            width: parent.width; height: 38
            TextAction { visible: sheet.ask.copyable === true; size: 13; height: 38; icon: "copy"; text: qsTr("Copy details"); color: Theme.creamSoft; onClicked: Shell.copy(sheet.ask.title + "\n\n" + sheet.ask.body) }
            Row {
                anchors.right: parent.right; spacing: 10
                Button { visible: (sheet.ask.cancel ?? "") !== ""; text: sheet.ask.cancel ?? ""; onClicked: sheet.dismissed() }
                Button { tone: "lamp"; text: sheet.ask.accept ?? qsTr("Close"); onClicked: { sheet.open = false; if (sheet.ask.action) sheet.ask.action() } }
            }
        }
    }
}
