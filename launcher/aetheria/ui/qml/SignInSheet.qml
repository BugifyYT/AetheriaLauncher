import QtQuick
import Aetheria.Core

Sheet {
    id: sheet
    sheetWidth: 560
    sheetHeight: 356
    open: Accounts.signingIn
    onDismissed: Accounts.cancelMicrosoft()
    readonly property bool ready: Accounts.signInCode !== ""

    Column {
        x: 36; y: 34; width: 252
        Label { text: qsTr("Sign in with Microsoft"); font.pixelSize: 22; strong: true; font.letterSpacing: -0.2 }
        Item { width: 1; height: 12 }
        Label {
            width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.4; color: Theme.creamSoft
            text: qsTr("Use the account that owns Minecraft. This window closes by itself once you are in.")
        }
        Item { width: 1; height: 22 }
        Button {
            tone: "lamp"; icon: "out"; size: 15; height: 44
            text: qsTr("Continue in browser")
            enabled: Accounts.browserReady
            onClicked: Accounts.openSignInPage()
        }
        Item { width: 1; height: 18 }
        Label {
            width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.35; font.pixelSize: 13; maximumLineCount: 5
            color: Accounts.signInError !== "" ? Theme.ember : Theme.creamSoft
            text: Accounts.signInError !== "" ? Accounts.signInError : Accounts.signInStatus
        }
    }
    TextAction { x: 36; y: sheet.sheetHeight - 58; size: 13; color: Theme.creamSoft; text: qsTr("Cancel"); onClicked: Accounts.cancelMicrosoft() }

    Item { // the phone route
        x: 336; y: 36; width: 188
        Rectangle {
            id: plate
            width: 188; height: 188; color: Theme.cream
            Image {
                anchors { fill: parent; margins: 14 }
                source: sheet.ready ? Accounts.signInQr : ""
                smooth: false; cache: false
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.base } }
            }
            Star { anchors.centerIn: parent; width: 26; height: 26; color: "#c9bfb6"; visible: !sheet.ready
                RotationAnimation on rotation { running: sheet.open && !sheet.ready && !Theme.still; loops: Animation.Infinite; from: 0; to: 360; duration: 2600 } }
        }
        Label { y: 204; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 13; color: Theme.creamSoft; text: qsTr("Or scan with your phone") }
        Tap {
            y: 228; width: parent.width; height: 44; visible: sheet.ready
            label: qsTr("Copy code %1").arg(Accounts.signInCode)
            onClicked: { Shell.copy(Accounts.signInCode); copied.restart() }
            Label {
                anchors.centerIn: parent
                text: copied.running ? qsTr("Copied") : Accounts.signInCode
                font.pixelSize: 24; strong: true; font.letterSpacing: copied.running ? 0 : 2; font.features: { "tnum": 1 }
                color: parent.hovered ? Theme.lampHot : Theme.lamp
            }
            Timer { id: copied; interval: 1200 }
        }
    }
}
