import QtQuick
import Aetheria.Core

Sheet {
    id: sheet
    sheetWidth: 540
    sheetHeight: 288
    open: Accounts.signingIn
    onDismissed: Accounts.cancelMicrosoft()
    readonly property bool coded: Accounts.signInCode !== ""
    readonly property bool failed: Accounts.signInError !== ""

    Column {
        x: 28; y: 26; width: 260
        Label { text: qsTr("Sign in with Microsoft"); font.pixelSize: Theme.title; strong: true }
        Item { width: 1; height: 8 }
        Label { width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.35; color: Theme.textSoft; text: qsTr("Use the account that owns Minecraft. This closes by itself once you are signed in.") }
        Item { width: 1; height: 18 }
        Button { prominent: true; big: true; text: qsTr("Continue in Browser"); enabled: Accounts.browserReady; onClicked: Accounts.openSignInPage() }
        Item { width: 1; height: 12 }
        Label { width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.25; font.pixelSize: Theme.small; maximumLineCount: 4; color: sheet.failed ? Theme.danger : Theme.textSoft; text: sheet.failed ? Accounts.signInError : Accounts.signInStatus }
    }
    Button { x: 28; y: sheet.sheetHeight - 50; text: qsTr("Cancel"); onClicked: Accounts.cancelMicrosoft() }

    Item { // or on a phone
        x: 340; y: 28; width: 172
        Rectangle {
            width: 172; height: 172; radius: 8; color: "#f3f1f3"
            Image { anchors { fill: parent; margins: 13 } source: sheet.coded ? Accounts.signInQr : ""; smooth: false; cache: false; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.base } } }
            Label { anchors.centerIn: parent; visible: !sheet.coded; text: qsTr("Getting a code"); font.pixelSize: Theme.small; color: "#77747b" }
        }
        Label { y: 182; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: Theme.small; color: Theme.textSoft; text: qsTr("Or scan with your phone") }
        Tap {
            id: code
            y: 202; width: parent.width; height: 32; visible: sheet.coded
            label: qsTr("Copy code %1").arg(Accounts.signInCode)
            onClicked: { Shell.copy(Accounts.signInCode); copied.restart() }
            Row {
                anchors.centerIn: parent; spacing: 7
                Label { text: copied.running ? qsTr("Copied") : Accounts.signInCode; font.pixelSize: 17; strong: true; font.letterSpacing: copied.running ? 0 : 1.2; font.features: { "tnum": 1 } }
                Symbol { name: copied.running ? "check" : "copy"; width: 14; height: 14; color: code.hovered ? Theme.text : Theme.textSoft; anchors.verticalCenter: parent.verticalCenter }
            }
            Timer { id: copied; interval: 1200 }
        }
    }
}
