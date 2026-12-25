import QtQuick
import Aetheria.Core

// The painting, lit by the hour. Water and mist move; nothing else does.
Item {
    id: sky
    property real life: 1
    property real dim: 0
    property bool live: true
    Behavior on dim { NumberAnimation { duration: Theme.slow } }
    Behavior on life { NumberAnimation { duration: Theme.still ? 0 : 900; easing.type: Easing.OutCubic } }

    readonly property string mood: Prefs.skyMode
    readonly property real hour: Shell.hour
    function between(h, a, b) { return Math.max(0, Math.min(1, Math.min(h - a + 0.5, b - h + 0.5))) } // with an hour of change on either side
    property real night: mood === "clock" ? Math.max(between(hour, 21, 30), between(hour, -9, 5)) : mood === "night" ? 1 : 0
    property real dawn: mood === "clock" ? between(hour, 5, 9) : mood === "dawn" ? 1 : 0
    property real day: mood === "clock" ? between(hour, 9, 17) : mood === "day" ? 1 : 0
    Behavior on night { NumberAnimation { duration: Theme.still ? 0 : 1200; easing.type: Easing.InOutSine } }
    Behavior on dawn { NumberAnimation { duration: Theme.still ? 0 : 1200; easing.type: Easing.InOutSine } }
    Behavior on day { NumberAnimation { duration: Theme.still ? 0 : 1200; easing.type: Easing.InOutSine } }

    property real time: 40
    Timer { // thirty frames a second is plenty for water, and none at all when nobody is looking
        interval: 33; repeat: true
        running: sky.live && Shell.ambient && !Theme.still
        onTriggered: sky.time += 0.033
    }

    Image { id: artTex; source: "../assets/realm.jpg"; visible: false; mipmap: true }
    Image { id: mapTex; source: "../assets/scene-map.png"; visible: false }
    Image { id: airTex; source: "../assets/scene-air.png"; visible: false }
    Image { id: gradeTex; source: "../assets/grades.png"; visible: false }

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
        // Fill the frame, and keep the castle in it when there is less room.
        readonly property real aspect: width / Math.max(1, height)
        readonly property real artAspect: 1817 / 866
        property vector2d span: Qt.vector2d(aspect > artAspect ? 1 : aspect / artAspect, aspect > artAspect ? artAspect / aspect : 1)
        property vector2d origin: Qt.vector2d((1 - span.x) * 0.86, (1 - span.y) * 0.3)
        fragmentShader: "../shaders/sky.frag.qsb"
    }
}
