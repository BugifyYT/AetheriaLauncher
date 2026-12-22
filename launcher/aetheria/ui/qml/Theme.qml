pragma Singleton
import QtQuick
import Aetheria.Core

// One place for colour, type and motion. The palette is sampled from the
// painting: ink from the hillside, cream from the snow, lamp from the windows.
QtObject {
    readonly property color ink: "#110e19"
    readonly property color inkRaised: "#1b1726"
    readonly property color inkHover: "#262133"
    readonly property color line: "#2b2638"

    readonly property color cream: "#f7efe4"
    readonly property color creamSoft: "#b9b0b3"
    readonly property color creamFaint: "#877f8a"

    // The realm (the modpack) speaks in lamplight.
    readonly property color lamp: "#ffd98c"
    readonly property color lampHot: "#ffe6b3"
    readonly property color lampInk: "#2a1732"
    // The launcher itself speaks in the blue of the castle roofs.
    readonly property color roof: "#a9bbff"
    readonly property color roofDeep: "#2a315c"
    readonly property color ember: "#ff9d7e"

    readonly property string sans: "Hanken Grotesk"
    readonly property string display: "Jacquard 24"

    readonly property bool still: Shell.reducedMotion
    readonly property int quick: still ? 0 : 130
    readonly property int base: still ? 0 : 260
    readonly property int slow: still ? 0 : 620
    readonly property int camera: still ? 0 : 1100
    readonly property var glide: [0.22, 1, 0.36, 1, 1, 1]
    readonly property var travel: [0.65, 0, 0.12, 1, 1, 1]

    readonly property int barHeight: 50
    readonly property int margin: 56
}
