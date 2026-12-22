import QtQuick
import Aetheria.Core

// The painting, seen through a camera. Pages move the camera; the clock moves the light.
Item {
    id: sky
    property real life: 1
    property real dim: 0
    // Where the camera looks (painting uv, 0..1 of the free travel) and how close it stands.
    property real panX: 0.5
    property real panY: 0.6
    property real zoom: 1
    property vector2d pointer: Qt.vector2d(0, 0)

    Behavior on panX { NumberAnimation { duration: Theme.camera; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.travel } }
    Behavior on panY { NumberAnimation { duration: Theme.camera; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.travel } }
    Behavior on zoom { NumberAnimation { duration: Theme.still ? 0 : 2600; easing.type: Easing.InOutCubic } }
    Behavior on dim { NumberAnimation { duration: Theme.slow } }
    Behavior on life { NumberAnimation { duration: Theme.still ? 0 : 900; easing.type: Easing.OutCubic } }

    // --- light ---
    readonly property string mood: Prefs.skyMode
    readonly property real hour: Shell.hour
    function bump(h, a, b) { // 1 between a and b, one hour of dusk either side
        return Math.max(0, Math.min(1, Math.min(h - a + 0.5, b - h + 0.5)))
    }
    property real night: mood === "clock" ? Math.max(bump(hour, 21, 30), bump(hour, -9, 5)) : mood === "night" ? 1 : 0
    property real dawn: mood === "clock" ? bump(hour, 5, 9) : mood === "dawn" ? 1 : 0
    property real day: mood === "clock" ? bump(hour, 9, 17) : mood === "day" ? 1 : 0
    Behavior on night { NumberAnimation { duration: Theme.still ? 0 : 1600; easing.type: Easing.InOutSine } }
    Behavior on dawn { NumberAnimation { duration: Theme.still ? 0 : 1600; easing.type: Easing.InOutSine } }
    Behavior on day { NumberAnimation { duration: Theme.still ? 0 : 1600; easing.type: Easing.InOutSine } }

    // Ambient motion runs at 30 Hz and stops whenever nobody is looking.
    property real time: 40
    Timer {
        interval: 33; repeat: true
        running: Shell.ambient && !Theme.still
        onTriggered: sky.time += 0.033
    }

    Image { id: artTex; source: "../assets/realm.jpg"; visible: false; smooth: true; mipmap: true }
    Image { id: mapTex; source: "../assets/scene-map.png"; visible: false; smooth: true }
    Image { id: airTex; source: "../assets/scene-air.png"; visible: false; smooth: true }
    Image { id: gradeTex; source: "../assets/grades.png"; visible: false; smooth: true }

    ShaderEffect {
        anchors.fill: parent
        blending: false
        property var art: artTex
        property var sceneMap: mapTex
        property var airMap: airTex
        property var grades: gradeTex
        property real time: sky.time
        property real life: sky.life
        property real night: sky.night
        property real dawn: sky.dawn
        property real day: sky.day
        property real dim: sky.dim
        property real aspect: width / Math.max(1, height)
        readonly property real artAspect: 1817 / 866
        // Cover the window, then leave a little slack for parallax.
        readonly property real fit: (aspect > artAspect ? 1 : aspect / artAspect) / (1.03 * sky.zoom)
        readonly property real fitV: (aspect > artAspect ? artAspect / aspect : 1) / (1.03 * sky.zoom)
        property vector2d span: Qt.vector2d(fit, fitV)
        property vector2d origin: Qt.vector2d(0.008 + (0.984 - fit) * sky.panX, 0.008 + (0.984 - fitV) * sky.panY)
        property vector2d pointer: sky.pointer
        fragmentShader: "../shaders/sky.frag.qsb"
    }
}
