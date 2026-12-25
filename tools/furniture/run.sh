#!/bin/sh
# Rebuild every model made for the game (needs: pip install bpy numpy pillow). ~4 minutes.
cd "$(dirname "$0")" || exit 1
M=../../godot/assets/meshes; O=$M/home; W=$(mktemp -d); mkdir -p "$O" "$M/yard" "$M/fishing"
python3 pieces.py "$O" "$W" futon table cushion chest books tea irori andon rug vase shelf jar screen scroll &
python3 room.py "$O/room_home.glb" 5.4 6.2 &
python3 room.py "$O/room_hall.glb" 8.4 8.2 &
wait
python3 more.py "$O" "$W" kotatsu step_chest hibachi go_board shamisen daruma cat kokeshi swords fan mirror kimono &
python3 yard.py "$M/yard" "$W" well stone_lantern cart barrels scarecrow shrine parasol koinobori deer_scare chop_block harvest &
python3 yard.py "$M/fishing" "$W" ayu masu namazu koi rod bobber &
wait
