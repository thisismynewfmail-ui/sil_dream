#!/usr/bin/env bash
# ./pv.sh arcade out.png [objs] [yaw] [cols] [spp] [res]
cd "$(dirname "$0")"; n=$1; shift
"${BLENDER:-blender}" -b "../blend/$n.blend" -P preview.py -- "$@" 2>&1 | grep -E "\[sd\]|Error|Traceback" | head
