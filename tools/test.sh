#!/usr/bin/env bash
# tools/test.sh res://tools/tests/play_area1.gd [args]     headless, faster than real time
cd "$(dirname "$0")/.."
SD_BOT=1 timeout ${LIMIT:-240} "${GODOT:-godot}" --headless --path . --fixed-fps 60 -s tools/run.gd -- "$@" 2>&1 | grep -vE "sound missing|push_warning|^$|Godot Engine|backtrace|^ +\[[0-9]+\]"
exit ${PIPESTATUS[0]}
