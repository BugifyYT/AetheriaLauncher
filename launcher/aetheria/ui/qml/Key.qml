import QtQuick

// The one big control. It is a button until there is work to do, then the same
// piece of lamplight becomes the meter for that work.
Tap {
    id: k
    property string text: "Play"
    property bool meter: false
    property real progress: 0
    property bool busy: false       // working, but no measurable progress
    property bool lit: true         // false: resting state (game is running)
    enabled: !meter && !busy && lit
    label: text
    focusRadius: 17
    implicitHeight: 58
    implicitWidth: meter ? 336 : Math.max(164, words.implicitWidth + 76)
    Behavior on implicitWidth { SpringAnimation { spring: Theme.still ? 100 : 3.2; damping: Theme.still ? 1 : 0.34; epsilon: 0.2 } }

    Item {
        id: body
        anchors.fill: parent
        scale: k.pressed ? 0.965 : 1
        transformOrigin: Item.Center
        Behavior on scale { NumberAnimation { duration: k.pressed ? 80 : 320; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }

        Rectangle { // slot
            anchors.fill: parent
            radius: 12
            color: k.lit ? Theme.ink : Theme.inkRaised
            opacity: k.meter || k.busy || !k.lit ? 0.92 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.base } }
        }
        Label {
            id: words
            anchors.centerIn: parent
            text: k.text
            strong: true
            font.pixelSize: 19
            font.features: { "tnum": 1 }
            color: Theme.cream
            visible: k.meter || k.busy || !k.lit
        }
        Item { // lamplight
            id: clip
            clip: true
            height: parent.height
            width: k.meter ? Math.round(parent.width * Math.max(0, Math.min(1, k.progress))) : (k.busy || !k.lit) ? 0 : parent.width
            Behavior on width { enabled: k.meter; NumberAnimation { duration: Theme.still ? 0 : 420; easing.type: Easing.OutCubic } }
            Rectangle {
                width: body.width; height: body.height
                radius: 12
                color: k.hovered ? Theme.lampHot : Theme.lamp
                Behavior on color { ColorAnimation { duration: Theme.quick } }
            }
            Label { // dark copy of the caption, revealed by the light
                x: words.x; y: words.y; width: words.width; height: words.height
                font: words.font; text: words.text; color: Theme.lampInk
            }
        }
        Label {
            anchors.centerIn: parent
            text: k.text; font: words.font; color: Theme.lampInk
            visible: !words.visible
        }
        Row { // three blocks, for work without a number
            visible: k.busy && !k.meter
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 }
            spacing: 4
            Repeater {
                model: 3
                Rectangle {
                    id: dot
                    required property int index
                    width: 4; height: 4; color: Theme.lamp; opacity: 0.25
                    SequentialAnimation on opacity {
                        running: k.busy && !Theme.still; loops: Animation.Infinite
                        PauseAnimation { duration: dot.index * 160 }
                        NumberAnimation { to: 1; duration: 220 }
                        NumberAnimation { to: 0.25; duration: 420 }
                        PauseAnimation { duration: (2 - dot.index) * 160 + 160 }
                    }
                }
            }
        }
    }
}
