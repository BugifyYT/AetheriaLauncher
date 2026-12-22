import QtQuick
import Aetheria.Core

// The launcher's own strip: where you are, who you are, and the app itself.
// Anything about the *launcher* (as opposed to the modpack) lives up here, in blue.
Item {
    id: bar
    property string page: "home"
    property bool overPanel: page !== "home"
    signal navigate(string page)
    signal accountPressed()
    signal launcherPressed()
    property alias accountAnchor: account
    property alias launcherAnchor: capsule
    height: Theme.barHeight

    readonly property var pages: [
        { key: "home", text: qsTr("Home") },
        { key: "modpack", text: qsTr("Modpack") },
        { key: "settings", text: qsTr("Settings") }
    ]

    // Empty bar space drags the window. C++ asks us which parts are not empty.
    function isBusy(px, py) {
        for (const it of [nav, right]) {
            const p = it.mapFromItem(bar, px, py)
            if (p.x >= -4 && p.y >= 0 && p.x <= it.width + 4 && p.y <= it.height) return true
        }
        return false
    }

    function isMaximize(px, py) {
        if (!Shell.customChrome) return false
        const p = controls.mapFromItem(bar, px, py)
        return p.x >= 46 && p.x < 92 && p.y >= 0 && p.y < bar.height
    }

    Mark { x: 26; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20 }

    Row {
        id: nav
        x: Theme.margin + 12
        height: parent.height
        spacing: 28
        Repeater {
            id: tabs
            model: bar.pages
            Tap {
                id: tab
                required property var modelData
                required property int index
                readonly property bool here: bar.page === modelData.key
                label: modelData.text
                Accessible.role: Accessible.PageTab
                focusInset: 8
                width: t.implicitWidth; height: nav.height
                onClicked: bar.navigate(modelData.key)
                Label {
                    id: t
                    anchors.verticalCenter: parent.verticalCenter
                    text: tab.modelData.text
                    strong: true
                    opacity: tab.here ? 1 : tab.hovered ? 0.9 : 0.62
                    Behavior on opacity { NumberAnimation { duration: Theme.quick } }
                }
            }
        }
    }
    Star { // travels between destinations, turning as it goes
        id: star
        readonly property Item target: { for (let i = 0; i < tabs.count; ++i) if (bar.pages[i].key === bar.page) return tabs.itemAt(i); return null }
        width: 9; height: 9
        y: parent.height / 2 + 12
        x: nav.x + (target ? target.x + target.width / 2 : 0) - 4.5
        Behavior on x {
            enabled: star.target !== null
            ParallelAnimation {
                SpringAnimation { spring: Theme.still ? 100 : 2.6; damping: Theme.still ? 1 : 0.30; epsilon: 0.1 }
                RotationAnimation { target: star; property: "rotation"; from: 0; to: 180; duration: Theme.slow; easing.type: Easing.OutCubic }
            }
        }
    }

    Row {
        id: right
        anchors { right: parent.right }
        height: parent.height

        Tap { // launcher updates
            id: capsule
            readonly property bool shown: ["available", "downloading", "ready", "failed"].includes(Updater.state)
            visible: opacity > 0
            opacity: shown ? 1 : 0
            height: parent.height
            width: shown ? cap.width + 22 : 0
            focusInset: 8
            label: capText.text
            Behavior on opacity { NumberAnimation { duration: Theme.base } }
            onClicked: bar.launcherPressed()
            Rectangle {
                id: cap
                anchors.verticalCenter: parent.verticalCenter
                height: 28; width: capRow.width + 24
                radius: 7
                color: capsule.hovered ? "#353e74" : Theme.roofDeep
                Behavior on color { ColorAnimation { duration: Theme.quick } }
                Rectangle {
                    visible: Updater.state === "downloading"
                    height: 2; radius: 1
                    anchors { left: parent.left; bottom: parent.bottom; leftMargin: 7; bottomMargin: 3 }
                    width: (parent.width - 14) * Updater.progress
                    color: Theme.roof
                }
                Row {
                    id: capRow
                    anchors.centerIn: parent
                    spacing: 7
                    Glyph { name: "down"; width: 13; height: 13; color: Theme.roof; anchors.verticalCenter: parent.verticalCenter }
                    Label {
                        id: capText
                        font.pixelSize: 13
                        font.features: { "tnum": 1 }
                        color: "#dfe5ff"
                        text: Updater.state === "downloading" ? qsTr("Launcher %1, %2%").arg(Updater.latest).arg(Math.floor(Updater.progress * 100))
                            : Updater.state === "ready" ? qsTr("Restart to update launcher")
                            : Updater.state === "failed" ? qsTr("Launcher update failed")
                            : qsTr("Launcher %1 available").arg(Updater.latest)
                    }
                }
            }
        }

        Tap { // who is playing
            id: account
            label: Accounts.count === 0 ? qsTr("Sign in") : Accounts.currentName
            height: parent.height
            width: who.width + 28
            focusInset: 8
            onClicked: bar.accountPressed()
            Row {
                id: who
                anchors.centerIn: parent
                spacing: 9
                Face { width: 22; height: 22; source: Accounts.currentFace; name: Accounts.currentName; visible: Accounts.count > 0; anchors.verticalCenter: parent.verticalCenter }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Accounts.count === 0 ? qsTr("Sign in") : Accounts.currentName !== "" ? Accounts.currentName : qsTr("Choose account")
                    strong: true
                    opacity: account.hovered ? 1 : 0.86
                    width: Math.min(implicitWidth, 160)
                }
                Glyph { name: "chevron"; width: 12; height: 12; opacity: 0.6; anchors.verticalCenter: parent.verticalCenter; visible: Accounts.count > 0 }
            }
        }

        Row { // window controls
            id: controls
            visible: Shell.customChrome
            height: parent.height
            Repeater {
                model: ["min", Shell.maximized ? "restore" : "max", "close"]
                Item {
                    id: wb
                    required property string modelData
                    required property int index
                    readonly property bool hot: wbHover.hovered || (index === 1 && Shell.maximizeHovered)
                    width: 46; height: bar.height
                    Rectangle {
                        anchors.fill: parent
                        color: wb.index === 2 ? "#d8432f" : Theme.cream
                        opacity: wb.hot ? (wb.index === 2 ? 1 : 0.12) : 0
                        Behavior on opacity { NumberAnimation { duration: wb.hot ? 60 : 180 } }
                    }
                    Glyph { anchors.centerIn: parent; name: wb.modelData; width: 14; height: 14; weight: 1.2 }
                    HoverHandler { id: wbHover }
                    TapHandler { onTapped: wb.index === 0 ? Shell.minimize() : wb.index === 1 ? Shell.toggleMaximize() : Shell.close() }
                    Accessible.role: Accessible.Button
                    Accessible.name: [qsTr("Minimize"), qsTr("Maximize"), qsTr("Close")][index]
                }
            }
        }
    }
}
