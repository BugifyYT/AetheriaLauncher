#!/usr/bin/env python3
"""make-test-scene.py <folder>: a tiny animated scene, a stone turning above a slab. Stands in for a Blender export."""
import json
import math
import os
import struct
import sys

out = sys.argv[1]
os.makedirs(out, exist_ok=True)

positions, normals, indices = [], [], []
for axis in range(3):
    for side in (1, -1):
        normal = [0, 0, 0]
        normal[axis] = side
        u, v, first = (axis + 1) % 3, (axis + 2) % 3, len(positions)
        for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            corner = [0, 0, 0]
            corner[axis], corner[u], corner[v] = side, a, b * side
            positions.append(corner)
            normals.append(normal)
        indices += [first, first + 1, first + 2, first, first + 2, first + 3]

times = range(5)
turns = [(0, math.sin(k * math.pi / 4), 0, math.cos(k * math.pi / 4)) for k in times]
heights = [(0, 2.2 + 0.5 * (k % 2), 0) for k in times]


def floats(rows):
    return b"".join(struct.pack("<%df" % len(row), *row) for row in rows)


blob, views = b"", []
for part in (floats(positions), floats(normals), struct.pack("<%dH" % len(indices), *indices),
             struct.pack("<5f", *times), floats(turns), floats(heights)):
    views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(part)})
    blob += part


def accessor(view, kind, count, shape, **more):
    return {"bufferView": view, "componentType": kind, "count": count, "type": shape, **more}


def material(color, roughness):
    return {"pbrMetallicRoughness": {"baseColorFactor": color, "metallicFactor": 0, "roughnessFactor": roughness}}


gltf = {
    "asset": {"version": "2.0"},
    "scene": 0,
    "scenes": [{"nodes": [0, 1]}],
    "nodes": [{"name": "slab", "mesh": 0, "scale": [2, 0.4, 2]}, {"name": "stone", "mesh": 1, "translation": [0, 2.2, 0]}],
    "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1}, "indices": 2, "material": m}]} for m in (0, 1)],
    "materials": [material([0.25, 0.45, 0.25, 1], 0.8), material([0.95, 0.6, 0.25, 1], 0.4)],
    "accessors": [
        accessor(0, 5126, 24, "VEC3", min=[-1] * 3, max=[1] * 3),
        accessor(1, 5126, 24, "VEC3"),
        accessor(2, 5123, 36, "SCALAR"),
        accessor(3, 5126, 5, "SCALAR", min=[0], max=[4]),
        accessor(4, 5126, 5, "VEC4"),
        accessor(5, 5126, 5, "VEC3"),
    ],
    "animations": [{
        "name": "float",
        "samplers": [{"input": 3, "output": 4}, {"input": 3, "output": 5}],
        "channels": [{"sampler": 0, "target": {"node": 1, "path": "rotation"}}, {"sampler": 1, "target": {"node": 1, "path": "translation"}}],
    }],
    "bufferViews": views,
    "buffers": [{"byteLength": len(blob)}],
}
text = json.dumps(gltf).encode()
text += b" " * (-len(text) % 4)
blob += b"\0" * (-len(blob) % 4)
with open(os.path.join(out, "stone.glb"), "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)))
    f.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)
with open(os.path.join(out, "scene.json"), "w") as f:
    json.dump({"name": "Turning stone", "models": ["stone.glb"], "background": "#3a2f52"}, f)
