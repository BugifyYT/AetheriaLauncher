import QtQuick
import Aetheria.Core

Menu {
    id: menu
    signal signIn()
    property bool naming: false
    panelHeight: col.height + 12
    onOpenChanged: { naming = false; nameField.text = "" }
    readonly property bool nameOk: /^[A-Za-z0-9_]{3,16}$/.test(nameField.text)
    function commit() { if (nameOk) { Accounts.addOffline(nameField.text); dismissed() } }

    component Lit: Rectangle { property bool on: false; anchors.fill: parent; radius: Theme.radius; color: Theme.selected; opacity: on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 80 } } }
    component Entry: Tap {
        id: e
        property string note: ""
        width: col.width; height: note !== "" ? 46 : 32
        ringInside: true
        Lit { on: e.hovered }
        Column {
            x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 2; width: parent.width - 20
            Label { text: e.label; width: parent.width }
            Label { visible: e.note !== ""; text: e.note; font.pixelSize: Theme.small; color: Theme.textSoft; width: parent.width }
        }
    }

    Column {
        id: col
        x: 6; y: 6; width: parent.width - 12
        Repeater {
            model: Accounts.list
            Tap {
                id: row
                required property var modelData
                required property int index
                width: col.width; height: 46
                ringInside: true
                label: modelData.name
                Accessible.role: Accessible.RadioButton
                Accessible.checked: modelData.current
                onClicked: { Accounts.setCurrent(index); menu.dismissed() }
                Lit { on: row.hovered }
                Face { id: face; x: 10; width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter; source: row.modelData.face; name: row.modelData.name }
                Column {
                    anchors { left: face.right; leftMargin: 11; right: tools.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Label { width: parent.width; text: row.modelData.name; font.weight: Font.Medium }
                    Label { width: parent.width; text: row.modelData.detail; font.pixelSize: Theme.small; color: row.modelData.trouble ? Theme.danger : Theme.textSoft }
                }
                Row {
                    id: tools
                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    IconButton { width: 26; height: 26; icon: "close"; label: qsTr("Remove %1").arg(row.modelData.name); opacity: row.hovered || activeFocus ? 1 : 0; onClicked: Accounts.remove(row.index) }
                    Item { width: 24; height: 26; visible: row.modelData.current; Symbol { anchors.centerIn: parent; name: "check"; color: Theme.accent; weight: 1.6 } }
                }
            }
        }
        Item { visible: Accounts.count > 0; width: parent.width; height: 13; Rectangle { x: 10; y: 6; width: parent.width - 20; height: 1; color: Theme.line } }
        Entry { visible: Accounts.microsoftAvailable; label: Accounts.count === 0 ? qsTr("Sign In with Microsoft") : qsTr("Add Microsoft Account"); note: Accounts.count === 0 ? qsTr("Play online with your own skin") : ""; onClicked: { menu.dismissed(); menu.signIn() } }
        Entry { visible: !menu.naming; label: qsTr("Add Offline Account"); note: Accounts.count === 0 ? qsTr("Just a name, for single player and LAN") : ""; onClicked: { menu.naming = true; nameField.input.forceActiveFocus() } }
        Column {
            visible: menu.naming
            width: parent.width; topPadding: 8; bottomPadding: 8; spacing: 7
            Row {
                x: 10; spacing: 8
                Field { id: nameField; width: col.width - 28 - addName.width; placeholder: qsTr("Player Name"); input.maximumLength: 16; onAccepted: menu.commit() }
                Button { id: addName; prominent: true; text: qsTr("Add"); enabled: menu.nameOk; onClicked: menu.commit() }
            }
            Label { x: 10; width: parent.width - 20; text: qsTr("3 to 16 letters, numbers or underscores"); font.pixelSize: Theme.small; color: Theme.textSoft }
        }
        Entry { visible: Accounts.currentIsMicrosoft; label: qsTr("Change Skin"); onClicked: { menu.dismissed(); Accounts.manageSkin() } }
    }
}
