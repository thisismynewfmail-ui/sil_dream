#!/usr/bin/env bash
# Rebuild pieces of the project.  tools/build.sh materials | models | import | scenes | all
set -e
cd "$(dirname "$0")/.."
G="${GODOT:-godot} --headless --path ."
flt() { grep -E "ERROR|WARN|SCRIPT|error:|materials:|saved|built" | grep -vE "sound missing|push_warning" | sort | uniq -c | head -${1:-20} || true; }
hq() { for f in dial_grandfather dial_tock metal_env earth_day earth_masks "$@"; do i="assets/textures/$f.jpg.import"; [ -f "$i" ] && grep -q "high_quality=false" "$i" && sed -i 's/compress\/high_quality=false/compress\/high_quality=true/' "$i"; done; true; }
for step in "$@"; do case $step in
  settings) $G -s tools/setup_project.gd 2>&1 | flt ;;
  materials) $G -s tools/make_materials.gd 2>&1 | flt ;;
  models) rm -f .godot/imported/*.glb-*; $G --import 2>&1 | flt ;;
  import) $G --import 2>&1 | flt ;;
  scenes) for s in tools/scenes/build_*.gd; do $G -s tools/run.gd -- "res://$s" 2>&1 | flt 40; done ;;
  all) "$0" settings import materials models scenes ;;
esac; done
