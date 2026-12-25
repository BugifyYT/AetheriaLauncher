#!/bin/bash
# Uses the AppImage the way a new player would: install the modpack, add an offline account, press Play,
# then look at every page and at a 3D scene. Leaves screenshots and logs in ./proof.
set -u
app="$(realpath "$1")"; chmod +x "$app"
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p proof; proof="$PWD/proof"; n=0
data="$HOME/.local/share/PrismLauncher"
# Runners have no FUSE, players do.
export APPIMAGE_EXTRACT_AND_RUN=1

say() { echo "$*"; echo "$(date +%T) $*" >> "$proof/steps.txt"; }
shot() { n=$((n + 1)); import -window root "$proof/$(printf %02d $n)-$1.png"; }
finish() {
    cp -r "$data/logs" "$proof/logs" 2>/dev/null; cp "$data/prismlauncher.cfg" "$proof" 2>/dev/null
    mkdir -p "$proof/game-logs"; cp -r "$data"/instances/*/minecraft/logs/. "$proof/game-logs" 2>/dev/null
    close_all
}
# The launcher runs as ".../appimage_extracted_<id>/AppRun", so its own name is not in the command line.
# Waits until it is gone: a second copy would only hand over to the first and close.
close_all() {
    pkill java; pkill -f 'appimage_extracted_[^ ]*/AppRun'
    for _ in $(seq 30); do pgrep -f 'appimage_extracted_[^ ]*/AppRun' > /dev/null || return 0; sleep 1; done
    pkill -9 -f 'appimage_extracted_[^ ]*/AppRun'; sleep 1
}
fail() { say "FAILED: $*"; echo "::error::$*"; shot failed; finish; exit 1; }

open_launcher() {
    "$app" >> "$proof/output.txt" 2>&1 &
    pid=$!; win=
    for _ in $(seq 60); do
        sleep 1; kill -0 $pid 2>/dev/null || fail "The launcher closed itself"
        win=$(xdotool search --onlyvisible --name "Aetheria Launcher" 2>/dev/null | tail -1)
        [ -n "$win" ] && break
    done
    [ -n "$win" ] || fail "No window appeared"
    sleep 6; xdotool windowfocus "$win"; place
}
place() { eval "$(xdotool getwindowgeometry --shell "$win")"; say "Window $WIDTH x $HEIGHT at $X,$Y"; }
# Negative values count from the right or bottom edge.
click() {
    local x=$1 y=$2; [ "$x" -lt 0 ] && x=$((WIDTH + x)); [ "$y" -lt 0 ] && y=$((HEIGHT + y))
    xdotool mousemove $((X + x)) $((Y + y)); sleep 0.3; xdotool click 1; sleep 1.5
}

openbox & sleep 2
open_launcher; shot first-start
xdotool key ctrl+4; sleep 1; shot modpack
xdotool key ctrl+5; sleep 1; shot settings
xdotool key ctrl+1; sleep 1
click -92 -70; sleep 6; shot installing
say "Installing"
for i in $(seq 180); do
    ls "$data"/instances/*/aetheria-files.json > /dev/null 2>&1 && break
    kill -0 $pid 2>/dev/null || fail "The launcher closed itself"
    sleep 5; [ $((i % 6)) = 0 ] && shot installing
done
ls "$data"/instances/*/aetheria-files.json > /dev/null 2>&1 || fail "The modpack did not install"
say "Installed: $(ls "$data"/instances/*/minecraft/mods/*.jar | wc -l) mods"
sleep 5; shot asks-for-player
click 150 -91; xdotool type --delay 60 Friend_01; sleep 1; shot offline-name
xdotool key Return; sleep 2; shot ready-to-play
click -92 -70
for i in $(seq 18); do sleep 10; [ $((i % 3)) = 1 ] && shot launching; pgrep -f net.fabricmc.loader > /dev/null && java=1 && break; pgrep -f NewLaunch.jar > /dev/null && java=1 && break; done
[ "${java:-}" = 1 ] || fail "Minecraft never started"
sleep 30; shot playing
say "Minecraft was started"
close_all

python3 "$here/make-test-scene.py" "$data/scenes/stone"
sed -i '/^AetheriaScene=/d; /^\[General\]/a AetheriaScene=stone' "$data/prismlauncher.cfg"
open_launcher; sleep 2; shot scene-3d
grep -h -i "scene model\|not available in this build" "$proof/output.txt" "$data"/logs/*.log && fail "The 3D scene did not load"
for key in 2:worlds 3:screenshots 4:modpack 5:settings; do xdotool key "ctrl+${key%%:*}"; sleep 1; shot "${key##*:}"; done
xdotool key alt+F4; sleep 3
kill -0 $pid 2>/dev/null && fail "The launcher did not close"
say "Done"; finish
grep -E "qrc:.*(Error|Unable|undefined)" "$proof/output.txt" && { echo "::error::The interface reported errors"; exit 1; }
exit 0
