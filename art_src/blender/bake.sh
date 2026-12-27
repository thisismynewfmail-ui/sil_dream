#!/usr/bin/env bash
# ./bake.sh <size> <spp> <probe spp>     Bakes the hotel's radiosity. 512 16 8 is a sketch; 2048 96 64 is the real thing.
cd "$(dirname "$0")"; SZ=${1:-2048}; SP=${2:-96}; PS=${3:-64}
O=../../assets/light; T=${TMPDIR:-/tmp}/sd_bake; mkdir -p "$O" "$T"
export PYTHONDONTWRITEBYTECODE=1
run() { "${BLENDER:-blender}" -b ../blend/hotel.blend --python-exit-code 1 -P bake_hotel.py -- "$@" 2>&1 | grep -E "\[sd\]|Error|Traceback"; }
for g in ${GROUPS_:-0 1 2 3}; do
  run lm $g $SZ $SP "$T/lm$g.npy"
  "${BLENDER:-blender}" -b --factory-startup -P denoise.py -- "$T/lm$g.npy" "$T/dn$g.npy" 2>&1 | grep -E "\[sd\]|Error|Traceback"
done
[ "$PS" != 0 ] && run probes $PS "$O"
python3 pack_light.py "$T" "$O"
