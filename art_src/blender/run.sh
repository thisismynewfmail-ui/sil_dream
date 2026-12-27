#!/usr/bin/env bash
# Usage: ./run.sh build_arcade.py [more.py ...]   Builds run in parallel. BLENDER can point at another binary.
cd "$(dirname "$0")"
export PYTHONDONTWRITEBYTECODE=1
pids=()
for s in "$@"; do
  "${BLENDER:-blender}" -b --factory-startup --python-exit-code 1 --python-expr "import sys; sys.path.insert(0, '$PWD')" -P "$s" > "/tmp/sd_${s%.py}.log" 2>&1 &
  pids+=($!)
done
rc=0
for p in "${pids[@]}"; do wait "$p" || rc=1; done
for s in "$@"; do grep -hE "\[sd\]|Error|Traceback|File \"/home|^    [a-z]" "/tmp/sd_${s%.py}.log" | grep -v "Error: Not freed" | head -14; done
exit $rc
