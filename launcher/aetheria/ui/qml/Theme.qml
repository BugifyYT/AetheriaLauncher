pragma Singleton
import QtQuick
import Aetheria.Core

// The design system. Every colour, size and duration in the interface comes from here.
QtObject {
    // Surfaces, from the back to the front.
    readonly property color window: "#1c1b1f"
    readonly property color sidebar: "#252428"
    readonly property color group: "#262529"
    readonly property color raised: "#2d2c31"      // menus and sheets
    readonly property color control: "#3a393f"
    readonly property color controlHover: "#45444b"
    readonly property color controlPress: "#323136"
    readonly property color hover: "#0dffffff"
    readonly property color selected: "#1affffff"
    readonly property color line: "#14ffffff"

    readonly property color text: "#f3f1f3"
    readonly property color textSoft: "#a9a6ad"
    readonly property color textFaint: "#8b8890"

    // One accent, the lantern light of the castle windows. It marks the next step and nothing else.
    readonly property color accent: "#f2bd62"
    readonly property color accentHover: "#f7ca7c"
    readonly property color accentPress: "#e0a94c"
    readonly property color accentInk: "#271a04"
    readonly property color danger: "#ff8272"

    readonly property string sans: "Hanken Grotesk"
    readonly property int small: 12
    readonly property int body: 13
    readonly property int large: 15
    readonly property int title: 20

    readonly property int barHeight: 52
    readonly property int sidebarWidth: 208
    readonly property int margin: 28
    readonly property int radius: 6
    readonly property int groupRadius: 10
    readonly property int controlsWidth: Shell.customChrome ? 126 : 0

    // Motion is short and lands softly. Nothing bounces, nothing moves on its own.
    readonly property bool still: Shell.reducedMotion
    readonly property int quick: still ? 0 : 120
    readonly property int base: still ? 0 : 220
    readonly property int slow: still ? 0 : 380
    readonly property var ease: [0.22, 0.8, 0.24, 1, 1, 1]
}
