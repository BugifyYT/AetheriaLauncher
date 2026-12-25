import QtQuick
import Aetheria.Core

// The realm. Either the painting that ships with the launcher, or a scene made in Blender (docs/SCENES.md).
// Everything around it only knows `life` and `live`, so a new kind of scene is one new file and one new case here.
Item {
    id: stage
    property real life: 1      // 0 asleep, 1 awake
    property real dim: 0
    property bool live: true   // is anyone looking?
    readonly property bool modelled: model.status === Loader.Ready && model.item.ready

    Rectangle { anchors.fill: parent; color: "#151418" }
    PaintedScene {
        anchors.fill: parent
        life: stage.life; dim: stage.dim
        live: stage.live && !stage.modelled
        visible: !stage.modelled
    }
    Loader { // loaded on demand, and gone while Minecraft runs, so that 3D never costs the game a frame
        id: model
        anchors.fill: parent
        active: Scenes.current !== "" && Game.phase !== "running"
        asynchronous: true
        source: active ? "scene3d/ModelScene.qml" : ""
        // Drawn under the painting until it is ready, because meshes load while they are drawn.
        z: stage.modelled ? 0 : -1
        opacity: stage.modelled ? 1 : 0.01
        Behavior on opacity { NumberAnimation { duration: Theme.slow } }
        onStatusChanged: if (status === Loader.Error) console.warn("3D scenes are not available in this build, showing the painting instead")
        onLoaded: {
            item.scene = Qt.binding(() => Scenes.active)
            item.live = Qt.binding(() => stage.live)
            item.life = Qt.binding(() => stage.life)
        }
    }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: stage.modelled ? stage.dim : 0 }
}
