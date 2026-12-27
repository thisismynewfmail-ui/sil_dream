#!/usr/bin/env bash
# ./bake.sh <size> <spp> <probe spp>   |   ./bake.sh clean  (denoise again without baking)     Bakes the hotel's radiosity. 512 16 8 is a sketch; 2048 96 64 is the real thing.
cd "$(dirname "$0")"; SZ=${1:-2048}; SP=${2:-96}; PS=${3:-64}
O=../../assets/light; T=${TMPDIR:-/tmp}/sd_bake; mkdir -p "$O" "$T"
export PYTHONDONTWRITEBYTECODE=1
run() { "${BLENDER:-blender}" -b ../blend/hotel.blend --python-exit-code 1 -P bake_hotel.py -- "$@" 2>&1 | grep -E "\[sd\]|Error|Traceback"; }
clean() {   # lights stay as baked; only the noise goes
  [ -n "$KEEP_GEO" ] && [ -f "$T/geo$1.npz" ] || run geo $1 $SZ "$T/geo$1.npz"
  "${BLENDER:-blender}" -b --factory-startup -P denoise.py -- "$T/lm$1.npy" "$T/geo$1.npz" "$T/dn$1.npy" 2>&1 | grep -E "\[sd\]|Error|Traceback"
  python3 gather.py "$T/dn$1.npy.stage.npz" "$T/geo$1.npz" "$T/dn$1.npy" && rm -f "$T/dn$1.npy.stage.npz"
}
if [ "$1" = clean ]; then SZ=2048; for g in ${GROUPS_:-0 1 2 3}; do clean $g; done; python3 pack_light.py "$T" "$O"; exit; fi
for g in ${GROUPS_:-0 1 2 3}; do
  run lm $g $SZ $SP "$T/lm$g.npy"
  clean $g
done
[ "$PS" != 0 ] && run probes $PS "$O"
python3 pack_light.py "$T" "$O"
