import QtQuick
import QtQuick3D
import QtQuick3D.Helpers
import QtQuick3D.AssetUtils

// A scene made in Blender: scene.json says what is in it, docs/SCENES.md says how to make one.
// Animations in the model play by themselves. A camera in scene.json is optional: without one,
// the model is framed so that it fits.
Item {
    id: m
    property var scene: ({})
    property real life: 1
    property bool live: true
    readonly property bool ready: count > 0 && loaded === count && !failed && (!framed || looks >= 40)
    readonly property int count: (scene.models ?? []).length
    property int loaded: 0
    property bool failed: false

    readonly property var cam: scene.camera ?? ({})
    readonly property var sun: scene.sun ?? ({})
    function vec(a, x, y, z) { return a ? Qt.vector3d(a[0], a[1], a[2]) : Qt.vector3d(x, y, z) }

    // Everything the models take up, for framing them. A mesh knows its size once it has been drawn.
    property vector3d low: Qt.vector3d(0, 0, 0)
    property vector3d high: Qt.vector3d(0, 0, 0)
    readonly property vector3d middle: low.plus(high).times(0.5)
    readonly property real reach: Math.max(0.01, high.minus(low).length() / 2)
    readonly property bool framed: !m.cam.position
    property int looks: 0
    function measure() {
        let l = null, h = null
        const visit = (node) => {
            const box = node.bounds
            if (box && node.materials !== undefined && box.maximum.minus(box.minimum).length() > 0) {
                for (let i = 0; i < 8; ++i) {
                    const p = node.mapPositionToScene(Qt.vector3d(i & 1 ? box.minimum.x : box.maximum.x, i & 2 ? box.minimum.y : box.maximum.y, i & 4 ? box.minimum.z : box.maximum.z))
                    l = l ? Qt.vector3d(Math.min(l.x, p.x), Math.min(l.y, p.y), Math.min(l.z, p.z)) : p
                    h = h ? Qt.vector3d(Math.max(h.x, p.x), Math.max(h.y, p.y), Math.max(h.z, p.z)) : p
                }
            }
            for (const child of node.children) visit(child)
        }
        visit(world)
        if (l) { low = l; high = h }
        return l !== null
    }
    Timer { // the first frames bring the sizes
        interval: 50; repeat: true
        running: m.framed && m.loaded === m.count && m.count > 0 && m.looks < 40
        onTriggered: m.looks = m.measure() ? 40 : m.looks + 1
    }

    View3D {
        id: view
        anchors.fill: parent
        camera: camera
        // Nothing moves, nothing is drawn: the view renders on demand and the clock below is what asks for it.
        renderMode: View3D.Offscreen
        environment: ExtendedSceneEnvironment {
            backgroundMode: m.scene.environment ? SceneEnvironment.SkyBox : SceneEnvironment.Color
            clearColor: m.scene.background ?? "#151418"
            lightProbe: m.scene.environment ? probe : null
            probeExposure: m.scene.exposure ?? 1
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.High
            tonemapMode: SceneEnvironment.TonemapModeFilmic
            fog: Fog { enabled: m.scene.fog !== undefined; color: m.scene.fog?.color ?? "#8a6f9c"; depthEnabled: true; depthNear: m.scene.fog?.near ?? 100; depthFar: m.scene.fog?.far ?? 1000 }
        }
        Texture { id: probe; source: m.scene.environment ?? "" }

        PerspectiveCamera {
            id: camera
            fieldOfView: m.cam.fov ?? 40
            readonly property vector3d aim: m.vec(m.cam.target, m.middle.x, m.middle.y, m.middle.z)
            readonly property real away: m.reach / Math.sin(fieldOfView / 2 * Math.PI / 180) * 1.05
            position: m.vec(m.cam.position, m.middle.x + away * 0.45, m.middle.y + away * 0.28, m.middle.z + away * 0.85)
            clipNear: Math.max(0.01, away / 1000); clipFar: away * 20
            function look() { lookAt(aim) }
            onPositionChanged: look()
            onAimChanged: look()
            Component.onCompleted: look()
        }
        DirectionalLight {
            eulerRotation: m.vec(m.sun.rotation, -35, -40, 0)
            color: m.sun.color ?? "#ffe2bd"
            ambientColor: m.scene.environment ? "#000000" : "#5a546b" // no side is ever black
            brightness: (m.sun.brightness ?? 1.2) * (0.15 + 0.85 * m.life)
            castsShadow: m.sun.shadow ?? true
            shadowMapQuality: Light.ShadowMapQualityMedium
            shadowFactor: 60
        }
        Node {
            id: world
            // An optional slow turn, for a model shown on its own.
            NumberAnimation on eulerRotation.y { running: (m.scene.turn ?? 0) > 0 && m.live && !Theme.still; loops: Animation.Infinite; from: 0; to: 360; duration: 1000 * (m.scene.turn || 60) }
            Repeater3D {
                id: models
                model: m.scene.models ?? []
                RuntimeLoader {
                    required property var modelData
                    source: modelData.source
                    position: m.vec(modelData.position, 0, 0, 0)
                    eulerRotation: m.vec(modelData.rotation, 0, 0, 0)
                    scale: Qt.vector3d(modelData.scale ?? 1, modelData.scale ?? 1, modelData.scale ?? 1)
                    Component.onCompleted: settle()
                    onStatusChanged: settle()
                    property bool told: false
                    function settle() {
                        if (told || status === RuntimeLoader.Empty) return
                        told = true
                        if (status === RuntimeLoader.Success) m.loaded++
                        else { m.failed = true; console.warn("Scene model", modelData.source, "could not be loaded:", errorString) }
                    }
                }
            }
        }
    }
}