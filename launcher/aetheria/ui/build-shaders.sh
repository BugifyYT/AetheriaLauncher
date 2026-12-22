#!/bin/sh
# Recompile the UI shaders. Needs `qsb` from the Qt Shader Tools module.
# The .qsb files are committed so that building the launcher does not need it.
cd "$(dirname "$0")/shaders" || exit 1
for f in *.frag; do
    "${QSB:-qsb}" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$f.qsb" "$f" || exit 1
done
