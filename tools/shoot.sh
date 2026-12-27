#!/usr/bin/env bash
# tools/shoot.sh script.gd out.png [WxH]   Renders with the real Forward+ renderer (software Vulkan if there is no GPU).
cd "$(dirname "$0")/.."
SHOT="$2" xvfb-run -a -s "-screen 0 1920x1080x24" "${GODOT:-godot}" --path . --rendering-driver vulkan --audio-driver Dummy --resolution "${3:-1280x720}" -s "$1" -- "${@:4}" 2>&1 | grep -vE "^$|Godot Engine|Vulkan 1|main.tscn" | sort | uniq -c | head -${LINES_MAX:-14}
