#!/usr/bin/env bash
# tools/shotset.sh shots.json [WxH]
cd "$(dirname "$0")/.."
SHOT=- xvfb-run -a -s "-screen 0 1920x1080x24" "${GODOT:-godot}" --path . --rendering-driver vulkan --audio-driver Dummy --resolution "${2:-960x540}" -s tools/run.gd -- res://tools/shots/shot.gd "$1" 2>&1 | grep -vE "sound missing|push_warning|^$|sandbox|backtrace|     \[[0-9]\]|Godot Engine|Vulkan 1" | sort | uniq -c | head -${LINES_MAX:-20}
