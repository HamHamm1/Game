#!/bin/sh
# Rebuilds villager_uncle.glb and villager_girl.glb from villager_walk_fixed.glb.
# Needs: pip install bpy numpy scipy pillow. Usage: run.sh <empty work folder>
set -e
T=$(cd "$(dirname "$0")" && pwd); cd "$1"
python3 "$T/bake.py"
for w in uncle girl; do python3 "$T/reshape.py" $w; python3 "$T/export.py" $w; done
