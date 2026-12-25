import QtQuick
import Aetheria.Core

// One screenshot, large. It grows out of its thumbnail and goes back into it.
FocusScope {
    id: v
    property bool open: false
    property int index: 0
    property rect from: Qt.rect(0, 0, 0, 0)
    property real grown: open ? 1 : 0
    readonly property var shot: Library.screenshots[index] ?? null
    function show(i, rect) { from = rect; index = i; open = true; forceActiveFocus() }
    function turn(by) { const n = index + by; if (n >= 0 && n < Library.screenshots.length) index = n }
    anchors.fill: parent
    visible: grown > 0.001
    enabled: open
    Behavior on grown { NumberAnimation { duration: v.open ? Theme.slow : Theme.base; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.ease } }
    Keys.onEscapePressed: open = false
    Keys.onSpacePressed: open = false
    Keys.onLeftPressed: turn(-1)
    Keys.onRightPressed: turn(1)

    Rectangle { anchors.fill: parent; color: "#131215"; opacity: v.grown }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onClicked: v.open = false; onWheel: (w) => w.accepted = true }

    readonly property real ratio: big.implicitWidth > 0 ? big.implicitWidth / big.implicitHeight : 16 / 9
    readonly property real fullW: Math.min(width - 160, (height - 124) * ratio)
    readonly property real fullH: fullW / ratio
    function mix(a, b) { return a + (b - a) * grown }
    Image {
        id: big
        x: v.mix(v.from.x, (v.width - v.fullW) / 2)
        y: v.mix(v.from.y, 56 + (v.height - 124 - v.fullH) / 2)
        width: v.mix(v.from.width, v.fullW)
        height: v.mix(v.from.height, v.fullH)
        source: v.shot ? v.shot.url : ""
        sourceSize.width: 1920
        asynchronous: true
        retainWhileLoading: true
        mipmap: true
        fillMode: Image.PreserveAspectCrop
        opacity: Math.min(1, v.grown * 4)
        MouseArea { anchors.fill: parent }
    }
    Item {
        anchors.fill: parent
        opacity: v.grown
        Label { anchors { horizontalCenter: parent.horizontalCenter } height: 52; verticalAlignment: Text.AlignVCenter; text: v.shot ? v.shot.name.charAt(0).toUpperCase() + v.shot.name.slice(1) : ""; font.weight: Font.Medium }
        IconButton { x: 24; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; icon: "left"; label: qsTr("Previous"); enabled: v.index > 0; onClicked: v.turn(-1) }
        IconButton { anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } width: 40; height: 40; icon: "right"; label: qsTr("Next"); enabled: v.index < Library.screenshots.length - 1; onClicked: v.turn(1) }
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 }
            spacing: 8
            Button { text: qsTr("Open Original"); icon: "out"; onClicked: if (v.shot) Library.openFile(v.shot.path) }
            Button { text: qsTr("Done"); onClicked: v.open = false }
        }
    }
}
