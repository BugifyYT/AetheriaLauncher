import QtQuick
import Aetheria.Core

// Where you can go, what the launcher itself needs, and who is playing.
Rectangle {
    id: bar
    property string page: "play"
    readonly property real launcherTop: foot.y + update.y
    signal navigate(string page)
    signal accountPressed()
    signal launcherPressed()
    color: Theme.sidebar

    component Entry: Tap {
        id: e
        property string icon: ""
        property bool here: false
        default property alias trailing: extra.data
        x: 10; width: bar.width - 20; height: 32
        Accessible.role: Accessible.PageTab
        Accessible.selected: here
        Rectangle {
            anchors.fill: parent; radius: Theme.radius
            color: e.here ? Theme.selected : Theme.hover
            opacity: e.here || e.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.quick } }
        }
        Symbol { x: 10; anchors.verticalCenter: parent.verticalCenter; name: e.icon; color: e.here ? Theme.accent : Theme.textSoft; Behavior on color { ColorAnimation { duration: Theme.quick } } }
        Label { x: 36; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter; text: e.label; font.weight: e.here ? Font.Medium : Font.Normal }
        Item { id: extra; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: 14; height: 14 }
    }

    Row {
        x: 20; height: Theme.barHeight; spacing: 10
        Mark { anchors.verticalCenter: parent.verticalCenter }
        Label { anchors.verticalCenter: parent.verticalCenter; text: "Aetheria"; strong: true }
    }

    Column {
        y: Theme.barHeight + 4
        spacing: 2
        Entry { label: qsTr("Play"); icon: "play"; here: bar.page === "play"; onClicked: bar.navigate("play") }
        Entry { label: qsTr("Worlds"); icon: "worlds"; here: bar.page === "worlds"; onClicked: bar.navigate("worlds") }
        Entry { label: qsTr("Screenshots"); icon: "screenshots"; here: bar.page === "screenshots"; onClicked: bar.navigate("screenshots") }
        Entry {
            label: qsTr("Modpack"); icon: "modpack"; here: bar.page === "modpack"; onClicked: bar.navigate("modpack")
            Ring { visible: Modpack.phase === "working"; progress: Modpack.progress }
            Rectangle { visible: Modpack.phase === "ready" && Modpack.updateAvailable; anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: Theme.accent }
        }
    }

    Column {
        id: foot
        anchors { bottom: parent.bottom; bottomMargin: 10 }
        spacing: 2
        Entry {
            id: update
            visible: ["available", "downloading", "ready", "failed"].includes(Updater.state)
            icon: "download"
            label: Updater.state === "downloading" ? qsTr("Downloading %1").arg(Updater.latest) : Updater.state === "ready" ? qsTr("Restart to Update")
                 : Updater.state === "failed" ? qsTr("Update Failed") : qsTr("Launcher %1").arg(Updater.latest)
            Accessible.role: Accessible.Button
            onClicked: bar.launcherPressed()
            Ring { visible: Updater.state === "downloading"; progress: Updater.progress }
            Rectangle { visible: Updater.state === "available" || Updater.state === "ready"; anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: Theme.accent }
        }
        Entry { label: qsTr("Settings"); icon: "settings"; here: bar.page === "settings"; onClicked: bar.navigate("settings") }
        Item { width: 1; height: 8 }
        Rectangle { x: 20; width: bar.width - 40; height: 1; color: Theme.line }
        Item { width: 1; height: 6 }
        Tap {
            id: who
            x: 10; width: bar.width - 20; height: 44
            label: Accounts.count === 0 ? qsTr("Sign In") : qsTr("Account: %1").arg(Accounts.currentName)
            onClicked: bar.accountPressed()
            Rectangle { anchors.fill: parent; radius: Theme.radius; color: Theme.hover; opacity: who.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.quick } } }
            Face { x: 8; width: 26; height: 26; anchors.verticalCenter: parent.verticalCenter; source: Accounts.currentFace; name: Accounts.currentName !== "" ? Accounts.currentName : "?" }
            Column {
                x: 44; width: parent.width - 70; anchors.verticalCenter: parent.verticalCenter; spacing: 1
                Label { width: parent.width; font.weight: Font.Medium; text: Accounts.count === 0 ? qsTr("Sign In") : Accounts.currentName !== "" ? Accounts.currentName : qsTr("Choose Account") }
                Label { width: parent.width; font.pixelSize: Theme.small; color: Theme.textSoft; text: Accounts.count === 0 ? qsTr("To start playing") : Accounts.currentIsMicrosoft ? qsTr("Microsoft") : qsTr("Offline") }
            }
            Symbol { name: "updown"; width: 14; height: 14; color: Theme.textFaint; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } }
        }
    }
}
