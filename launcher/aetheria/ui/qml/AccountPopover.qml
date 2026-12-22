import QtQuick
import Aetheria.Core

Popover {
    id: pop
    signal signIn()
    property bool naming: false
    panelWidth: 324
    panelHeight: col.height + 16
    onOpenChanged: { naming = false; nameField.text = "" }
    readonly property bool nameOk: /^[A-Za-z0-9_]{3,16}$/.test(nameField.text)
    function commit() { if (nameOk) { Accounts.addOffline(nameField.text); dismissed() } }

    Column {
        id: col
        x: 8; y: 8; width: parent.width - 16

        Repeater {
            model: Accounts.list
            Tap {
                id: row
                required property var modelData
                required property int index
                width: col.width; height: 54
                focusInset: 0
                label: modelData.name
                onClicked: { Accounts.setCurrent(index); pop.dismissed() }
                Rectangle { anchors.fill: parent; radius: 8; color: Theme.inkHover; opacity: row.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.quick } } }
                Face { id: f; x: 10; width: 32; height: 32; anchors.verticalCenter: parent.verticalCenter; source: row.modelData.face; name: row.modelData.name }
                Column {
                    anchors { left: f.right; leftMargin: 12; right: tools.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    Label { width: parent.width; text: row.modelData.name; strong: true }
                    Label { width: parent.width; text: row.modelData.detail; font.pixelSize: 12; color: row.modelData.trouble ? Theme.ember : Theme.creamSoft }
                }
                Row {
                    id: tools
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    Tap {
                        width: 28; height: 32; label: qsTr("Remove %1").arg(row.modelData.name)
                        visible: row.hovered || activeFocus; focusInset: 0
                        onClicked: Accounts.remove(row.index)
                        Glyph { anchors.centerIn: parent; name: "close"; width: 13; height: 13; color: parent.hovered ? Theme.ember : Theme.creamSoft }
                    }
                    Item {
                        width: 26; height: 32; visible: row.modelData.current
                        Star { anchors.centerIn: parent; width: 11; height: 11 }
                    }
                }
            }
        }
        Rectangle { visible: Accounts.count > 0; x: 10; width: parent.width - 20; height: 1; color: Theme.line }
        Item { width: 1; height: 6; visible: Accounts.count > 0 }

        component Entry: Tap {
            id: e
            property string text: ""
            property string note: ""
            label: text
            width: col.width; height: note !== "" ? 52 : 40
            focusInset: 0
            Rectangle { anchors.fill: parent; radius: 8; color: Theme.inkHover; opacity: e.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.quick } } }
            Column {
                x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 4; width: parent.width - 24
                Label { text: e.text; strong: true; width: parent.width }
                Label { visible: e.note !== ""; text: e.note; font.pixelSize: 12; color: Theme.creamSoft; width: parent.width }
            }
        }
        Entry { visible: Accounts.microsoftAvailable; text: qsTr("Add Microsoft account"); note: Accounts.count === 0 ? qsTr("For online play with your own skin") : ""; onClicked: { pop.dismissed(); pop.signIn() } }
        Entry { visible: !pop.naming; text: qsTr("Add offline account"); note: Accounts.count === 0 ? qsTr("Just a name, for single player and LAN") : ""; onClicked: { pop.naming = true; nameField.input.forceActiveFocus() } }
        Column {
            visible: pop.naming
            width: parent.width; topPadding: 8; bottomPadding: 6; spacing: 8
            Row {
                x: 8; spacing: 8
                Field { id: nameField; width: col.width - 16 - 8 - addBtn.width; placeholder: qsTr("Player name"); input.maximumLength: 16; onAccepted: pop.commit() }
                Button { id: addBtn; tone: "lamp"; text: qsTr("Add"); enabled: pop.nameOk; onClicked: pop.commit() }
            }
            Label { x: 12; text: qsTr("3 to 16 letters, numbers or underscores"); font.pixelSize: 12; color: Theme.creamSoft }
        }
        Entry { visible: Accounts.currentIsMicrosoft; text: qsTr("Change skin"); onClicked: { pop.dismissed(); Accounts.manageSkin() } }
    }
}
