# Scenes made in Blender

The picture above the Play button is a stage. It shows the painting unless a 3D scene is chosen. A scene is a folder:

```
scenes/
  castle/
    scene.json
    castle.glb
    evening.hdr      (optional)
```

| Where | Who gets it |
| --- | --- |
| `launcher/aetheria/scenes/` in this repository | Everyone, with the next release |
| `scenes/` in the data folder (Settings, Launcher, Data folder) | You. Good for trying things out |

As soon as there is one, Settings, Appearance has a Scene choice. A scene in the repository with `"default": true` is what players see until they choose another.

## Export from Blender

1. Apply scale to everything (Ctrl+A, Scale). One Blender metre is one unit.
2. Use the Principled BSDF with image textures. Procedural materials do not export, so bake them first.
3. File, Export, glTF 2.0, format **glTF Binary (.glb)**, with **+Y Up** on. Include animations if there are any.
4. Animations in the file play by themselves, in a loop.

It is a launcher, so keep it light: under 150,000 triangles, textures of 2048 pixels or less, and under 30 MB is a good target.

## scene.json

Only `models` is required.

```json
{
  "name": "Castle at dusk",
  "default": false,
  "models": [
    "castle.glb",
    { "file": "island.glb", "position": [4, 0, -2], "rotation": [0, 45, 0], "scale": 0.5 }
  ],
  "camera": { "position": [6, 3, 9], "target": [0, 1.5, 0], "fov": 35 },
  "sun": { "rotation": [-30, -50, 0], "color": "#ffd9a8", "brightness": 1.6, "shadow": true },
  "environment": "evening.hdr",
  "exposure": 1.0,
  "background": "#2a2140",
  "fog": { "color": "#8a6f9c", "near": 10, "far": 60 },
  "turn": 0
}
```

| Key | Meaning |
| --- | --- |
| `camera` | Without a position the camera frames the models so that they fit |
| `environment` | An HDRI, used as sky and as light |
| `turn` | Seconds for one slow turn of the whole scene. 0 keeps it still |

Files have to be inside the scene's folder. If a scene cannot be loaded, the painting stays and the launcher log says why.

## How it fits together

`Scenes.cpp` finds and checks scene folders. `Stage.qml` decides what stands on the stage, and hands it two things: `live` (is anyone looking) and `life` (0 while the modpack is not installed, 1 when it is). `scene3d/ModelScene.qml` draws a scene with Qt Quick 3D and is only loaded when one is chosen, so the painting costs nothing extra. It is unloaded while Minecraft runs. A different kind of scene is one new file next to it and one new case in `Stage.qml`.
