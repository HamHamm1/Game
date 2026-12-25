#!/bin/sh
# Rebuild every home model (needs: pip install bpy numpy pillow). ~2 minutes.
cd "$(dirname "$0")" || exit 1
O=../../godot/assets/meshes/home; W=$(mktemp -d); mkdir -p "$O"
python3 pieces.py "$O" "$W" futon table cushion chest books tea irori andon rug vase shelf jar screen scroll &
python3 room.py "$O/room_home.glb" 5.4 6.2 &
python3 room.py "$O/room_hall.glb" 8.4 8.2 &
wait
