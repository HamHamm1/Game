#!/bin/sh
# Rebuild every model made for the game (needs: pip install bpy numpy pillow). ~an hour; DRAFT=1 is a quick look at half size.
cd "$(dirname "$0")" || exit 1
M=../../godot/assets/meshes; O=$M/home; W=$(mktemp -d); mkdir -p "$O" "$M/yard" "$M/fishing"
python3 pieces.py "$O" "$W" futon table cushion chest books tea irori andon rug vase shelf jar screen scroll &
python3 surfaces.py ../../godot/assets/textures/house &
wait
for r in home farmhouse workshop longhouse storehouse library inn hall; do python3 house.py ../../godot/data/village/rooms.json $r "$O/room_$r.glb" & done
wait
python3 even.py "$O"/room_*.glb
python3 more.py "$O" "$W" kotatsu step_chest hibachi go_board shamisen daruma cat kokeshi swords fan mirror kimono &
python3 yard.py "$M/yard" "$W" well stone_lantern cart barrels scarecrow shrine parasol koinobori deer_scare chop_block harvest lamp_post &
python3 yard.py "$M/fishing" "$W" ayu masu namazu koi rod bobber &
wait
python3 work.py "$O" "$W" kamado water_tub bales pickle_tubs bookcase desk workbench tool_wall loom counter taiko herbs long_table held_bowl held_cup held_book held_ladle held_plane held_abacus held_brush held_shamisen held_broom
