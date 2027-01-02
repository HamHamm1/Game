# CHANGELOG

All notable architectural and implementation changes to Project Aletheia
(the original first-person open-world life-sim RPG that replaces the retired
Spirit World MMORPG). Newest first. See AI_RULES.md — every change that
touches architecture appends here.

Status labels follow AI_RULES.md Rule 11:
`IMPLEMENTED` · `PARTIALLY IMPLEMENTED` · `BLOCKED` · `NOT IMPLEMENTED` ·
`NEEDS ART` · `NEEDS TESTING`.

---

## [Unreleased]

### Phase 2 M2.45 — Villagers, step 1 of 15: the eyes `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

The owner found the people ugly and asked for 15 steps: 1 eyes, 2 brows and mouth, 3 skin, wrinkles and beard,
4 a face shape for each, 5 hair of Haruki, Ren and Sota, 6 hair of Mio and Kaede, 7 hair of Gen, Fumi and Tetsu,
8 head, neck and ears, 9 builds (woman, man, old, child), 10 clothes cut like Japanese ones, 11 cloth folds and
patterns, 12 belts, sandals and things worn, 13 hands and feet, 14 blinking, glances and a mouth that speaks, 15 all eight
together in the village, speed and size.

- **Eyes** were some 40 texels wide. Now the shader draws them (`eyes.gdshaderinc`) from a second UV that says where on
  the face a point is: sharp at any distance. Iris, lid, fold, lashes and two lights; own colour and shape for each
  villager (`eyes` in `villagers.json`).
- **The fringe** lay across one eye and cut it. That side of the face is now made like the other (`tools/villagers/reshape.py`).
- **Haruki** has a body of his own made from the owner's (`villager_haruki.glb`, 36k triangles in place of 109k). The
  owner's file is unchanged, in `originals/npc/`, and no longer goes into the APK.
- The face keeps more triangles than the rest of the body.
- Left for later steps: skin showing through the hair at the temples, hard wrinkle lines, a faint seam beside the nose.
  In the village itself only Haruki has been looked at.

### Phase 2 M2.44 — ACES film curve, opened shadows, light thrown back by the ground `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

- **ACES** instead of the filmic curve. On phones the picture before it holds at most twice white, so white sits at 2.0.
- **Shadows** sink with ACES, so the last colour step opens them again; colours are a little fuller to make up for it.
- **Exposure** follows the place: wider indoors and at night, narrower over snow.
- **Houses in the shade** (Haruki's front was nearly black at noon): sunlit ground now throws warm light back at walls and the underside of eaves. None at night.
- **Faces** are set a little darker, so that the steeper curve does not burn them out at noon.
- Motion blur (item 11 of the owner's list) was skipped at the owner's word.

### Phase 2 M2.43 — Lanterns and the sun on the water bloom, nothing else `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

- **Bloom** is now on for MEDIUM too (off on LOW). Only what is far brighter than white takes part: lit lanterns, the sun's disc (not caught in any picture yet) and its glints on the stream. Checked by drawing the bloom alone: house walls, snow, sky and blossom add nothing.
- Lit lantern paper and the heart of each lantern's light are brighter than white now; the stream has real points of sunlight on its ripples.
- **Blossom** struck by a low sun no longer burns out to orange-white.
- **Cost:** a few extra blurs of a shrinking picture each frame. Not measured on a phone.

### Phase 2 M2.42 — Mist that thickens with distance and catches the sun `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

- **Air:** nothing within 7 m of the camera is veiled; from there the haze thickens. Near at dawn and on misty or rainy days, far off at noon. It takes the colour of a low sun when one looks towards it. The mountains' feet sink in it, their tops stand out.
- **Banks of mist** (`mist_banks.gd`, `mist.gdshader`) lie over the stream and creep up its banks, drift slowly, and take real sunlight, shadows and lantern light. They fade out around the camera, so the player stays clear. Thick at dawn, thin in the evening and at night, nearly none at noon.
- They replace three flat white squares that showed with hard edges on misty days.
- **Cost:** one draw call for up to 34 see-through sheets (24 on MEDIUM, none on LOW, which keeps the haze). Not measured on a phone.

### Phase 2 M2.41 — The stream, puddles, metal and the looking-glass reflect what is there `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

- **Stream and puddles** (`mirror.gd`, `mirror.gdshaderinc`): the village is drawn a second time, small, as the water sees it. Nearly a mirror seen flat, clear seen from above; ripples and foam break it up. Grass is left out. Off when no water is in view, and on LOW (blurred sky as before).
- **Puddles** have their own shape now (a step or two across, in bare hollows), grow as it rains, show rings of drops, dry from the edge.
- **Indoors** (`room_mirrors.gd`): each room is photographed when one comes in and every half hour of the day; pots, kettles, glaze, lacquer and the looking-glass show it. People who move do not appear in it.
- **Cost:** on MEDIUM the second picture is a third of the size, every third frame, but such a frame draws about half as many triangles again, its shadows included. Not measured on a phone.

### Phase 2 M2.40 — Light through thin things; villagers no longer glow `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

- **Found: villagers lit themselves.** Their model files carry their own picture as emission, so they were as bright at night and in the shade as at noon, and looked flat and pasted on. They now have their own shader (`person.gdshader`) and take the light of the place, with a little added so a face can be read.
- **Sun behind thin things** (`through.gdshaderinc`, set by `RegionLightingController`): blossom, needles, grass, flowers, carp streamers, the paper of the parasol, the edge of sleeves, and skin (reddish). Strongest when looking towards the sun, off at night, weak under clouds. It does not know whether a house stands between.
- **Paper**: windows and lamps are brightest seen straight on, lamps redder to the edge (`lamp_paper.gdshader`).

### Phase 2 M2.39 — Shade in gaps, corners and under feet `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

- The phone renderer has no ambient occlusion, so it is worked out beforehand (`tools/bake_shade.py`) from the models, which are not changed: houses, props and yard things have one value for each vertex (`weathered.gdshader`), villagers a picture laid out like their texture. +2 MB at most.
- Mostly the light of the sky is held back, sunlight only a little, and never below 38 %: no black rims. After `reimport` of a changed model its values must be worked out again; `ShadeMaps` leaves them out when the vertex count differs.
- **Under each foot** of a villager a small patch that fades as the foot lifts (`step_shade.gd`); the wide patch under the body is fainter.
- Not covered: trees (shaded in their own shader), river rocks, furniture (has its own).

### Phase 2 M2.38 — Shadows sharp at the foot, soft further off `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

- **Phones had hard, jagged shadows**: the engine turns the soft filter off on Android by default; earlier renders here showed the softer desktop setting. Now set for each preset (`shadow_filter`, `shadow_map`, `shadow_blur` in `graphics_manager.gd`); HIGH and ULTRA also get a shadow map twice as fine.
- **Edges spread with distance** on the ground (`sun_reach.gd`, `terrain_splat.gdshader`): the engine's own way does not work in the phone renderer. How far the sunlight has come from its caster is worked out on another thread whenever the sun has moved 1.5 degrees. Not on snow, where the grain would show.
- Not covered: shadows that fall on walls, plants and people keep one softness. LOW has no shadows.

### Phase 2 M2.37 — Golden hour `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

- **A low warm sun**: about 10 degrees up around 06:15 and from 17:45 to 18:45 (`lighting_profile.gd`). Sky, haze and shade were all one beige in the evening; now the shade and the sky away from the sun are cool, and warmth comes from the sun alone.
- **No flat fill then**: 85 % of the fill comes from the sky instead of half (`GOLDEN_SKY_FILL`).
- **Overcast evenings**: clouds hide most of the low sun.
- Noon and night as before. Costs nothing more to draw.

### Phase 2 M2.36 — Dull where dusty, bright where wet or polished `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card. Not in any build yet.

- **Houses and things** (`weathered.gdshader`): the roughness maps of the owner's houses are nearly one value (0.56-0.71, spread 0.05), so tiles, wood and plaster shone alike. Now tiles are smoother than bare wood and plaster, boards within reach are polished in places, and dust, moss, cracks and joints are dull.
- **Rain on houses**: roofs, things in the open and the foot of the walls darken and shine, with film gathering unevenly; what is under the eaves stays dry. Dries with the ground. Tree trunks darken and shine only a little.
- **Rooms**: boards trodden smooth where there is light and dull under dust, the gold on painted doors shines and the paint does not, lamps show on polished wood. Furniture varies within each piece.
- **Ground**: dry soil is dull, the bank of the stream damp in places, path stones a little polished.

### Phase 2 M2.35 — Small dents and grain catch the light `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card; the cost on a phone is unknown. Not in any build yet.

- **Slopes of the worn surfaces** (`assets/textures/fx/wear_relief.png`, same script and same picture as `wear.png`): cracks, grit and shallow dents tilt the surface on houses, things, rooms and bark. Cracks are about 1 cm wide, grit a few millimetres; gone beyond some metres. Stones of a plinth are round at their edges.
- **Ground** (`terrain_splat.gdshader`): had no relief. Pebbles and soil now get theirs from the photo that shows most at that spot, within about ten metres; weaker in grass and under snow. Off on LOW.
- **Rooms and furniture by day**: their daylight is baked, so the normal maps they already had did nothing until evening. They now lighten and darken with the side the windows are on.
- **Bark**: real slopes instead of screen differences, which drew a fine grid.

### Phase 2 M2.34 — Worn surfaces instead of flat ones `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card; what the extra texture reads cost a phone is unknown. Not in any build yet. No model changed its shape.

- **One noise, three sizes** (`wear.gdshaderinc`, `assets/textures/fx/wear.png`, drawn by `tools/make_wear.py`): large stains, middle blotches, fine grit, plus hairline cracks. The sizes do not divide each other and each is turned, so nothing is seen to repeat.
- **Outdoors** (`weathered.gdshader`, was `snowed.gdshader`): houses and things wear it all year, by where they stand, so two houses of one model differ. Rain streaks down walls, mud at the foot, a little dust, moss on the shaded side, cracks, bleached parts. The plinths under the houses were one flat grey and are now laid of cut stones. Snow as before. On LOW the models look as they did.
- **Indoors** (`room.gdshader`, `HouseGlow.AGE`): cracks and damp in plaster, soot high up, dust where nobody walks, scratches in boards; another part of the noise in every house. Off on LOW.
- **Bark** (`tree.gdshaderinc`): is laid on from two sides in metres. Before, it was wound round the middle of the tree and crooked trunks showed stretched zigzag lines.

### Phase 2 M2.33 — The villagers know each other `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Not in any build yet.

- **Bonds** (`Bonds` autoload, `data/bonds.json`): all 28 pairs have a tie, points and four levels, with words for each. Grows by an hour spent in one place with at most three people (counted at the next dawn), talk the player hears to the end, hall suppers and festivals, and most by favours. Never falls. Saved.
- **Favours**: a villager asks the player to take something to another (22 of them, one a day, one at a time); shown as a task, handed over in conversation.
- **Visits** once two are friends: Mio learns weaving at Fumi's, Gen has tea and Sota counts coins at Tetsu's, Kaede writes songs down at Ren's stage, Haruki reads at Kaede's or eats at Gen's, Ren has tea at Fumi's. 14 new overheard exchanges that wait for a level.
- **Notebook**: new tab "ผู้คน" with a web of threads (`BondWeb`) and the chosen villager's ties; the cards about people moved there from "เรื่องราว". Four new goals.
- New StoryState conditions `bond`, `every` (of so many days, which), `favour_from`, `favour_to`; effects `carry`, `hand_over`. The live talk is told how the villager stands with the others.

### Phase 2 M2.32 — Open, feathery trees that move in the wind `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders and a film made on a computer without a graphics card. The user asked for the trees of M2.31 to be adjusted before any build: more beautiful, more detail, moving in the wind.

- **Crowns** (`dress.py`, `sprays.py`): still the owner's trees, dressed with the owner's flowers and grass blades. The smooth ball is gone: boughs stand apart with air and branches between them, sprigs of blossom reach outwards at the edge and hang below, pines are in layers of needle tufts. Boughs differ in tint, the inside is darker. 5-11 thousand triangles near, 2-3 thousand far.
- **Wind** (`wind.gdshaderinc`): gusts cross the village in waves and take grass, trees and falling petals together (`Foliage.gust`, `Petals`). Trunks lean, boughs ride up and down, sprays shiver. Stronger in rain, nearly still in mist.
- The woods on the mountains use new pictures of these trees; they do not move.

### Phase 2 M2.31 — Trees with real blossom and needles, mountains all round `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card; cut-out leaves cost a phone more per pixel than smooth crowns did, how much is unknown. The user said the trees lack detail and asked for mountains around the village so that it does not feel empty.

- **Trees** (`tools/trees/dress.py`, `sprays.py`): trunks, branches and crown shapes are still the owner's models. Over the smooth crowns lie small pictures turned to the eye: blossom is the owner's flower model, needles are blades of the owner's grass model. Bark has cracks and lichen. New shaders `tree_wood`, `tree_sprays` (`tree.gdshaderinc`). Near trees went from 14-28 thousand triangles to 6-12 thousand, far ones to less than half. `make_lite_veg.py` must be followed by `dress.py`; the undressed copies are in `originals/veg_bare`.
- **Mountains** (`Backdrop`, `tools/trees/mountains.py`): wooded hills, rock and a few snowy tops on every side, and the stream runs on down its valley. **Scenery only**: no bodies, and the ground to walk on is exactly as small as before. About 3400 trees on the near slopes are pictures of the owner's own trees (`portraits.gd`); LOW shows 1500. Follows season, snow, haze and time of day, at any view distance. The two nearer painted ranges and the painted fields of M2.30 are gone from the sky shader.

### Phase 2 M2.30 — Things stand on the ground, calmer colours `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card; the cost on a phone is unknown. The user said single pieces were fine, but together they seemed to float and the colours were odd and unrealistic.

- **Furniture shade** (`RoomShade`): one small picture per room of where furniture stands, read by `room.gdshader`: dark where a piece touches the floor, on the wall behind it, and a soft shadow away from the window. Made again when the player moves something. Replaces the patches under furniture; small things on tables keep theirs.
- **Same light for room and furniture** (`daylight.gdshaderinc`): each piece takes the daylight of the floor where it stands, from the side of the windows, and gets darker towards its foot.
- **Colours**: less saturation and contrast for the whole picture; quieter plaster, straw and wood; inn walls are a red earth colour instead of bright red, longhouse and library walls calmer (the baked colours in the GLBs and `rooms.json` changed together). Less neon grass, blossom no longer purple in shade, evening less orange.
- **Horizon**: woods and fields are painted in the sky shader below the mountains, so the village no longer ends in white mist. No new terrain.

### Phase 2 M2.29 — Furniture and rooms made again, light with depth `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card; the cost on a phone is unknown. The user said the models looked careless and the picture flat.

- **Furniture, yard pieces and fish** rebuilt with `tools/furniture` (new material kit in `kit.py`, cloth prints in `patterns.py`): uneven hand-cut edges, worn corners, woven baskets, runny glazes, patterned cloth, and a normal and a roughness map for every piece. `Crafted` / `crafted.gdshader` adds a fine grain up close. Lamp posts are a real model now (`lamp_post.glb`) instead of two boxes.
- **Rooms** (`house.py`, `surfaces.py`): hewn posts and beams with nail covers, openwork transoms, painted sliding doors, cloth with folds, sharper wood. `house.py` also works out how much daylight reaches every corner (kept in the vertex colours' alpha; `even.py` cleans up corners buried under beams); `room.gdshader` turns it into light by day, so rooms are bright at the windows and dark in the back. Floors mirror the windows a little (not on LOW). Window paper shows fibres and the moving shadow of bamboo (`window_paper.gdshader`). Hearths indoors give a small warm light (not on LOW).
- **Outdoors**: stronger, warmer sun and a bluer, lower fill; shadows of clouds drift over ground, plants and stones (`clouds.gdshaderinc`); four ranges of mountains in mist are painted in the sky shader only, the ground is as small as before. Tree bark is no longer black.
- Interior ambient is darker by day on purpose; the floors in `LightingProfile` are unchanged.

### Phase 2 M2.28 — Light, shade and small details `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Seen only in renders on a computer without a graphics card: what it costs a phone, and how the softer edges (MSAA 2x on MEDIUM) look there, is unknown. In the same renders a frame took about 12-20 % longer than before.

- **Sun and sky.** The sun now rises in the east and sets in the west, so shadows turn through the day. Outdoors half of the fill light comes from the sky and the ground instead of one flat colour. Haze lights up under a low sun, clouds have bright edges near it. Filmic tone curve and a light colour grade (shadows a little blue, lights a little warm).
- **Contact shade.** `GroundShade`: houses, props, trees and stones leave a soft dark patch where they stand, and thick grass colours the soil under it; one small picture read by the ground shader. `SoftShade`: the same under furniture and villagers.
- **Ground.** Sharper up close, with small lumps; darkens and gets puddles in rain, dries slowly.
- **Plants.** Dark at the roots and inside the crowns, leaves let light through, gusts run over the grass. Less neon green.
- **Stones.** The owner's river stones get grain, moss, dark undersides and a wet line at the water (`stone.gdshader`); their shape is unchanged.
- **Water.** Clear at the edge, green where deep, foam along the banks, sun glitter, rings when it rains.
- **Houses.** `WindowLight`: daylight through every window with the lattice's shadow on the floor, a faint beam and dust; east windows are bright in the morning, west ones in the evening. Furniture throws shadows from the main window (not on LOW). Fixed: white dashes between floor boards (the sky showed through).
- **Lamps** have a glow in the air after dark and flicker slightly.
- **Villagers** are lit softly, with a thin rim of light.

### Phase 2 M2.27 — Ren comes by, and the big hall opens `NEEDS TESTING`

**NOT** ANDROID VERIFIED. The last of five new villagers; eight people live here now.

- Ren, a wandering musician, comes once Kaede has her ink (`kaede_ink`), takes the guest house
  for one night and keeps leaving tomorrow. Three quests: rosin for the third string, sweeping
  the big hall, and food for the road, after which Ren stays and the door is renamed.
- Body: `villager_wanderer.glb`, the owner's villager reshaped and repainted. Ren has a day,
  conversations, a favourite dish, things to do together, goals and memories; the others talk
  about Ren and with Ren, and the shared meal and the festivals include them.
- `Hall` (autoload, `data/village/hall.json`) and `HallPanel`: once the hall is swept the player
  can call everybody to a meal there at six, from the talk or the long table. Two to five
  cooked dishes are laid, everybody present gets closer (more with a favourite), a story goes
  round the tables (ten of them, two by season, one only once; told in turn), and then Ren plays.
  At least two days between meals, never on a festival or over another appointment; an evening
  nobody cooked for costs nothing.
- The drum on the stage can be beaten; after a meal the others cheer.
- Villagers can play the shamisen and sweep (`does: play`, `sweep`), and a place outdoors may have
  a `does` too: Ren plays by the stream. Music comes from the player of it and fades with distance.
- In a house, conversation and camera now go to the villager who is in the room, not to the body
  outside; nobody gets up while a conversation is going on.
- Sounds: two shamisen tunes, a drum and a broom, from `tools/make_sounds.py`.
- No new ground, houses or plants.
- Tests: arrival, calling, laying, eating, stories, drum data, saving, and a missed evening.

### Phase 2 M2.26 — Tetsu opens a shop, Kaede opens the book house `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Third and fourth of five new villagers; seven people live here now.

- Tetsu, who used to carry goods over the mountain, comes once Fumi's pickle jar is done
  (`fumi_pickle`) and lives behind the shop in the old storehouse. Kaede, a teacher, comes once
  the shop is open (`tetsu_shop`) and lives in the book house. The doors are renamed when the
  player has met them (`later` in `homes.json`).
- Bodies: `villager_trader.glb` and `villager_teacher.glb`, the owner's villager reshaped and
  repainted, about 36k triangles each. Each has a day, conversations, a favourite dish, things to
  do together, two quests, goals and memories; the others talk about them and with them, and the
  shared meal and the festivals include them.
- `Shop` (autoload, `data/village/shop.json`) and `ShopPanel`: limited goods a day, one piece of
  furniture a day at 25 % off, and one thing a day Tetsu pays 40 % more for. Open from the talk or
  the counter, only while Tetsu is behind it. The village baskets stay as they were.
- `Library` (autoload, `data/village/books.json`) and `LibraryPanel`: ten short books, one new
  one a day, each worth skill points; a lesson a day with Kaede; and the record of the village,
  written from what has happened. Opened from the talk or the bookcases.
- New ingredients (miso, tofu, red beans) and two dishes with effects of their own: miso soup
  (cheaper shopping) and sweet bean soup (more from books and lessons; its recipe is in a book).
- Sota goes to class at noon once there is a teacher: a part of a schedule's day may have a `when`.
- Villagers can count on an abacus and write with a brush (`does: count`, `write`).
- The notebook, the shop and the book house share one page layout (`PagePanel`).
- No new ground, houses or plants.
- Tests: arrivals, stock, prices that cannot be traded in a circle, books, lessons, saving, and
  both panels from talk to page; meal and festivals with all seven.

### Phase 2 M2.25 — Fumi and Sota move in `NEEDS TESTING`

**NOT** ANDROID VERIFIED. First two of five new villagers; five people live here now.

- Grandmother Fumi and her grandson Sota cross the bridge once it is repaired (`gen_bridge`
  done) and take the empty long house. Until then they are nowhere to be met.
- Bodies: `villager_granny.glb` and `villager_boy.glb`, the owner's own villager reshaped and
  repainted (`tools/villagers/run.sh`), about 36k triangles each, same skeleton.
  `villagers.json` now also gives `size`, `stoop` and `speed`; `NpcPrototype.become()` applies them.
- Each has a day, conversations, a favourite dish, things to do together, two quests
  (`fumi_pickle`, `fumi_cloth`, `sota_treasure`, `sota_letter`), goals and memories. Haruki, Gen
  and Mio talk about them and with them; the shared meal and the festivals include them.
- Fumi weaves at her loom (`does: weave`). A place may have a `seat`, for benches and stools that
  are solid: the body slides onto it while sitting down, and short people are lifted to its height.
- Dialogue lines may have a `when`, so nobody speaks who is not there.
- No new ground, houses or plants.
- Tests: they wait for the bridge, each has a body of their own size, every place of theirs can
  be reached, and the meal and the festivals have room and words for all five.

### Phase 2 M2.24 — Houses that differ, and people living in them `NEEDS TESTING`

**NOT** ANDROID VERIFIED.

- Every house has a floor plan of its own (`data/village/rooms.json`, `HousePlan`); seven of
  the eight have several rooms with sliding doors or curtains between them. The player's own
  house is unchanged, so saved furniture stays where it was. Same houses outside, no new ground.
- `tools/furniture/house.py` builds the rooms from that file with wood, plaster, tatami, earth
  and stone shared by all of them (`surfaces.py`); replaces `room.py`. Thirteen new pieces of
  furniture (`work.py`): clay stove, loom, workbench, bookcase, desk, shop counter and others.
- Haruki, Gen and Mio cook, eat, drink tea, read and plane wood indoors, by their schedules
  (`spot` and `does` of a place). `HousePeople` walks them round walls and furniture, from room
  to room and in and out of the door; `NpcLife` moves the arm and puts the ladle, bowl, cup,
  book or plane in the hand. They say something when the player comes near.
- Outside (`HouseSigns`): smoke from the roof while somebody cooks, lamplight at the door until
  they go to bed. Inside: the stove burns, steams and crackles; planing and turning pages are
  new sounds from `tools/make_sounds.py`.
- Afternoons and evenings in the schedules are a little shorter outdoors for it.
- Tests: no two houses share a plan, every room and every indoor place can be reached from the
  front door, and a house shows smoke and light only when it should.

### Phase 2 M2.23 — A download a phone can manage `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Game data 767 MB -> about 160 MB; picture memory in the village
1,452 MB -> 138 MB (measured on desktop). Same scene, same sizes, doors and colliders.

- The owner's full-size GLBs moved, byte for byte, to `originals/` (outside the Godot project,
  never shipped). `tools/make_phone_models.py` makes the copies the game ships, under the same
  names: a subset of the original's own vertices (14k-70k triangles instead of 42k-547k) and
  its own photos at 512-2048 px.
- Model photos are imported GPU-compressed (ETC2 on Android); ground textures as lossy WebP.
  They were lossless and unpacked to full size in memory.
- No longer shipped: full-size plants (the village already used the light copies), four props
  that were the same file as a plant or rock model, two unused villager files.
- Tests: every model is at most 75k triangles and its photo is GPU-compressed.

### Phase 2 M2.22 — Everybody walks, waves and sits `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Three recorded movements from Ajian Motion (motion data, MIT; none
of its characters) on Haruki, Gen and Mio, at the owner's request.

- `tools/motions/bake_motions.py` puts the clips on the villagers' skeleton ->
  `data/motions.json` (55 KB); `NpcMotion` reads it, `NpcLife` blends it with the breathing,
  looking and talking that were there. The walk clip inside the models is no longer played.
- Walk: the steps go as fast as the body moves. Sit: down onto an edge or the ground and up
  again, feet where they stood. Wave: once when the player comes within 7 m of a villager who
  stands or sits and has met them. Gen now sits by the hearth in the evening.
- `tools/fix_villager_skin.py`: the auto-rig had tied the left hand and sleeve, and half of
  the right hand, to the thighs, so they stayed behind when an arm rose. Bone weights only;
  shape and texture are the same and `villager_walk.glb` is untouched. The other two bodies
  are rebuilt from the repaired one.

### Phase 2 M2.21 — 29 more models, and fish you can see `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Made for this game at the owner's request ("ปั้นมากกว่านี้"):
`tools/furniture/more.py`, `yard.py` -> `assets/meshes/home|yard|fishing/`. Trees and natural
rocks are still only the owner's. No new ground.

- 12 pieces for rooms (kotatsu, step chest, hibachi, go board, shamisen, daruma, lucky cat,
  kokeshi, sword stand, wall fan, mirror stand, kimono rack); some stand in other houses.
- 11 for outdoors (well, stone lantern, cart, barrels, scarecrow, shrine, parasol bench, carp
  streamers, deer scare, chopping block, crates): sold in the build panel, twelve placed in the
  village. The parasol bench is a seat, the stone lantern lights at night.
- Fishing shows the rod, line and float, and the caught fish held up at its size
  (`FishingGear`); eight fish swim near the bridge (`StreamFish`). `Sway` bends fish and
  streamers in a shader.
- Pieces may have `edge`: cloth around a table that nothing stands on.

### Phase 2 M2.20 — Houses you can enter, and one to furnish `NEEDS TESTING`

**NOT** ANDROID VERIFIED. The furniture and room models are new and made for this game at
the owner's request ("ปั้นโมเดลเองเลย"): `tools/furniture/` (Blender as a module, `run.sh`)
-> `assets/meshes/home/`. 14 pieces of 160-5,600 triangles and two rooms.

- `Homes` (`data/village/homes.json`): the eight houses have names (a plate by the door),
  people and furniture of their own. Nobody walks in on a sleeper, and a visitor is sent
  out when the owner comes home to bed.
- The eastern house is the player's. A bed, table, cushion and lamp are there from the
  first visit; the build button now furnishes the room indoors (`RoomPieces`, up to 40):
  flat floor, walls, a free doorway, small things on tables and chests, pictures on walls,
  mats under everything. Outdoor limits and goals count outdoor pieces only.
- Uses: sleep till morning, sit, cook at the irori, tea (once a day, a meal lasts 2 h
  longer), books (once a day, +4 to a skill), a lamp that lights at night.
- Comfort: each kind of furniture counts once; at 8, 16 and 24 a night in the own bed gives
  +2/+4/+6 to every skill. Three goals.
- Haruki and Mio can be asked over (comfort 8): they sit in the room, can be talked to,
  and say something about how it looks.
- Condition `comfort`, effect `sleep_home`, goal stat `comfort`. Interiors are brighter by day.

### Phase 2 M2.19 — Seasons and four small festivals `NEEDS TESTING`

**NOT** ANDROID VERIFIED. No new models, no new ground.

- `Seasons` (`data/seasons/seasons.json`): the first spring lasts until Haruki's story
  ends (its tasks need petals); summer comes two days later, then five days a season.
  Saves that already finished the story start the same way.
- `SeasonFx` recolours what is there through the plant and ground shaders, thins the
  grass in winter, and lays snow on roofs, props and stones by swapping each textured
  material for a one-pass twin (`snowed.gdshader`). Winter rain falls as snow.
- What can be gathered follows the season: petals, cherries, red leaves, firewood;
  chestnuts under the pines in autumn. Ayu bite in summer, masu in autumn and winter.
  Three seasonal dishes with effects of their own.
- The fourth day of each season is a festival, always dry: petals on the stream,
  lanterns on the stream, the full moon by the bridge, the year's last fire. Everyone
  comes; bring what the task says and talk to the host after 18:30 (`Seasons.celebrate`).
- Conditions `season`, `festival`, `festival_open`, `festival_ready`, weather `SNOW`;
  effect `celebrate`. The live talk is told the season and the next festival.

### Phase 2 M2.18 — Gen and Mio move back `NEEDS TESTING`

**NOT** ANDROID VERIFIED, and their live talk never tried against the real API.

- Gen (carpenter) and Mio (Gen's niece) walk in over the bridge once Haruki has had the
  first supper. Each has a day, dialogue, favourite dish, two tasks, two things to do
  together, a live-talk profile and a card in the journal.
- Who lives here is `data/villagers.json` (`Villagers`); a new villager is an entry there
  plus files of the same id. Village building, the live talk and gifts read it.
- They talk to each other: `Chatter` + `data/village_talk.json`, 18 exchanges, overheard
  within 9 m, one a day per place. Haruki talks about them and they about Haruki.
- The village meal: three dishes, all four at the hearth, one scene with three speakers
  (a dialogue line may be `{who, text}`).
- One plan at a time across all villagers; `can_do` is now `plan:<villager>`. The live
  talk lists only tasks the speaker gave.
- Notices sit below the task on screen instead of over it.

### Phase 2 M2.18a — Two more villagers' bodies `NEEDS TESTING`

**NOT** ANDROID VERIFIED. Bodies only.

- The owner had no more villager models and asked for them to be made. `villager_uncle.glb`
  and `villager_girl.glb` are the owner's own villager reshaped and repainted
  (`tools/villagers/run.sh`), not built from primitives: same skeleton and walk clip,
  36k triangles each instead of 109k.
- `NpcPrototype.model` chooses the body.

### Phase 2 M2.17 — Doing things together `NEEDS TESTING`

**NOT** ANDROID VERIFIED, and the live part never tried against the real API.

- Haruki can be asked along, or ask: fishing, cooking, the view at the bridge, a stroll.
  Haruki walks there and waits; catching a fish, cooking or just being there together
  counts. Closeness grows by one a day at most, each thing once a day. Fish bite sooner
  in company. Works without a key too ("ไปทำอะไรด้วยกันไหม").
- In the live talk the model may name one activity (`proposal`) from a fixed list. The
  game checks that it is possible now and shows a button; only the player's tap starts
  it, through the authored conversation. The errand of the day, the rod and tasting a
  dish can come up the same way. Haruki knows afterwards what was done together, or that
  nobody came.
- `Together` autoload, `data/activities/haruki.json`, condition `can_do`, effect `plan`.
  Story events, bedtime and rain win over a plan.
- Fixed: after any conversation, messages stayed at the very top and covered the buttons.

### Phase 2 M2.16 — The koi's name, and how the story ends `NEEDS TESTING`

**NOT** ANDROID VERIFIED.

- **The old koi.** After it was caught, let go and told about, Haruki spends the mornings
  on the bridge looking for it. Two handfuls of rice bring it up (rings on the water; there
  is no fish model), and the player types its name. The name is used in talks, the journal
  and the live talk. From then on rice can be thrown from the bridge once a day: fish bite
  sooner that day.
- **The last night.** From closeness 14, after the bag: petals on the stream with Haruki,
  who remembers what really happened, then asks what the player will do. Three answers,
  three endings, each with its own page (`data/journal/endings.json`), and play goes on.
- A dialogue node can `ask` for a name; `{koi}` in any text stands for it. Names keep
  letters and digits only, 14 at most, as they also reach the live talk's prompt.
- Starting a talk turns the view so the villager's face is above the panel.
- Fixed: after a time skip a villager whose place is on the bridge stood in the stream bed
  (places may give a `floor`).

### Phase 2 M2.15 — The bag behind the door `NEEDS TESTING`

Haruki's next chapter, from closeness 8, after the dinner. **NOT** ANDROID VERIFIED.

- Three ways, by what the player said at the dinner. *Stay*: fill the bag with things of
  the village. *Go*: pack food, and Haruki is really gone the whole next day, back by the
  bridge before dark with stories. *Together*: meet at dawn and cross the bridge.
- Each ends with a present to place (lantern, sakura sapling, bench), new lines later on,
  a page in the journal and a goal. It can be put off and asked about again.
- `StoryState`: condition `trip`, effects `trip`, `give_piece`, `move_to`; the trip is
  saved. `NpcSchedule` events now take any story condition (`when`). `WorldEvents.scene_moved`
  lets a talk go on at another place.
- The live talk knows how the chapter ended.

### Phase 2 M2.14 — Live talk with Haruki `NEEDS TESTING`

DIALOGUE_DESIGN.md Level 3, first slice. Not ANDROID VERIFIED, and **not yet tried
against the real API** (no key in the build container): tested against a mock provider
and a local server that speaks the same streaming format.

- "คุยอะไรก็ได้ (พิมพ์เอง)" in Haruki's menu opens `TalkPanel`: type anything, the
  answer is written out as it arrives. It sits at the bottom, and at the top while
  typing. Stop, leave, or go on at any time.
- `src/ai/`: `LlmProvider` (the seam), `AnthropicProvider` (raw HTTPS + SSE, polled, one
  retry), `MockProvider` (tests), `AiConfig`, `DialogueContext`, `PromptBuilder`,
  `ReplyCheck`. `LiveTalk` (autoload) only coordinates. Settings and rules are in
  `data/ai/config.json`, Haruki's character in `data/npc_profiles/haruki.json`, both
  versioned.
- Haruki knows the time, weather, where they are, how close you are, what happened
  between you, open errands and what you placed; remembers short notes about the player
  (16) and the recent talk (32 lines), both in the save.
- The model picks words, one of 7 moods, whether a talk was meaningful, and a note.
  Everything is checked. The game decides: at most +1 closeness a day, from the third
  exchange. It cannot give items, start quests or move the story.
- No net, bad key, no credit, busy, cut off or refused: an authored line and a short
  reason. The authored story needs no key.
- Key: entered by the phone's owner (pause menu, or the talk itself), kept in
  `user://ai.cfg` in the app's private folder, never in the repo, APK, saves or logs. The
  file is scrambled, not truly secure against someone holding the phone. **A public
  release needs a server of our own** (`endpoint` in the config), never a shipped key.
- Default model Claude Opus 5.6, Sonnet 5.6 and Haiku 5.5 selectable; refusal fallback on
  for the first two. An estimate of the money spent is shown.
- Android: `INTERNET` permission on.

### Phase 2 M2.13 — Do as you like: placing, planting, gathering, selling, mixing `NEEDS TESTING`

Only the owner's models. **NOT** ANDROID VERIFIED.

- **NEW `Village`** (autoload) + `data/village/pieces.json`: coins, a store and up to 60
  placed pieces of 17 kinds. State and rules only; saved, and old saves start with 60 coins.
- **NEW `Builder` / `BuildPanel`**: build mode. Walk about with a ghost of the piece, turn
  it, size it, put it down, move it, take it back at no cost. Low and tall fences join up.
- **NEW `PlacedPieces`**: draws them and says why something does not fit (water, houses, on
  something solid, where Haruki walks or stands). The navmesh follows, and a piece that
  would cut Haruki off is refused. Grass under a piece hides while it stands.
- Pieces do things: benches to rest on, a hearth to cook at, lanterns that light at night, a
  rack that dries raw fish, signs to write on, baskets to sell at, plants that grow over
  days and give something daily.
- **NEW `ForageSpot`**: the village's trees, flowers and rocks give something once a day.
- Selling: the village baskets buy anything in the bag. Three fish prices raised.
- Hearth: "ลองผสมเอง" takes any one to three ingredients. Three hidden recipes; any other mix
  is a stew with a surprise effect.
- Six goals and two talks with Haruki about what the player has built.
- **NEW `tools/make_mid_props.py`** → `assets/meshes/props/mid`: lighter meshes of the same
  props (4-14k triangles instead of 42-547k), shown in the original's own material.

### Phase 2 M2.12 — One look, and systems that feed each other `NEEDS TESTING`

No new models. **NOT** ANDROID VERIFIED.

- **`UiKit`**: one palette (indigo cloth, white thread, blossom pink, moss), one theme and
  two bundled Thai fonts for every screen: Trirong and Anuphan, both SIL OFL 1.1, licences
  beside them in `assets/fonts` and in the APK. `StitchedPanel` draws the hem.
- All screens restyled and in Thai: HUD, touch controls, conversation (lines type out; a
  tap finishes them), hearth, fishing, notebook, pause menu.
- **`WrapLabel`**: Godot 4.3 repeats the last letter when it wraps between two Thai words.
  This label works out the breaks itself. Use `UiKit.label(..., wrap = true)`.
- **NEW `Skills`** (`data/skills`): cooking, fishing and gathering, ten levels, three perks
  each. Levels widen the timing bar.
- **NEW `Meals`**: a dish can be eaten instead of given away. Every recipe has its own
  `effect`; one at a time, longer for a better dish.
- **NEW `Goals`** (`data/goals/goals.json`): eighteen aims with rewards, read from the
  systems that own the facts. The notebook button counts the ones waiting.

### Phase 2 M2.11 — Fishing, and the notebook `NEEDS TESTING`

No new models: no rod or fish is drawn. **NOT** ANDROID VERIFIED.

- **NEW `Fishing`** (autoload) + `data/fish/*.json`: Haruki lends a rod after the first
  quest; aim at the water anywhere along the stream (`FishSpot`, an invisible volume only
  the interaction ray sees). Wait, strike, then two to four timed taps. Three fish keep
  different hours; the longest of each is remembered. Rings on the water come from the
  stream shader. New `plop` and `splash` sounds.
- **The old koi**: a rare catch for a practised angler at dawn or in mist, always let go;
  Haruki knows it from childhood.
- Three recipes, each learnt by catching its fish; Haruki has words for all of them.
- **Notebook**: the bag gained tabs for memories (`data/journal/memories.json`), fish and
  dishes, and how close Haruki and the player are.

### Phase 2 M2.10 — Signs of life, and "Dinner by the stream" `NEEDS TESTING`

No new models. **NOT** ANDROID VERIFIED.

- **Wind**: `foliage.gdshader` + `Foliage` move the owner's grass, flowers, cherry trees
  and pines; stronger with the weather, and low plants part around the player.
- **Falling petals** (`Petals`): the petal is a loose piece of the owner's flower model
  (`tools/make_petal.py`). Three emitters follow the nearest cherry trees; one on LOW.
- **`NpcLife`** (skeleton modifier): Haruki breathes, shifts weight, looks at whoever is
  near, gestures while talking, eases in and out of walking, and **sits** by the stream
  and on the porch edge. Poses are in code on the owner's own skeleton.
- **`villager_walk_fixed.glb`**: a copy of the owner's villager with repaired bone weights
  (`tools/fix_villager_skin.py`); the auto-rig had tied the trousers to the hands. The
  original is untouched, and left out of the APK.
- Haruki says a few words when the player comes near (`say` in the schedule).
- The hearth glows in the evening. Less haze, slightly more colour and contrast.
- **NEW chapter "มื้อเย็นริมลำธาร"** (`river_dinner`, affinity 3): an invitation, any two
  home-cooked dishes, dinner by the stream (under the eaves in the rain), two answers
  Haruki remembers, and new greetings afterwards. Schedule `events`, quest needs with
  `dish`, condition `minute_between`, effect `linger_until`.

### Phase 2 M2.9 — Haruki's day, and sound `NEEDS TESTING`

No new models. **NOT** ANDROID VERIFIED; nobody has listened to the sounds yet.

- **NEW `NpcSchedule`** + `data/schedules/haruki.json`: yard at dawn, drying rack, north
  lane, stream, hearth, bridge, porch, then home to sleep (22:30-05:40). Rain sends
  Haruki under the eaves. Derived from the clock, so nothing is saved; after resting or
  loading Haruki is already in place. `NpcRoaming` walks it.
- Dialogue condition `doing`; greetings match the place. The quest tracker says where
  Haruki is.
- **House A's porch and steps are solid** (invisible collision over the drawn ones).
  The hearth moved 0.7 m to keep the steps clear.
- **NEW sound**: `Sound` (autoload), `Ambience` (wind, rain, crickets, birds, the stream
  from its nearest point; muffled indoors), `Footsteps` (earth/wood, player and Haruki),
  cooking, pickup, door and button sounds. "Sound volume" in the pause menu.
- Every sound is synthesised by `tools/make_sounds.py`: no samples, no licences.

### Phase 2 M2.8 — Cooking, gifts, bag `NEEDS TESTING`

No new models: the owner's clay pot in the central yard is the hearth.
**NOT** ANDROID VERIFIED.

- **NEW `Cooking`** (autoload) + `data/recipes/*.json` (GAME_SYSTEMS.md §7): four
  dishes, three timed taps each, five quality tiers, practice helps a little, never a
  total failure. Two recipes open as Haruki gets closer.
- **Gifts**: hand Haruki a dish once a day; quality and favourites raise affinity.
- **Supplies**: racks and storehouses give a small shared ration every day.
- **Bag** panel (button on phones, I/Tab on desktop). Items carry `quality`; old
  saves load unchanged. Items have a Thai `label`.
- `ModalPanel`: one shared frame for the conversation, cooking and bag panels.
- NOT done: eating (there is no energy/hunger yet), selling.

### Phase 2 M2.7 — Sky, evenings, daily errands, resting `NEEDS TESTING`

No new models. **NOT** ANDROID VERIFIED.

- **Sky** (`sky.gdshader`, `SkyDome`): gradient, drifting clouds, sun/moon, stars,
  driven by the existing LightingProfile and weather. Replaces the flat colour.
- **NightLamps**: up to 4 warm lights (2 on LOW) follow the lanterns nearest the
  player after dark; no shadows.
- **Daily errands**: after the supper quest Haruki asks for one thing a day (three
  errands in turn; an accepted one never expires). Affinity 2 and 4 open Haruki's
  own stories. New item `firewood`, taken from the firewood racks.
- **Benches**: sit and let time pass until the next morning/afternoon/evening/night.
- **Fixed**: Haruki could walk into a lamp post and stay there for good; posts are now
  on the navigation map and the roaming brain gives up a blocked walk.
- **Fixed**: sheds, pots, fences and trees that stood inside or through houses are
  moved out (`_push_off_houses`); the west fence no longer crosses House F.

### Phase 2 M2.6 — Talking to Haruki + the first quest `NEEDS TESTING`

Authored Thai conversations (DIALOGUE_DESIGN.md §9 Level 1: no network, no AI) and
one small quest. No new models. **NOT** ANDROID VERIFIED.

- **NEW `StoryState`** (autoload): flags, affinity, quest progress; the only place
  that evaluates authored conditions and applies authored effects. Saved.
- **NEW `DialogueManager`** (autoload) + **`DialogueBox`** (UI): text in
  `data/dialogue/<npc>.json`; lines vary by time of day, weather, quest state and
  whether you already met or talked today. Large touch choices, tap to go on.
- **Quest `haruki_supper`** (`data/quests/`): dried fish x2 + rice x1 -> egg x2. The
  items come from props already in the village (`SearchSpot` on the drying racks and
  storehouses, offered only while needed).
- **Input lock** (`GameInput.set_gameplay_locked`) while talking; touch widgets drop
  a finger held when they are hidden.
- **The game now continues from its save at start.** It autosaved before but never
  loaded on a phone (F9 only). A saved position off the ground falls back to spawn.
- **Fixed**: HUD crosshair, prompt and messages sat in the top-left corner instead
  of centred; interactables with nothing to offer no longer show a button.
- Thai uses the phone's system font (no font file is bundled); word-break data is
  now exported so lines wrap between words.

### Phase 2 M2.5.3 — Dense village, about a tenth of the triangles `NEEDS TESTING`

Owner feedback on M2.5.2: far too bare. Filled in with code-placed copies of the
owner's existing GLBs only (no new models, no primitives, same ground size).
**NOT** ANDROID VERIFIED.

- **NEW `tools/make_lite_veg.py`**: decimated copies of the owner's own plant and
  rock GLBs, coloured from their original photos (`veg/lite` for mass planting,
  `veg/mid` for hand-placed plants). The grass clump was 336k triangles, the
  reason dense grass was impossible; the lite one is ~400. Originals untouched.
- **Ground cover** (`_ground_cover`): meadow grass in two layers, flower drifts
  and field stones over all open ground, clear of houses, lanes, props and the
  stream; the amount follows the graphics preset. **Trees**: a belt inside the
  ground edge plus groves between the houses. Ground photo zones shifted from
  dead leaves/dry soil toward grass.
- **Cost**: spawn view 45.0M -> under 5M triangles per frame on MEDIUM. Houses and
  the biggest props cast shadows through a decimated stand-in, phones use one shadow split
  instead of four, and import LODs take over sooner (`lod_px`).

### Phase 2 M2.5.2 — Back to 3D; sunken props, repeating ground, grass bases `NEEDS TESTING`

The 2D pixel pivot (`4571be8`) is reverted at the owner's direction; the 3D
village is the game again. The Android CI fix (`926c944`) is kept. No model, tree,
rock or sprite was added: only the owner's existing GLBs/textures are used, and
the ground is the same ~86×80 m size. **NOT** ANDROID VERIFIED.

- **Sunken props**: the stream ran across the level pads of two houses (which
  dammed it) and the bridge, benches, lamps, cherries and rocks were placed in the
  channel. The stream now skirts south of the houses as one open, narrower channel
  carved after the pads; ground off the stream can no longer dip below the water
  (`TerrainField.MIN_GROUND`); the bridge stands on both banks at path level with
  a collider that follows its deck; bank rocks lie at the waterline. `_prop` moves
  anything aimed into the channel onto the bank, and stream exclusions now cover
  the whole channel instead of just its control points.
- **Terrain grid** 2.5 m → 1 m: 2.5 m did not divide the bounds, so the collider
  sat 0.5 m off the visible ground.
- **Repeating ground**: the eight ground photos are not tileable and are ~1.8:1.
  `terrain_splat.gdshader` now samples them as randomly placed/rotated hex patches
  that never reach a photo edge (no seams, no repeat grid, correct aspect), and
  the textures import with mipmaps. Heavier per pixel than before — frame rate on
  the phone needs checking.
- **Plant bases**: `PropKit.BASE` holds each plant GLB's measured base; the grey
  soil disc under the grass clump and the slab under the small cherry are buried,
  and low ground cover leans with the slope. Shared by `_prop` and `GlbScatter`.
- **Tests**: `_test_village_grounding` guards all of the above.

### Phase 2 M2.5.1-fix — NPC forward-axis / facing correction `NEEDS TESTING`

The NPC visibly walked backwards and turned its back to the player on TALK: the
visual model's forward axis was opposite the character/navigation forward. Fixed
at the model-container level; the GLB, navigation, movement direction and
pathfinding are all unchanged. **NOT** ANDROID VERIFIED.

- **Inspected the GLB** (offscreen renders of the raw model, no rotation): the
  character's FRONT (face/chest) is on **+Z**, its back on −Z — i.e. the model
  already faces +Z, the same forward the movement yaw produces.
- **Root cause**: `NpcPrototype` applied a bogus `facing_offset = PI` to the
  CharacterBody3D yaw, rotating the whole body 180° so the (+Z-facing) model
  pointed away from its heading and away from the player.
- **Fix (model-container level, not navigation)**: the GLB is now parented under a
  new **`ModelRoot`** node (`CharacterBody3D → ModelRoot → GLB`) that carries the
  visual forward correction — verified **0°** because the model faces +Z. The
  body/nav yaw is now plain `heading_yaw(dir) = atan2(dir.x, dir.z)` (forward =
  +Z) for both walking and LookAt, with **no** offset. `facing_offset` is
  removed; a `model_yaw_deg` export (default 0) lives on `ModelRoot` for any
  future model whose front differs. The NPC's initial placement yaw is now 0°
  (front toward the entrance) instead of an arbitrary 200°.
- **Result**: the visible front now points along the movement direction in every
  direction (N/S/E/W/diagonal) — no backward/sideways walk, no skating — and on
  TALK the NPC turns its FRONT toward the player from any approach side. The
  Casual_Walk animation now reads as walking forward. Navigation, collision,
  pathfinding, destination selection, grounding, the state machine and talk
  behaviour are all unchanged. The GLB itself is untouched.
- **Tests** 264 → 267: `_test_npc_prototype` now asserts the `ModelRoot`
  container + `model_yaw_deg == 0` + `model_forward()` aligns with the heading for
  N/S/E/W/diagonal.
- Validation: static 107 · headless import/boot clean · 267/267 · runtime facing
  sim (roam + TALK from 4 sides). **NOT** ANDROID VERIFIED.

### Phase 2 M2.5.1 — NPC autonomous roaming + rest + safe navigation `NEEDS TESTING`

Make the NPC a believable villager: it wanders safe village spaces, pauses/rests,
and stops to talk — never walking through houses or into the stream. Uses the
existing NPC + scene; no models/environment changed; existing player/camera/
interaction/entry-exit/weather/lighting/terrain/vegetation untouched. No dialogue
AI/API. **NOT** ANDROID VERIFIED.

- **NEW `src/npc/npc_navigation.gd` (`NpcNavigation`)** — a reusable village
  navigation service (supports future NPCs). Builds ONE `NavigationRegion3D` with
  a terrain-conforming grid navmesh whose walkable area EXCLUDES the stream, every
  house footprint (its level pad — so **no walkable surface is created inside a
  building**; the real doorways stay physically reachable by the player), the
  play-area edge, and every solid prop (its `PropCollision` box footprint,
  rotation-aware, padded by the agent radius). Region-agnostic (terrain/stream/
  pads/blockers/anchors are passed in). Exposes `is_walkable()` + a
  `random_destination()` that seeds from safe anchors with jitter (varied routes).
- **NEW `src/npc/npc_roaming.gd` (`NpcRoaming`)** — the thin, replaceable decision
  brain: IDLE → ROAMING → arrive → short idle (3–10 s) or a longer rest (15–40 s,
  ~28%) → next destination; gentle glances while resting; paces via a countdown
  timer (no per-frame nav rebuilds/raycasts — Android-cheap). Talking pauses it;
  it resumes only after a brief idle post-conversation (never walks off instantly).
- **`NpcPrototype` extended** into the NPC body + movement: a `NavigationAgent3D`
  drives it along the path, easing speed near the target and stopping cleanly;
  `move_and_slide` keeps it grounded on the terrain (never floats/sinks) and is
  the physics safety net against clipping any wall/rock; smooth yaw toward heading
  or the player; IDLE↔WALK animation from the existing `Casual_Walk` clip. New
  state machine `State {IDLE, ROAMING, RESTING, TALKING, + reserved WORKING…
  SPECIAL_EVENT}` and API: `go_to`, `halt`, `begin_talk`/`end_talk`,
  `look_at_player`, `reached_destination`/`talk_started`/`talk_ended` signals.
- **Talk priority**: interacting calls `begin_talk` — instantly stops movement,
  cancels the roaming destination, holds in place and faces the player;
  `end_talk` returns to IDLE (a future dialogue system calls it; with none, it
  auto-ends after `talk_hold_seconds`). The NPC cannot wander off mid-conversation
  (`go_to` is ignored while TALKING).
- **`hero_village`** builds the navigation after the environment and places the
  one NPC with the roaming brain; gathers solid-prop blockers from their
  `PropCollision` bodies. Nothing else re-arranged.
- **Tests** 254 → 264: `_test_npc_navigation` (navmesh built; NPC yard walkable;
  House A interior / stream / far-edge NOT walkable; `random_destination` always
  walkable; staged NPC has a nav agent + roaming brain) + NPC nav-agent check.
  A separate headless behaviour sim confirmed: moves along paths (no teleport,
  max step 0.68 m), grounded (0.015 m offset), 0 house/stream intrusions, and 0 m
  drift when talking begins.
- Validation: static 107 · headless import/boot clean · 264/264 · behaviour sim
  PASS. **NOT** ANDROID VERIFIED.

### Phase 2 M2.5 — First NPC prototype (import + integration only) `NEEDS TESTING`

Import & integrate the first high-fidelity NPC (owner-provided Meshy character)
UNMODIFIED. No dialogue AI/API yet — only the scene + hooks the future systems
plug into. All existing architecture, terrain, vegetation, textures, weather,
lighting, player movement and building entry/exit are untouched. **NOT** ANDROID
VERIFIED.

- **Inspected** the GLB(s): base `villager.glb` = 1 mesh, 29,521 tris, full PBR
  (4 × 2048²), **no skeleton / no animation**, ~1.9 m. The biped zip = the SAME
  character rigged: `villager_walk.glb` = 1 skinned mesh, 26,769 tris,
  **Skeleton3D (24 bones)** + a **`Casual_Walk`** animation, albedo 2048², feet
  at origin, **1.7 m** (Running/Walking anim GLBs also in the zip, not imported).
  Both imported to `assets/npc/`; recorded in `ASSET_LICENSES.md`. Mobile-suitable.
- **NEW `src/npc/npc_prototype.gd` (`NpcPrototype`, CharacterBody3D)** — wraps the
  rigged model unmodified: instances the GLB (real 24-bone skeleton + walk
  animation), adds a simple upright **CapsuleShape3D** body collider (the render
  mesh is never a collider), grounds the feet at y=0 (no scaling — model is
  1.7 m), and exposes the API the future systems drive: `State` {IDLE, WALK,
  TALK} + `set_state`, `look_at_player`/`clear_look` (yaw-smooth LookAtPlayer),
  `has_animation`, and `schedule`/`relationship` stubs. IDLE stands in the model's
  (natural) bind pose since the model ships no idle clip; WALK plays `Casual_Walk`.
- **NEW `src/npc/npc_interactable.gd` (`NpcInteractable`)** — the standard
  `Interactable` contract: a **TALK** verb + "Talk to <name>" prompt; `interact`
  turns the NPC to the player and emits `talked` (the seam the future dialogue
  system connects to — no dialogue logic yet).
- **NEW `src/npc/npc_prototype.tscn`** placed **once** in `hero_village`
  (`_place_npc`) in the central yard beside House A, off the main path (not
  blocking any entrance), grounded on the terrain, with a small vegetation
  exclusion. Environment not rearranged.
- **Tests** 244 → 254: `_test_npc_prototype` asserts the rigged GLB has a
  bones-bearing skeleton + an animation, the scene shows the imported mesh with a
  capsule collider (render mesh never a collider), a TALK Interactable,
  `has_animation()`, feet at y=0, and exactly one NPC staged in the village.
- Validation: static 104 · headless import/boot clean · 254/254 · Android export
  config valid; NPC placement + rig/animation confirmed via offscreen renders
  (idle, front, mid-walk deformation, in-context). **NOT** ANDROID VERIFIED.

### Phase 2 M2.4-D.4 — Art-directed re-stage + 8-texture ground `NEEDS TESTING`

Full visual re-stage of `hero_village` against the owner's *Japanese Village
Scene Guide* (used as a composition reference, not copied). Only the owner's
supplied assets; no procedural/primitive vegetation, bushes, trees, grass or
rocks (guarded by `_test_only_glb_vegetation`). Houses A–H, interiors, entry,
player/collision, save/load, Time/Weather/Lighting untouched. **NOT** ANDROID
VERIFIED.

- **NEW 8-texture ground** — imported the eight owner ground textures to
  `assets/textures/terrain/grd_*.png`; **NEW
  `src/world/shaders/terrain_splat.gdshader`** blends them by per-vertex zone
  weights. `TerrainBuilder` now bakes those weights into `ARRAY_COLOR` +
  `ARRAY_CUSTOM0` from a caller `weight_fn`, and `hero_village._zone_weights`
  derives natural zones (grass default, gravel paths, wet river/moist banks,
  cultivated garden soil, worn dry yards, forest-edge leaf litter, path-edge
  rock) with value-noise so boundaries melt (no square patches / checkerboard).
- **Paths are the gravel zone now**, not grey slabs: `_build_lanes` only
  registers exclusions along the lane centrelines (`LANES`); the old
  `visual_box_mat` path tiles and the grey `STONE_PAVING` props were removed.
  Path-edge rocks edge the routes irregularly.
- **Composition re-stage** (`_place_vegetation`): large sakura used generously as
  asymmetric landmarks (entrance foreground pair, both riverbanks, manor, and a
  background pair); small sakura in varied yard/garden clusters; a **background
  silhouette of large pines** massed behind the houses; **small pines** (the pine
  GLB at reduced scale, `_small_pines`) in loose 2–4 clusters filling
  midground/background gaps; river rocks grouped along the stream with heavier
  concentrations at the bridge approaches; flowers in small clusters (not a
  field); short-grass tufts sparse-to-medium (GlbScatter MultiMesh, tight LOD +
  fade — no pop-in) with the ground texture showing through. Clear
  foreground/midground/background depth; walking routes kept clear via
  exclusions.
- **Tests** 242 → 244: terrain test now asserts the 8-texture splat
  `ShaderMaterial` (all 8 params bound) and the baked `COLOR`+`CUSTOM0` zone
  weights; veg regression still forbids `SphereMesh`/primitive-mesh MultiMesh.
- Validation: static 98 · headless import/boot clean · 244/244 · export config
  valid; composition checked against the guide via six offscreen renders
  (entrance, bridge, village-center, riverbank, top-down, back-view). **NOT**
  ANDROID VERIFIED.

### Phase 2 M2.4-D.3 — Small local ground (remove the terrain island) `NEEDS TESTING`

Owner direction: the large raised island/platform was wrong and consumed the
scene. Remove it completely and return to a SMALL, localized ground that covers
only the playable village, with open empty space / sky beyond — the village
should feel like a small local area inside a much larger unseen world, NOT a
floating island. Keep houses A–H, collisions, interiors, the stream, bridge,
paths and all supplied GLB vegetation/rocks/grass/flowers. **NOT** ANDROID
VERIFIED.

- **Terrain reverted to a compact patch** (`terrain_field.gd`): removed the
  floating-island cliff/drop (`ISLAND_*`) AND the older rising edge hills. The
  height is now just a gentle, low, near-flat roll (with the carved stream + the
  level house pads unchanged), so it never reads as a raised platform. Exposes
  `play_radius()` (compact walkable radius) instead of the island radii.
- **Bounds pulled in tight** (`hero_village.gd`): terrain now spans only ~86×80 m
  around the houses + stream (the stream still flows off the east edge into the
  unseen world); beyond the mesh is open sky. No island, no cliff, no
  surrounding plane, no distant terrain, no mountains, no background silhouette
  tier — nothing is generated to fill the empty surrounding space.
- **`_play_boundary()`** (renamed from `_island_barrier`): a ring of invisible
  collision panels at the ground edge keeps the player in the local area (so
  nobody walks off into the open sky). No visible geometry.
- **Vegetation kept LOCAL**: the GPU-instanced forest no longer rings a big
  island — pines + grass are confined inside the play radius (a light framing
  ring of pines + grass tufts across the patch), and every hand-scattered
  flower/rock is clamped inside the patch too. Still only the seven supplied GLBs
  (`GlbScatter` MultiMesh instances the real meshes); no procedural/primitive
  trees, bushes, grass or rocks anywhere (guarded by `_test_only_glb_vegetation`).
- Validation: static 100 · headless import/boot clean · 242/242 · export config
  valid; confirmed via offscreen aerial + entrance + edge + village renders (a
  small flat village ground with open space beyond, no island). **NOT** ANDROID
  VERIFIED.

### Phase 2 M2.4-D.2 — Big forested FLOATING SKY-ISLAND `NEEDS TESTING`

Owner direction: make it a floating sky-town — ground only around the village —
then bigger and taller, densely filled with trees + grass, pretty and still
mobile-playable. Only the seven supplied vegetation GLBs; no new primitives.
**NOT** ANDROID VERIFIED.

- **Floating island terrain** (`terrain_field.gd`): the surrounding rising hills
  are gone. Past a flat core the ground now falls away in a tall cliff into open
  sky (`ISLAND_CORE`/`ISLAND_EDGE`/`ISLAND_DROP`), so the village reads as a
  large, tall plateau floating in the sky (the horizon is sky, not distant
  terrain). Building pads, the carved stream and the heightmap collider are
  unchanged inside the core, so houses stay grounded and the stream still reads.
- **Bigger world** (`hero_village.gd`): terrain bounds widened to the island
  (~270 m across) with the village hand-placed in the centre and a forested ring
  out to the rim. The old primitive-silhouette BACKGROUND house tier was removed
  (a distant backdrop would float in the void).
- **NEW `glb_scatter.gd` (`GlbScatter`)** — mobile-scale forest/meadow via
  **chunked MultiMesh GPU-instancing of the real GLB meshes**: one shared
  imported mesh + material per species, instanced into per-tile
  MultiMeshInstance3D chunks, each with a `visibility_range` so distant chunks
  stop drawing. Grounded on `GroundSampler`, skips the exclusion list + an inner
  village keep-out + an outer radius (so nothing spills onto the cliff/void).
  This is how a phone draws a large dense-looking woodland with the very
  high-poly Meshy trees (grass ≈79k / pine ≈117k tris each) — it is NOT a
  primitive placeholder, it instances the supplied GLB itself.
- **Forest + meadow** (`_place_vegetation`): a pine woodland rings the village
  out to the rim (with light sakura for colour), and grass tufts cover the whole
  island top with a tight LOD (the heavy clumps render only near the player; the
  grass-textured terrain greens everything between). Six framing pines at the
  village edge keep trunk collision; the mass forest is decorative.
- **`_island_barrier()`**: a ring of invisible collision panels on the cliff
  shoulder keeps the player on the plateau (a natural island edge, not a
  mid-field wall).
- **Mobile budget**: because the GLBs are extremely high-poly, the forest/grass
  are tuned with tight visibility ranges (grass ~26 m, pines ~78 m) so only near
  chunks draw — a literal 500 m of dense high-poly forest is not phone-feasible,
  so distance culling + the terrain texture carry the far look.
- **Regression test updated**: `_test_only_glb_vegetation` now allows MultiMesh
  **only** when it instances an imported GLB mesh (never a `PrimitiveMesh`), and
  asserts the GPU-instanced forest is present; still asserts zero `SphereMesh`.
- Validation: static 103 · headless import/boot clean · 242/242 · export config
  valid; confirmed via offscreen aerial + forest + entrance + village renders.
  **NOT** ANDROID VERIFIED.

### Phase 2 M2.4-D.1 — Lusher countryside ground cover `NEEDS TESTING`

Owner feedback: add much more grass and rocks for a natural, beautiful
countryside — with the detailed ground kept AROUND the village (the outer
terrain can stay plain). Still only the seven supplied vegetation/rock GLBs; no
new primitives. `hero_village.gd` only. **NOT** ANDROID VERIFIED.

- **NEW `_scatter_field()` + `_in_excl()`** helpers: fill a village-bounded rect
  with jittered, terrain-grounded, LOD-faded GLB copies, automatically skipping
  any that land on a house, lane, the stream, or a placed prop.
- **ZONE-GROUND** added to `_place_vegetation()`: three grass-clump fields
  (~120 tufts) covering the reachable village floor (densest in the foreground
  the player first sees), a sparse flower sprinkle, three field-stone scatters
  (river + path rocks, ~34) plus three larger box-collided river-boulder
  spreads. All bounded to the village core, so the surrounding terrain stays
  bare as requested.
- Grass base sunk to y=-0.12 so the GLB's soil base disc reads as ground, not a
  saucer. Tight LOD (grass ~40 m, small stones ~60–70 m) keeps the extra density
  cheap on mobile (shared instances + import LODs).
- Validation: static 99 · headless import/boot clean · 241/241 · export config
  valid; density confirmed via offscreen entrance / elevated / ground-level
  renders. **NOT** ANDROID VERIFIED.

### Phase 2 M2.4-D — Vegetation rebuild: real GLBs only, no primitives `NEEDS TESTING`

Device review of the M2.4-C dressing pass showed the vegetation still read as
randomly scattered and still contained ugly procedural/primitive greenery and
rocks. This pass **removes ALL procedural/primitive vegetation and rocks** from
`hero_village` and re-stages the region using **only seven owner-supplied
vegetation/rock GLBs**, placed intentionally. Houses A–H, terrain, stream,
paths, collisions, interiors and every gameplay system are untouched.
**NOT** ANDROID VERIFIED.

- **REMOVED (procedural/primitive placeholders), from `hero_village.gd`:**
  - the whole `VegetationField` MultiMesh usage — the tiled `grass_blade` lawn,
    the shoreline `reed`/`shrub` fields, and the foreground `fern`/`flower`/
    `rock`/`shrub` scatter (`_build_vegetation`, `_veg` deleted);
  - every `BlockoutUtil.add_tree` — the sphere-blob "framing / hillside / forest
    edge / distant" primitive trees;
  - `_build_shoreline` + `_bank_rock` — the flattened `SphereMesh` bank rocks and
    their wet/dry stone materials;
  - the old `PropKit.PINE_TREE` / `ROCK_CLUSTER` / `FLOWER_SHRUB` (previous-batch
    prop GLBs) usages for trees/rocks/blossoms.
  (`VegetationField`, `BlockoutUtil.add_tree`, and the old prop consts remain in
  the codebase — they are still used by `blockout_town` and the unit tests — but
  `hero_village` no longer calls any of them.)
- **NEW assets** `assets/meshes/veg/{sakura_large,sakura_small,pine,grass_clump,
  flowers,river_rocks,path_rocks}.glb` (2K PBR + import LODs), each identified by
  offscreen render. Named in `PropKit` as `SAKURA_LARGE/SAKURA_SMALL/PINE/
  GRASS_CLUMP/FLOWERS/RIVER_ROCKS/PATH_ROCKS`. Recorded in `ASSET_LICENSES.md`.
- **NEW `hero_village.gd` — `_place_vegetation()`** stages the seven GLBs as an
  intentional composition (houses → yards → paths → stream → bridge → vegetation
  framing), all grounded via the terrain:
  - **Sakura** large as landmark cherries (entrance, both stream banks, manor
    forecourt) + small cherries as yard/forecourt accents;
  - **Pine** as flank framing + a mid-distance forest-edge ring (18, LOD-faded),
    leaving the entrance/foreground open; the far horizon stays the cheap
    BACKGROUND house silhouettes + rising terrain;
  - **Grass clumps** and **flowers** as *selective* small clusters (`_cluster`
    helper — a few jittered copies) along paths, in the fenced gardens, on the
    stream banks and by the bench — never a uniform field (the broad lawn is the
    textured terrain itself);
  - **River rocks** lining the stream banks and **path rocks** edging the lanes.
- **Collision**: `post` (trunk) collision on trees, simple `box` on the larger
  river-rock spreads; grass, flowers and flagstones are decorative (none).
  Big vegetation fades with a `visibility_range` LOD; import LODs keep distant
  copies cheap.
- **Tests** 224 → 241: new `_test_only_glb_vegetation` boots `hero_village` and
  asserts **zero `SphereMesh`** (old blob trees / bank rocks) and **zero
  `MultiMeshInstance3D`** (old vegetation fields) in the region, that all seven
  veg GLBs import with real meshes, and that many imported GLB instances are
  actually staged. Guards the "primitive placeholder / random scatter"
  regression.
- **Validation**: static 99 · headless import/boot clean · 241/241 · export
  config valid. Composition confirmed via six offscreen first-person viewpoints
  (entrance, bridge, east garden, manor, elevated overview, west lane). **NOT**
  ANDROID VERIFIED — awaiting the on-device APK test.

### Phase 2 M2.4-C.2 — Village dressing pass (16 GLB props)

Turns the terrain/stream scene into a lived-in village with 16 owner-provided
dressing GLBs, staged by area. Houses A–H + all gameplay/terrain/stream/
vegetation systems untouched. **NOT** ANDROID VERIFIED.

- **NEW assets** `assets/meshes/props/prop01..16.glb` (2K PBR + import LODs):
  bridge, tall fence, firewood rack, baskets, planter, farm tools, drying rack,
  storage shed, lantern, low fence, signpost, stone paving, bench, pine tree,
  rock cluster, flower shrub. Each identified by inspection/render (dimensions,
  orientation, pivot, material). Recorded in `ASSET_LICENSES.md`.
- **NEW `godot/src/world/prop_kit.gd`** (`PropKit`) — instances a prop from the
  shared resource cache (no mesh/material duplication), centres it on XZ and
  lifts its base to local y=0 (so it drops straight onto the terrain), preserves
  the imported PBR material, and adds SIMPLE collision only on request
  (box/deck/post) + optional visibility-range LOD (trees).
- **`hero_village.gd` — `_place_props()`** stages every prop into intentional
  AREAS (not uniform scatter), each grounded via `GroundSampler`/terrain:
  entrance (signpost, lamp posts, framing pines, blossoms); stream/bridge (the
  arched **bridge** replaces the stepping stones at the crossing, benches, rock
  clusters, lanterns, shore blossoms); residential lanes + gardens (contiguous
  fences, planters, flower shrubs, firewood racks, drying racks, storage sheds,
  baskets, farm tools, lamp posts, signposts, stone paving); manor forecourt;
  and a near forest-edge ring of real **pine trees** (LOD-faded) blending into
  the cheap distant blockout conifers. Lanterns hang from wooden **lamp posts**
  (never floating); fence runs are contiguous (panels stepped by their width).
  The old primitive dressing (box firewood/lantern/pots) + stepping stones are
  removed.
- **Collision**: simple boxes only where needed (walkable bridge deck; solid
  sheds/racks/benches/fences/rocks/tree trunks); decorative props (tools,
  baskets, flowers, paving) have none — no annoying invisible walls. Larger
  props register a vegetation exclusion so grass doesn't grow through them.
- **Performance**: props are shared instances (one PackedScene per asset); pine
  trees limited (~16) with distance LOD; distant mass stays cheap blockout.
- **Tests** 219 → **224/224** (`_test_props`: base grounded to y=0, box
  collision present, decorative props collision-free, shared source, footprint
  scaling).
- No dedicated sakura-tree asset was in the set — the pink flower shrub is used
  for blossom accents. Uploaded Unity `.terrainlayer`/`.asset` files remain
  reference-only (no pixels); the dust sprite is still unused.

### Phase 2 M2.4-C.1 — Device fixes: white ground, stream, terrain edges, background

Iteration on M2.4-C after the Android test. Gameplay systems + houses untouched.
**NOT** ANDROID VERIFIED.

- **ROOT CAUSE of the "white / light-cyan ground": the terrain mesh triangles
  were wound backwards**, so the ground was **back-face culled** — the player was
  seeing the sky *through* the invisible terrain, not a white material. Fixed the
  triangle winding in `TerrainBuilder` (front face now points up). Added a
  headless guard (`_test_terrain`) that computes the triangle's geometric normal
  and fails if it isn't front-face-up — this would have caught the bug.
- **Textured ground** (owner-provided grass/soil PNG + normal map) via a
  world-planar-UV `StandardMaterial3D` (UVs baked into the mesh — **not**
  triplanar, which failed to sample on the renderer). Vertex colours demoted to a
  near-white multiplier (wet/dry/slope tint) so they can never wash the ground to
  white. Mipmaps enabled to avoid distance shimmer.
- **Stream reads as a real channel**: channel depth 0.85→**1.35 m**, water
  surface −0.30→**−0.55 m**, steeper banks, and an **irregular (asymmetric)
  water boundary** — water now sits in a carved depression contrasting the green
  banks instead of a flat sheet on flat ground. Stepping stones deepened to reach
  the new bed.
- **No hard terrain edges / no white background void**: terrain enlarged
  (150×122 → **260×220 m**) and the forest-edge rise extended into higher distant
  hills, plus a **distant forest-silhouette ring** (~40 big conifers on the
  surrounding hills). The horizon now reads as forested hills, hiding the mesh
  boundary and filling the background.
- **NEW textures** `assets/textures/terrain/ground_grass.png` (+ `_normal`),
  `assets/textures/fx/dust_motes.png` (owner-provided; dust saved for a later
  ambience pass, not yet used). Recorded in `ASSET_LICENSES.md`. Uploaded Unity
  `.terrainlayer`/`.asset` files are reference-only (no pixels) — not usable.
- **Tests** 214 → **219/219** (terrain now also guards: front-face-up winding,
  textured ground, heightmap collider, shading normals up).
- **Unchanged**: House A–H (still only re-grounded), entry/exit + interiors,
  compound wall collisions, player/camera/interaction/save, M2.1–M2.3,
  weather/lighting, chunked vegetation, Android export + CI.

### Phase 2 M2.4-C — Hero village terrain, stream & paths

Turns the flat-field hero village into a believable rural mountain-village
environment: gentle terrain, a carved curved stream, and a natural path network.
The 8 approved houses (A–H), their entry/exit system, interiors, and compound
wall collisions are UNCHANGED (only re-grounded onto level pads). M2.1–M2.3,
weather/lighting, player, save, CI are untouched. **NOT** ANDROID VERIFIED.

- **NEW `godot/src/world/terrain_field.gd`** (`TerrainField`) — deterministic
  height field: gentle rolling undulation (small in the core, rising to
  forest-edge hills), **level building pads** under every house (so A–H stay
  grounded — no tilt/sink/float), and a **carved stream channel** along a curve.
  Pure/headless-testable.
- **`godot/src/world/ground_sampler.gd`** — added an optional height provider
  (the documented terrain seam). The region installs
  `GroundSampler.set_height_provider(terrain.height_at)`, so the EXISTING chunked
  vegetation grounds on the terrain with no other change; cleared on unload, so
  the flat blockout default (and headless tests) are unaffected.
- **NEW `godot/src/world/terrain_builder.gd`** (`TerrainBuilder`) — builds the
  terrain from the field: one vertex-coloured `ArrayMesh` (soil/grass/wet/bank
  variation by height, slope + stream proximity — no flat single colour) plus a
  matching `HeightMapShape3D` collider sampled from the SAME grid (player can't
  fall through or float). Cheap: one mesh + one heightmap body.
- **NEW `godot/src/world/shaders/stream_water.gdshader`** — mobile water
  (MOBILE_ART_DIRECTION §13): scrolling procedural ripple normals for gentle
  movement + sun sparkle, fresnel-driven transparency, no planar reflection / SSR
  / textures.
- **`hero_village.gd` — M2.4-C staging**: builds the terrain first (pads from the
  real house footprints), grounds every house / prop / tree / background house /
  path stone onto it; a **curved stream** (varying-width water ribbon at
  WATER_Y) threaded through the open foreground with **bank rocks** (wet + dry),
  **shoreline reeds/wet-grass/shrubs**, and **stepping stones** across the
  crossing (simple collision); a curved **path network** (entrance → crossing →
  houses → manor, with branches) conforming to the terrain; and vegetation
  **exclusions** for the water channel, stepping stones, rocks, paths + houses.
  Old flat ground box + visual mound boxes removed.
- **`material_library.gd`** — added `terrain` (vertex-coloured), `wet_stone`,
  `river_rock`, `reed`, `damp_soil`.
- **Tests** — `_test_terrain` (deterministic height, level pads, stream channel
  below water + banks, GroundSampler provider round-trip) + grounding assertions
  in `_test_glb_houses` (every house sits exactly on its pad; provider active
  while loaded, cleared on unload). Suite 204 → **214/214**.
- **Preserved**: House A–H assets/transforms (only y re-grounded), entry/exit +
  interiors, compound wall collisions, player/camera/interaction/save,
  TimeManager/WeatherManager/WeatherFX/RegionLightingController/GraphicsManager,
  the chunked vegetation + its exclusions, Android export + CI.

### Phase 2 M2.4-B — Device fixes: all houses enterable, no wall-clipping, human scale, grass continuity

Four device-reported issues fixed. House A/B assets and M2.1–M2.3 untouched.
**NOT** ANDROID VERIFIED.

- **Every house (A–H) enterable.** The village is now exactly 8 real GLB houses
  (2 hero + 6 village: House 3 ×3, House 7 ×2, House 4 manor ×1), and ALL 8 wire
  a `LocationEntryPoint` at their real doorway through the existing entry system.
- **No walk-through.** The compound collider now sits at each model's real wall
  lines (measured x_min/x_max/z_back/z_front), full wall height, wall thickness
  raised to 0.4 m, with only the doorway gap open (filled by the invisible entry
  trigger). Back + both sides + two front pieces = ≥5 simple boxes per house;
  the render mesh is never a collider.
- **Human scale.** Village widths are now chosen from **door height** (validated
  against a 1.75 m reference so a person matches the doorway), not a blind
  6–10 m: House 3 ≈ **9.0 m** (2-storey farmhouse), House 4 ≈ **13.0 m** (manor/
  hall landmark), House 7 ≈ **12.5 m** (2-storey minka). Uniform scale only — no
  stretch. GLB_PROFILES widths updated (House 4 10→13, House 7 8.5→12.5).
- **Grass pop-in fixed.** `VegetationField.scatter_tiled` replaces the single
  large grass field with a grid of independent chunk tiles, each with its own
  visibility-range measured to that tile and a large (60%) fade margin so
  neighbouring tiles' fade bands overlap. Near tiles stay solid; only distant
  tiles fade, gradually — the cover no longer vanishes on the sides while
  walking. Deterministic, grounded, exclusion-masked as before.
- **Tests** `_test_glb_houses` (8 houses, all enterable, ≥5-box compound
  collider, render-mesh-never-collided) + `_test_grass_chunked` (multiple tiles,
  overlapping fade margins). Suite 197 → **204/204**.

### Phase 2 M2.4-B — Three real GLB village houses replace the primitive kit

The reachable village is now **real imported architecture**, not greybox. Three
owner-provided high-quality Japanese rural house GLBs (**House 3** two-storey
gabled farmhouse, **House 4** large low manor/hall, **House 7** two-storey minka
+ side wing) replace the procedural C–F kit houses in the reachable village.
House A/B and M2.1–M2.3 are untouched. **NOT** ANDROID VERIFIED.

- **NEW assets** `village_house3.glb`, `village_house4.glb`, `village_house7.glb`
  (glTF 2.0; 2048² base_color + metallic_roughness + normal, extracted on
  import; ~266k / ~230k / ~281k tris) + `.import` files. Recorded in
  `ASSET_LICENSES.md`. GLBs used unmodified.
- **Normalised, grounded, collidable.** Each model is measured and **uniformly**
  scaled to a believable width (House 3 ≈ 9.0 m, House 4 ≈ 10.0 m, House 7 ≈
  8.5 m), base grounded at y=0, 2K PBR preserved (VRAM compression + mipmaps +
  import LODs). No non-uniform stretch.
- **One builder for all real houses.** `hero_village._hero_house` generalised to
  `_glb_house`, driven by `GLB_PROFILES` (now 5 entries: A, B, 3, 4, 7). Per
  house the real doorway + wall lines were **measured off offscreen orthographic
  renders** and mapped into node space via `HeroAsset.aabb_and_scale`, giving an
  **invisible entry trigger at the real doorway** (House 3 stepped central door;
  House 4 genkan on −x; House 7 main-block veranda door) + a **simple compound of
  invisible box colliders** (back + 2 sides + 2 front pieces around a clear
  doorway gap). Render mesh never used as collision. Verified with a debug
  overlay render (entry trigger green, collider red) against each facade.
- **Staging.** 2 hero + 7 village GLB instances (House 4 as a set-back northern
  landmark; House 3 ×3 and House 7 ×3 around the hero pair) at varied rotation /
  spacing / setback; **5 enterable** (A, B, House 4, one House 3, one House 7),
  the rest solid but collidable. Verified with a top-down + eye-level +
  isometric render (no overlaps; grounded).
- **Background** stays the cheap `JapaneseHouseKit` primitive silhouettes on the
  far mounds (unreachable, LOD, no collision) — kept intentionally cheap for the
  Mobile renderer rather than instancing high-poly GLBs into the distance.
- **Tests** `_test_hero_houses` → `_test_glb_houses`: asserts 9 real GLB houses,
  each with a compound box collider + render-mesh-never-collided, exactly 5
  enterable with one invisible entry each. Suite 157 → **197/197**.

### Phase 2 M2.4-B — Playable hero houses + modular village architecture system

Upgrades the two-hero-house staging into a **fully playable, varied village**:
House A/B become **enterable** via the existing building entry system, and a
**reusable modular Japanese house kit** produces visually distinct archetypes
(C/D/E/F) across three fidelity tiers. M2.1 layout, M2.2 lighting, M2.3 weather,
and all gameplay systems are untouched. **NOT** ANDROID VERIFIED — visual
success is judged only by the owner's device test.

- **Playable A/B (Phase 1).** `hero_village.gd` makes each hero house enterable
  through the EXISTING entry contract (`LocationEntryPoint` → `WorldEvents` →
  `world_root._on_enter_location` → separate interior scene at offset, return
  position saved for exit).
- **Door-alignment fix (device-reported).** The first attempt placed a visible
  wood door slab on the AABB **+z** face — but these Meshy houses have deep eaves
  and a recessed veranda, so the AABB front is ~1.5 m proud of the real door and
  the slab floated in front of the facade. Fixed by DERIVING the entrance from
  the ACTUAL MESH: the houses were rendered to orthographic elevations offscreen
  (xvfb + opengl3), the real wall/door lines measured in raw-mesh space, and
  mapped into node space via a new `HeroAsset.aabb_and_scale`
  (`node = (raw − aabb.position) · scale`). Per house `HERO_PROFILES` now drives
  (a) an **invisible entry trigger AT the real doorway** (no visible slab), and
  (b) a **simple compound of invisible box colliders** (back + two sides + two
  front pieces flanking a clear doorway gap) inset to the true wall line, so the
  deep-eave veranda is walkable and the player reaches the actual door. Verified
  with a debug overlay render: House A trigger on the central genkan opening;
  House B trigger on the main-block double-door (offset left of the +x side
  wing). The render mesh is never used as collision. Final look is a
  **device-test item**.
- **NEW `godot/src/world/locations/house_interior_wood.{gd,tscn}`** — a shared
  warm-wood interior (floor/walls/ceiling/beams/furniture) with a deterministic
  `PlayerSpawn` just inside and a `LocationExitPoint` on the door. Carries
  `lighting_category = residential` (M2.2). Used by A, B, and enterable kit
  houses — no parallel entry system invented.
- **NEW `godot/src/world/japanese_house_kit.gd`** (`JapaneseHouseKit`) — a
  grid-friendly **modular kit**: a `Spec` of controlled parameters (width,
  depth, wall height, roof type gable/hipped/shallow, roof height, eave
  overhang, wall/roof material, foundation, engawa, porch, side extension,
  window count) drives `build()`, which assembles stone plinth, corner posts,
  clad walls with a doorway gap + lintel, framed windows, a **PrismMesh gable /
  hipped / shallow roof with deep eaves**, optional engawa deck / porch hood /
  side wing, an enterable-or-solid front door, and **ONE simple box collider**
  (never per-wall, never a render mesh). Archetype presets **HOUSE C** (compact
  hipped), **HOUSE D** (long engawa, shallow roof), **HOUSE E** (tall thatched
  gable), **HOUSE F** (large gable + side wing) — SAME art direction, DIFFERENT
  architecture, not rescaled copies. `background_house()` is the cheapest tier:
  a single clad volume + roof, **no collision**, **visibility-range LOD**.
- **`godot/src/world/material_library.gd`** — added kit surfaces
  `roof_tile`, `roof_thatch`, `cedar_aged`, `timber_light`, `deck_wood`,
  `glass_dark` (shared/tuned, texture-free, reused across all houses).
- **`hero_village.gd` rewritten** into a composed **mountain village**: 2 hero +
  10 modular reachable houses (6 enterable, 6 optional/solid) on curved stone
  lanes with a branch, varied setbacks/facing/clusters; ~21 **background** kit
  houses on raised mounds (rear ridge + flank hills); selective dressing
  (firewood, stone lanterns, a fence run, flower pots, a water bucket — not prop
  spam); denser trees incl. a rear conifer ridge; gardens near the lanes.
  Vegetation exclusions carve every reachable house + lane + dressing.
- **Fidelity hierarchy (LOD):** HERO (Meshy, 2K PBR, import LODs) > VILLAGE
  (kit, moderate primitives, box collision) > BACKGROUND (minimal geometry, no
  collision, visibility-range fade). Materials shared across tiers for batching.
- **Tests** `tests/headless_test.gd` +16 checks (`_test_house_kit`): archetype
  variation, simple box collision, exactly-one wired entry on enterable houses,
  no entry on optional houses, collision-free LOD background tier, interior
  spawn/exit round-trip. Suite 128 → **144/144**.

- **NEW assets** `godot/assets/meshes/houses/house_a.glb`, `house_b.glb`
  (Phase-1 hero, unchanged; see below).

### Phase 2 M2.4 — Hero architecture: original Meshy Japanese houses + staged hero village

First real high-fidelity asset integration. Two **original GLB houses** (owner-
created with Meshy AI, 2K PBR) imported and staged in a small composed hero
area for on-device visual review. M2.1 layout, M2.2 lighting, M2.3 weather, and
all gameplay systems are untouched. **NOT** ANDROID VERIFIED — visual success
is judged only by the owner's device test.

- **NEW assets** `godot/assets/meshes/houses/house_a.glb`, `house_b.glb`
  (glTF 2.0; 2048² base_color + metallic_roughness + normal; tangents + UV0;
  ~407k / ~443k tris) + Godot `.import` files + extracted sibling textures.
  Original owner-created (Meshy AI); recorded in `ASSET_LICENSES.md`.
- **NEW `godot/src/world/hero_asset.gd`** (`HeroAsset`) — loads an imported
  house GLB and returns a reusable node: measures the mesh AABB, **scales to a
  target real-world width**, **lifts the base to y=0** (Meshy meshes are
  centre-origin, so they'd otherwise sink), and adds a **simple box
  StaticBody** collider (never the ~0.4M-tri mesh). Preserves the 2K PBR
  materials; import generates LODs. Writes no environment/lights.
- **NEW `godot/src/world/regions/hero_village.{gd,tscn}`** — a staged hero
  scene: both houses at **irregular positions/rotations** (not side-by-side)
  on stone foundations, a **curving stone path** leading between them, framing
  trees, foreground ferns/flowers/rocks/shrub, a broad grass lawn carved by
  exclusions (houses + path kept clear), and a low background mound for depth.
  Carries `lighting_category = residential` so M2.2 lighting applies.
- **`godot/src/world/world_root.gd`** — `START_REGION` points at
  `hero_village.tscn` for this visual test; **`blockout_town.tscn` is preserved**
  and restored by switching the constant back.
- **NEW `ASSET_LICENSES.md`** — provenance/license manifest (policy expanded per
  owner: original/owner-created/AI/CC0/licensed allowed; ripped/unclear not).

Untouched: player movement, camera, interaction, save/load, entry/exit,
TimeManager, WeatherManager, WeatherFX, RegionLightingController, GraphicsManager,
Android export config, CI workflow.

Validated: `tools/run_validation.sh` → static 86/86, headless import clean,
headless boot clean (both houses instantiate + ground + collide in the real
scene), headless suite 128/128, Android export config valid. NOT ANDROID
VERIFIED — the high-fidelity look requires the on-device test.

### Phase 2 M2.4 — RESTART: Japanese Rural Village Visual Foundation (vegetation rebuilt)

The M2.4-B/B.1 vegetation was **rejected on device** (floating triangular
spikes, instances floating above ground, possible water placement, still
greybox). M2.4 vegetation was **rebuilt from scratch** — M2.1/M2.2/M2.3 and
player/camera/interaction/save/entry-exit are untouched. **Not** ANDROID
VERIFIED; the next APK is judged by "does vegetation look grounded and does
this start to look like a beautiful Japanese rural village?"

- **NEW `godot/src/world/ground_sampler.gd`** (`GroundSampler`) — the single
  source of ground height. Vegetation Y is derived from `height_at(x,z)` (flat
  blockout → y=0; the seam for a heightmap/raycast backend), never a hardcoded
  Y. Pure/deterministic (headless-testable); `raycast_height()` provided for
  the terrain phase.
- **Rebuilt `vegetation_kit.gd`** — all meshes **base-anchored** (contact point
  at local y=0) so nothing floats/sinks; centre-origin spheres report a
  `ground_offset`. Grass is a curved, tapered, double-sided low-poly **tuft**
  (not a spike); ferns arched; flowers carry stem/bloom **vertex colours**;
  shrub/rock low spheres.
- **Rebuilt `vegetation_field.gd`** — grounded placement (`compute_transforms`,
  pure), deterministic jittered grid, `Rect2` exclusion (water/road/building/
  doorway) applied to PLACEMENT, per-instance colour + scale + rotation
  variation (MultiMesh `use_colors`), density from `GraphicsManager.vegetation`,
  and `visibility_range` LOD scaled by `view_distance` (`lod_scale`) so ULTRA
  shows vegetation farther than HIGH/MED.
- **`blockout_util.add_tree`** — trunk (collidable, base-anchored) + rounded
  canopy of overlapping foliage blobs, 3 silhouette variants, varied scale;
  canopy blobs LOD-culled. No placeholder cubes.
- **`material_library.gd`** — vegetation keys now accept per-instance/per-vertex
  colour (`vertex_color_use_as_albedo`); added `flower_vcol`.
- **`blockout_town._build_vegetation`** — composed ecological zones: a broad
  village lawn (carved by exclusions into the gaps), forest transition, stream
  banks, pond edges, park, small gardens, path edges, and bathhouse surroundings
  with varied framing trees. Roads/doorways/water kept clear.
- **`godot/tests/headless_test.gd`** — rebuilt vegetation suite: grounding (base
  species rest at ground; offset species rest on surface), exclusion (nothing
  placed in a zone; removes some, keeps rest), determinism, density scaling, LOD
  tiering LOW<HIGH<ULTRA, and vegetation material colour flags. Placement is
  verified via the pure `compute_transforms` (never MultiMesh read-back).

Validated: `tools/run_validation.sh` → static 83/83, headless import clean,
headless boot clean, headless suite **128/128**, Android export config valid.
NOT ANDROID VERIFIED — grounded look and rural-village feel need the device test.

### Phase 2 M2.4-B.1 — Vegetation device fixes (grass silhouette + water exclusion)

Two device-visible fixes from the M2.4-B Android test. Not yet re-accepted on
device. Architecture (MultiMesh, determinism, density/LOD, MaterialLibrary)
unchanged; M2.2 lighting / M2.3 weather / movement / save / entry-exit /
interaction untouched.

- **Grass silhouette:** `VegetationKit` grass mesh replaced from a single
  triangular spike to a **low-poly tuft** of 5 angled tapered blades built with
  `SurfaceTool` (double-sided, ~20 tris) so it reads as a grass clump, not a
  marker. Still texture-free, still one shared instanced mesh, no shader/wind.
- **Water/road/building exclusion:** vegetation placement is now **deterministic
  exclusion-masked** — `VegetationField.compute_transforms()` (extracted, pure)
  drops any candidate whose XZ falls in an exclusion `Rect2`; `scatter()` builds
  the MultiMesh from it. `blockout_town._vegetation_exclusions()` supplies the
  zones: river + pond surfaces, the paved street corridor, all building
  footprints (+ doorway aprons), the bathhouse footprint, and the freestanding
  door. Vegetation still grows on natural banks beside water — the placement
  itself is excluded, nothing is merely hidden.
- **`godot/tests/headless_test.gd`** — exclusion + placement now verified via
  `compute_transforms` (a MultiMesh's transforms do not read back reliably
  headless); added checks: no instance inside an exclusion zone, exclusion
  removes some placements, determinism holds with exclusions, grass is a custom
  tuft ArrayMesh with multiple blades. Density/LOD/material checks retained via
  reliable node/resource properties.

Validated: `tools/run_validation.sh` → static 82/82, headless import clean,
headless boot clean, headless suite **122/122**, Android export config valid.
NOT ANDROID VERIFIED — grass silhouette and water exclusion need the next
on-device visual test.

### Phase 2 M2.4-B — Vegetation (instanced, composition-driven)

Second step of the M2.4 art pass (`godot/M2.4_ART_DESIGN.md`). Adds composed
vegetation — used as **composition** (framing water/paths/buildings, the
village↔forest transition, depth, "stop and look" corners), **not** blanket
greening. GPU-instanced, deterministic, LOD-culled, density-gated. **Not**
ANDROID VERIFIED. No terrain/hero-buildings/lights/interiors (later M2.4).

- **NEW `godot/src/world/vegetation_kit.gd`** (`VegetationKit`) — cached,
  shared, low-poly, **texture-free** species meshes (grass blade, fern, shrub,
  flower, rock) as cheap primitives; owns mesh data only.
- **NEW `godot/src/world/vegetation_field.gd`** (`VegetationField`) — builds a
  `MultiMeshInstance3D` over a zone with **deterministic jittered-grid**
  placement (seeded — between uniform and random), density from
  `GraphicsManager.vegetation` (`target_count`), a shared M2.4-A material, and
  `visibility_range` LOD with a soft fade. No collision, no wind, reads
  GraphicsManager only.
- **`godot/src/world/material_library.gd`** — added vegetation material keys
  (grass_blade, fern, shrub, flower_warm, flower_pale, rock, moss).
- **`godot/src/world/blockout_util.gd`** — `add_tree` now takes a scale and
  gives the canopy a `visibility_range` LOD (trunk keeps its collision).
- **`godot/src/world/regions/blockout_town.gd`** — `_build_vegetation()`
  places composed fields: forest understory (village↔forest transition),
  river banks and pond surround (frame water), the park (inviting blooms),
  a west green approach, small path-framing clusters clear of the street and
  doorways, and a few varied trees framing the bathhouse hero. Forest-edge
  trees now vary in scale. The street corridor, doorways, spawn, entry/exit
  points, door, and pickups are all kept clear/unchanged.
- **`godot/tests/headless_test.gd`** — +vegetation suite (density scaling;
  shared species mesh; deterministic count + transform; LOD range set; shared
  material identity; LOW thins vs HIGH).

Untouched: M2.2 lighting, M2.3 weather, player movement, location entry/exit
contracts, save format, interaction systems, `project.godot`. No vegetation
collision, no wind, no dynamic lights.

Validated: `tools/run_validation.sh` → static 82/82, headless import clean,
headless boot clean, headless suite **115/115**, Android export config valid.
NOT ANDROID VERIFIED — whether the composition reads as real Japanese
countryside requires the on-device test.

### Phase 2 M2.4-A — Shared material library (texture-free)

First step of the M2.4 art pass (`godot/M2.4_ART_DESIGN.md`, added here).
Replaces per-primitive flat colors with a small, cohesive, **texture-free**
shared material library, tuned so M2.2 lighting reads each surface as a
material (wood matte, tile lightly sheened, water catching the sun) rather
than flat paint. **Materials-only** — no geometry, vegetation, terrain, or
hero buildings yet (M2.4-B+). `IMPLEMENTED · STATICALLY VALIDATED · HEADLESS
TESTED` — **not** ANDROID VERIFIED.

- **NEW `godot/src/world/material_library.gd`** (`MaterialLibrary`) — a static
  cache of named, shared, tuned `StandardMaterial3D`s (ground/grass/path/
  water/stone, wall tones, roofs, structural wood, foliage, interiors, a
  reserved metal) plus `tuned_color(color)` — a cached tuned material for
  arbitrary-colour props. No textures/normal/AO maps, no emission. Owns look
  data only; writes no environment/lights.
- **`godot/src/world/blockout_util.gd`** — colour `static_box`/`visual_box`
  now route through `MaterialLibrary.tuned_color` (so every existing primitive
  is shared + tuned with no call-site change); added `static_box_mat`/
  `visual_box_mat` taking an explicit shared material; `add_tree` uses named
  foliage/wood.
- **`godot/src/world/regions/blockout_town.gd`** — major surfaces switched to
  named materials (ground, street/path, house walls/roofs with per-building
  variety, bathhouse, park lawn, pond, river); geometry, spawn, entry points,
  door, and pickups unchanged. Interiors improve automatically via the tuned
  colour path (named interior materials are a later pass).
- **`godot/tests/headless_test.gd`** — +material suite (per-key sharing/
  identity; water glossier than ground; wood non-metallic; unknown-key safe
  fallback; `tuned_color` shares per colour, distinguishes colours, applies
  tuning).

Untouched (per M2.4-A constraints): M2.2 lighting, M2.3 weather, player
movement, location entry/exit contracts, save format, interaction systems.

Validated: `tools/run_validation.sh` → static 80/80, headless import clean,
headless boot clean, headless suite **105/105**, Android export config valid.
NOT ANDROID VERIFIED — whether the tuned materials + lighting make the
greybox beautiful requires the on-device test.

### Phase 2 M2.3 — Weather foundation

Implemented the peaceful, Android-first weather foundation per
`godot/M2.3_WEATHER_DESIGN.md`. Subset: `CLEAR` / `OVERCAST` / `LIGHT_RAIN` /
`MIST` (localized) + a `wind` scalar. **CLEAR preserves the M2.2 look
exactly.** No heavy global fog, no screen filters, no storm; heavy rain /
storm / global fog deferred. Deferred to later passes: lanterns/street/window/
practical lights, wet-material response, detailed vegetation-wind response,
advanced weather/audio. `IMPLEMENTED · STATICALLY VALIDATED · HEADLESS
TESTED` — **not** ANDROID VERIFIED.

- **NEW `godot/src/world/weather_types.gd`** (`WeatherTypes`) — typed `State`
  enum, a `LightMod` (lighting) and `FxSpec` (rain/mist/wetness) value object
  per state, `blend_mod()`, and a Clear-dominant weighted `roll()`. LightMod
  deltas are deliberately subtle (naturally diffused daylight, not a filter).
- **NEW `godot/src/autoload/weather_manager.gd`** (autoload, after
  `TimeManager`) — deterministic state machine: boots CLEAR, rolls on
  `day_started` from a seeded RNG, schedules at most one optional intra-day
  transition, emits `weather_changed`. Publishes DATA only (`current_state`,
  `current_wind`, `light_mod`, `fx_spec`); **never writes Environment,
  DirectionalLight3D, fog_density, or any GraphicsManager-owned property.**
  Savable `"weather"`.
- **NEW `godot/src/world/weather_fx.gd`** (`WeatherFX`, world_root child) —
  one player-following `CPUParticles3D` rain emitter + a few localized mist
  planes. Preset-gated (`allow_fx`: LOW/interiors → off) and interior-gated.
  No lights, no per-object rain, no global fog.
- **M2.2 integration hook (approved):** `WorldEvents.weather_changed`;
  `LightingProfile.apply_weather()` (subtle desaturate/darken/tint/fog-tint,
  **CLEAR = identity**) folded into `resolve()` as
  **base → category → weather → mystery → clamp** (weather args optional, so
  M2.2 callers are unchanged); `RegionLightingController` subscribes,
  crossfades between weather looks, and resyncs on load. The readability
  clamp stays last — weather never breaches the night/interior floors. No
  M2.2 keyframes, floors, category logic, or ownership changed.
- **`godot/src/world/world_root.gd`** — instantiates `WeatherFX`.
- **`godot/project.godot`** — registers the `WeatherManager` autoload.
- **`godot/tests/headless_test.gd`** — +weather suite (deterministic +
  Clear-dominant rolls; CLEAR identity; rain desaturates/darkens yet stays ≥
  readability floor day and night; `blend_mod`; FX gating; save/load +
  empty-save→CLEAR; controller applies weather but leaves `fog_density` and
  shadows untouched).
- **`GAME_SYSTEMS.md` §2 / `TECHNICAL_ROADMAP.md` Phase 2** — reconciled to
  record the M2.3 subset and the localized-mist / lighting-mod approach.
- **Save/load:** new savable `"weather"`; **backward compatible** — old saves
  without the key load as `CLEAR` (SaveManager loads only present keys).

Validated: `tools/run_validation.sh` → static 79/79, headless import clean,
headless boot clean, headless suite **96/96**, Android export config valid.
NOT ANDROID VERIFIED — atmosphere/comfort require the on-device test.

### Phase 2 M2.2 — Time-of-day + lighting system

Implemented the time-of-day and location lighting system per
`godot/M2.2_LIGHTING_DESIGN.md` (the canonical M2.2 reference, added in this
commit). Expresses the locked creative direction: a beautiful, peaceful
Japanese-village look that is readable and inviting by default — **not** a
"day = safe / night = horror" switch. **No weather (that's M2.3), no
particles, no new art/materials, no NPCs/cooking/dialogue, no save-format or
`project.godot` change.** `IMPLEMENTED · STATICALLY VALIDATED · HEADLESS
TESTED` — **not** ANDROID VERIFIED (beauty/atmosphere require the developer's
on-device test).

- **NEW `godot/src/world/lighting_profile.gd`** (`class_name LightingProfile`)
  — typed value object + pure resolution logic. A continuous time-of-day
  curve from a keyframe table (deep-night → dawn → morning → **midday** →
  late-afternoon → **evening/golden hero** → dusk → night) interpolated with
  midnight wraparound, so the day reads smoothly with no per-block switch. A
  separate warm **interior baseline** (its own higher readability floor,
  modulated subtly by the outside time). Restrained **category modifiers**
  (residential/commercial/natural/water/landmark/threshold/interior — tiny
  warmth + ≤4% ambient nudges, character not a color grade). A sparse local
  **mystery modifier** (small cool shift + ≤10% dim, never red/horror, never
  map-wide). Readability floors (`EXTERIOR_MIN_AMBIENT`/`INTERIOR_MIN_AMBIENT`)
  guarantee night is navigable and interiors are never dark.
- **NEW `godot/src/world/region_lighting_controller.gd`**
  (`class_name RegionLightingController`) — one controller for the whole
  game's single environment. Subscribes to `minute_passed`,
  `region_loaded`, `location_entered/exited`, `game_loaded`; resolves a
  profile for the current minute + context and writes **only** the mood
  properties (sun rotation/energy/color, ambient color/energy, background +
  fog tint). Event-driven, no `_process`. Reads each scene's optional
  `lighting_category` / `lighting_mystery` data tags.
- **`godot/src/world/world_root.gd`** — instantiates and wires the controller
  (passing the existing `_sun`, `_environment`, and the two loaders) before
  the first region loads. `_apply_graphics` still owns the GraphicsManager
  cost knobs (shadows/fog-density/glow/ssao/scale/msaa/view-distance); the
  two write **disjoint** properties, so LOW stays LOW.
- **Scene data tags** — `@export var lighting_category` added (data only, no
  geometry change): `blockout_town`=residential, `blockout_interior`
  (player home)=residential, `restaurant`/`shop`/`workshop`=commercial,
  `bathhouse`=landmark.
- **`godot/tests/headless_test.gd`** — +2 suites (profile invariants +
  controller). New checks assert: night ambient ≥ floor with a low non-zero
  sun; evening warmer than midday; continuity across a keyframe boundary;
  interior warmer/readable and independent of exterior; category nudges ≤10%
  and above floor; mystery dims slightly + cools (not red) + stays above
  floor; and the controller leaves **every** GraphicsManager-owned property
  untouched.
- **Save/load:** unchanged — lighting is derived from `TimeManager`
  (already saved) + context; no lighting state is persisted.

Validated: `tools/run_validation.sh` → static 75/75, headless import clean,
headless boot clean, headless suite **77/77**, Android export config valid.

### M2.0 — Canonical art-direction reconciliation (documentation only)

Corrected the canonical creative/visual direction after the M2.1 on-device
playtest. **Documentation only** — no gameplay code, no `project.godot`, no
`RegionLightingController`/`WeatherManager`, no assets, no save-format or
architecture change. M2.2/M2.3/M2.4 remain unimplemented and separate.

The primary identity is now stated explicitly: **a beautiful, peaceful
Japanese rural village the player genuinely wants to live in**, with nature
as a *primary character*. Canonical hierarchy — **PRIMARY:** Japanese rural
village + peaceful slow life + nature + beauty + exploration; **SECONDARY:**
relationships + daily activities + small discoveries + belonging;
**TERTIARY:** mystery + supernatural + occasional unease/horror (seasoning,
never the meal). The bathhouse is an architectural/visual reference only,
not a horror mandate. Exploration/adventure/mystery remain part of the
identity; the village must not become a pure life-sim, nor uniformly bright
or sterile — natural variation and beautiful shadows still matter.

- **DESIGN.md** — new §1.1 "Creative Hierarchy" (PRIMARY/SECONDARY/TERTIARY
  + nature-as-primary + bathhouse-as-architecture); §1 genre line reframes
  mystery/horror as a tertiary layer; §2 atmosphere lead now
  "peaceful, beautiful, natural, nostalgic, lived-in"; §5 adds the
  attach-to-the-village-first intent.
- **MOBILE_ART_DIRECTION.md** — §0 visual-goal sentence rewritten (village
  first, mystery as quiet undercurrent) and identity list reordered
  (nature/peace lead, horror demoted/softened); §3 visual identity
  reordered with Natural Beauty (primary character) + a new Peace/Slow Life
  block above Mystery (marked secondary); §16 adds canonical lighting
  readability + time-of-day rules (Morning/Day/Evening/Night all beautiful,
  evening = hero, night navigable, interiors warm/readable, mystery = local
  modifier); §26 adds the "lived-in interiors" recorded direction from the
  M2.1 playtest (art direction, not a prop-placement order).
- **ART_DIRECTION.md** — §1 reframes the safe/mystery "core contrast" as a
  spectrum with a dominant beautiful/peaceful default (not a two-mode
  switch); asset-check words now peaceful · natural · nostalgic · lived-in
  (mysterious secondary).
- **ARCHITECTURE.md** — §10 clarifies (prose only) that the
  `safe/mystery` location-category is a lighting-profile spectrum defaulting
  to the peaceful village look; category set expected to broaden at M2.2;
  the `RegionLightingController` mechanism and code symbols are unchanged.
- **MASTER_SESSION_HANDOFF.md** — §1 identity lead + §9 Phase-2 intent
  aligned to the hierarchy and the beauty/readability lighting rules; notes
  M2.1–M2.4 stay separate milestones.
- **TECHNICAL_ROADMAP.md** — Phase 2 deliverable adds the beauty+readability
  lighting priority and the M2.2/M2.3 separation; Phase 7 "Mystery" remains
  a later additive layer (unchanged).

### Phase 2 M2.1 — Blockout pass on the real MVP region

Expanded the grey-box town from a single-house test scene into the ten-item
MVP hub laid out by DESIGN.md §3 — still primitives-only (ART_DIRECTION.md
§6 step 1, MOBILE_ART_DIRECTION.md §57 "blockout first"). No new autoloads,
no signals, no save-format change, no `RegionLoader`/`LocationLoader` core
change, no lighting profiles (that's M2.2), no weather (M2.3), no
material/lighting pass (M2.4), no NPCs/cooking/quests/dialogue/inventory-UI.

- **`godot/src/world/blockout_util.gd`** — added `visual_box` (mesh-only,
  no collision, for roofs/water/leaves/street stripes — halves node cost
  vs. `static_box` where collision would be wasted, MOBILE_FIRST.md §6/§10)
  and `add_tree` (collidable trunk + visual canopy).
- **`godot/src/world/regions/blockout_town.gd`** — rebuilt as the MVP hub:
  residential street; player home, restaurant, shop, workshop (all
  enterable, each pointing at its own interior via the existing
  `LocationEntryPoint` pattern); a stepped-roof **bathhouse landmark**
  (hero building at the north end, larger footprint, taller, enterable);
  a **park** with a bench; a **pond** by the park; a **river** strip east
  of the buildings; a **forest edge** row of tree blockouts east of the
  river; two non-enterable NPC houses for street density; a narrow-walled
  **alley** between the workshop and one NPC house. Player spawn moved to
  the south end of the street. Phase-1 freestanding openable Door and two
  outdoor pickups preserved so existing interaction smoke tests still fire.
- **New interior scenes** (each a `.gd` + `.tscn` following the exact
  pattern of the existing `blockout_interior.gd`):
  `restaurant_interior`, `shop_interior`, `workshop_interior`,
  `bathhouse_interior`. Player home reuses the existing
  `blockout_interior.tscn` unchanged.

Validated: `tools/run_validation.sh` → static **73/73**, headless import
clean, headless boot clean, headless suite **42/42**, Android export config
valid. Phase 2 M2.2/M2.3/M2.4 remain not started; awaiting on-device
verification of M2.1 before continuing.

### Fix — Pause menu scroll on small screens + walking-stutter mitigation

On-device (real Android): game launches; touch move/look/interact, pickup,
pause, and graphics presets all work. Two issues fixed:

- **Pause menu unscrollable / content off-screen** → rebuilt
  `pause_menu.gd`: settings now live in a vertical **ScrollContainer**
  (touch-drag scrollable), with **Resume/Quit in a fixed bottom bar** that
  is always visible, all inset to the **safe area**. Labels ignore touches
  so a finger-drag over them scrolls, while sliders/dropdown/buttons keep
  consuming their own touches — so adjusting a slider never scrolls the
  menu, and the whole panel is reachable by swipe. No wheel/keyboard
  needed. Visual design preserved (same controls, same order).
- **Walking micro-stutter** → root-caused (not animation — there is no
  animation system): the FP camera is a child of the `CharacterBody3D`
  moved in `_physics_process` (60 Hz), and Godot 4.3 has no 3D physics
  interpolation, so on a 90/120 Hz phone the render frames beat against the
  60 Hz body motion. Smallest safe fix: cap `application/run/max_fps=60` so
  render aligns 1:1 with physics (also saves battery, MOBILE_FIRST §20/§21).
  Reversible; no gameplay/architecture change.

Validated headlessly (static 61 + import + boot + 42 tests + export config
all pass). No inventory / world-building added; Phase 2 stays BLOCKED.

### Diagnosed real-device install failure — root cause was DELIVERY, not the APK

- Symptom: phone shows "The file has a problem" when installing.
- Added a temporary CI diagnostic (aapt2 badging + apksigner verify) and
  read the real numbers. **The built APK is valid and installable:**
  apksigner verify exit 0, signed **v1+v2+v3** (RSA 2048, CN=Android Debug),
  `minSdk 21 / targetSdk 34 / compileSdk 34`, `native-code arm64-v8a`,
  zip OK, launcher activity exported. Nothing about the build is wrong.
- **Root cause:** GitHub *Actions artifacts* download as a **ZIP** wrapper,
  not the bare `.apk`; installing the zip (or a partial/corrupted
  extraction) is what triggers "The file has a problem."
- **Fix (delivery):** the workflow now also **publishes the `.apk` as a
  GitHub Release asset** (tag `phase1-debug`), which downloads as the raw
  `.apk` with no zip — a clean phone install path. Added a permanent
  **apksigner signature-verify gate** (fails the build if the APK isn't
  v1+v2 signed) and prints the APK **SHA-256** in the run summary + Release
  notes. Replaced the temporary verbose diagnostic with this lean gate.
  `permissions: contents: write` added for the Release. No game/architecture
  changes; export preset unchanged.

### ✅ Cloud build SUCCEEDED — APK produced

- GitHub Actions run #2 finished **`success`** and produced the artifact
  **`aletheia-phase1-debug-apk`** (24,071,337 bytes, ~24 MB, sha256
  `1cb6cb2b…`). The "GitHub repo → cloud build → APK artifact" goal is met.
- Still **not** `ANDROID VERIFIED`: the APK must be installed and pass the
  on-device A–T checklist (`godot/ANDROID_VERIFICATION.md`). Phase 2 remains
  BLOCKED.

### Fix — Android export blocked by missing ETC2/ASTC setting

- The first CI run got through SDK install, Godot, templates, keystore,
  editor settings, and import, then failed at export with Godot's
  unhelpful **empty** "configuration errors:" message. Root-caused locally
  (by stubbing a complete SDK so the export advanced past the SDK checks):
  Godot 4.3 **requires** `rendering/textures/vram_compression/import_etc2_astc`
  for Android export. Added `textures/vram_compression/import_etc2_astc=true`
  to `godot/project.godot` — a required build-config setting, not a gameplay
  change. With it, the headless export runs to completion (add → align →
  sign → verify → end) and produces a ~24 MB APK. Export preset unchanged.

### Android APK via cloud CI — GitHub Actions workflow (no PC required)

Solves "build the APK without a PC": GitHub's Linux runners can install the
Android SDK (they are not behind this container's egress block), so the APK
is built in the cloud and downloaded to the phone as an artifact.

- **Added** `.github/workflows/android-build.yml` — on `ubuntu-latest`:
  JDK 17 + Android SDK (`platform-tools`, `build-tools;34.0.0`,
  `platforms;android-34`) + Godot 4.3 headless + export templates + debug
  keystore; injects SDK path/keystore via `editor_settings-4.3.tres`;
  imports `godot/` headlessly; runs the **unchanged** `Android` preset;
  uploads `aletheia-phase1-debug.apk` as an artifact. Triggers:
  `workflow_dispatch` (phone-runnable) + push to the dev branch under
  `godot/**`.
- **Validated locally** (the parts not needing the real SDK): injecting the
  SDK path via `editor_settings-4.3.tres` makes the export advance past
  "SDK path required" to the apksigner/adb stage (proving the mechanism +
  filename + format); export from a **fresh checkout** (no `.godot`)
  self-imports and reaches the same point. Only the real SDK install (CI's
  job) remains unproven here.
- **Docs:** ANDROID_BUILD.md §0b (phone-only operation guide). Export config
  and game architecture unchanged.
- Still **not** an APK in this environment and **not** ANDROID VERIFIED —
  the APK is produced by the CI run; verification is the on-device A–T gate.
  Phase 2 remains BLOCKED.

### Android export path — configured & validated to the SDK boundary

Set up a reproducible Godot 4.3 Android debug export. **No APK was built
here** — the Android SDK cannot be installed in this container
(`dl.google.com` blocked by egress policy, HTTP 403), and that is reported,
not pretended.

- **Added** `godot/export_presets.cfg` (Android, arm64-v8a, non-gradle
  debug; offline — no permissions; immersive; Mobile renderer),
  `tools/make_debug_keystore.sh`, `tools/install_export_templates.sh`,
  `tools/validate_android_export.sh` (classifies export outcome), and wired
  the export-config check into `tools/run_validation.sh` (step 5).
- **Did in-container:** JDK 21 + debug keystore ✅ · Godot 4.3 export
  templates downloaded + installed ✅ · headless `--export-debug` **loads
  the preset and accepts the templates**, stopping only at *"A valid
  Android SDK path is required"* → classified **EXPORT CONFIG VALID**.
- **Docs:** `ANDROID_BUILD.md` (prereqs, SDK/keystore setup, build/install
  steps, container status, troubleshooting), `godot/ANDROID_VERIFICATION.md`
  (on-device checklist A–T), VALIDATION.md/README updated.
- **Phase 2 remains BLOCKED** until the A–T Android verification gate passes
  on a real device.

### Automated validation — `STATICALLY VALIDATED` + `HEADLESS TESTED`

Project is Android-first, developed without a desktop. Added an automated
validation ladder (VALIDATION.md defines the 5 levels: IMPLEMENTED →
STATICALLY VALIDATED → HEADLESS TESTED → RUNTIME TESTED → ANDROID VERIFIED).

- **Added** `tools/static_validate.py` (no-Godot static checks: paths,
  JSON, dead refs, Godot-3 API), `tools/run_validation.sh` (static +
  headless import + boot + logic tests), `tools/fetch_godot.sh` (grabs
  Godot 4.3 headless; binary git-ignored), `godot/tests/headless_test.gd` +
  `.tscn` (42-check logic suite), `VALIDATION.md`.
- **Ran** all gates with Godot 4.3.stable headless in-container:
  static **61/61**, headless import clean, main-scene boot clean, logic
  suite **42/42 PASS**.
- **Fixed** (found by the headless run): input actions were registered in
  `world_root` (main-scene only) → moved to the `GameInput` autoload so
  they exist for every scene; removes `InputMap action "…" doesn't exist`
  errors and fixes movement in non-main scenes.
- Status labels across README / test plans / AI_RULES updated to the ladder.
  RUNTIME TESTED and ANDROID VERIFIED remain `REQUIRES EXTERNAL DEVICE`.

### Phase 1b — Mobile Foundation (`IMPLEMENTED`, not yet `TESTED`/`VERIFIED`)

Folded the mobile-first foundation into Phase 1 (Android is the primary
platform). Keyboard/mouse gameplay preserved; smallest clean changes.
State legend: `IMPLEMENTED` = code exists + reviewed · `TESTED` = tried in
target env · `VERIFIED` = confirmed by its test. Everything below is
`IMPLEMENTED` only — authored without a running editor/device. Mobile
performance is `UNVERIFIED` until an Android run.

**Added (autoloads)**
- `GameInput` — input abstraction (MOBILE_FIRST.md §13): gameplay reads
  abstract actions; keyboard/mouse and touch both feed them.
- `Settings` — persisted (`user://settings.json`): graphics preset, look
  sensitivity X/Y, FOV, camera smoothing, head-bob strength, camera-shake
  strength (stored; no shake system yet), move sensitivity.
- `GraphicsManager` — LOW/MEDIUM/HIGH/ULTRA presets → shadows, shadow/view
  distance, fog, glow, SSAO, 3D resolution scale, MSAA.
- `AutosaveManager` — debounced autosave on location transitions, inventory
  changes, and a periodic interval (never every frame).
- `AppLifecycle` — pause/resume/focus-out/close → forced autosave
  (MOBILE_FIRST.md §22/§23).

**Added (UI)**
- `MobileHud` — touch layer: dynamic virtual joystick, look-drag area,
  contextual interact button (shows the action verb, appears only on a
  target), SPRINT/CROUCH/JUMP buttons, ☰ menu, safe-area inset, center kept
  clear.
- `VirtualJoystick`, `TouchLookArea`, `TouchActionButton` widgets.
- `PauseMenu` — pause + settings (graphics preset, sliders), a
  "Touch controls (preview)" toggle for desktop, Quit; pauses the tree,
  runs while paused.

**Changed**
- `Interactable` contract gains `get_interaction_verb()` (short verb for the
  mobile button); Door/PickupItem/entry/exit override it.
- `PlayerMovement`, `PlayerCamera`, `PlayerInteraction`, `HeadBob` now read
  input via `GameInput` and comfort/sensitivity/FOV/bob via `Settings`.
  Camera supports smoothing and captures the mouse only on desktop.
- `Hud` suppresses the text prompt on touch (the interact button covers it).
- `world_root` wires the mobile HUD, pause menu, and applies graphics
  presets to the sun/environment/camera/viewport.
- `SaveManager.can_autosave()` guards autosave before the player exists.
- `project.godot`: new autoloads; Mobile renderer override for Android;
  expand-aspect stretch; sensor orientation; touch emulation for desktop
  preview; `pause` input action.

**Docs**
- `godot/PHASE1B_TEST_PLAN.md` (M1–M10). README, MOBILE_FIRST,
  MOBILE_ART_DIRECTION, DESIGN updated with accurate implementation states.

**Behavior note:** `Esc` now opens the pause menu (frees the cursor while
open) instead of the old capture toggle.

### Platform requirement — MOBILE-FIRST (Android/touch is primary)

- Added `MOBILE_FIRST.md` (primary-platform requirement: touch input,
  input abstraction, streaming, tiered NPC sim, mobile performance/memory,
  app lifecycle, AI-API cost/offline fallback, priority order) and
  `MOBILE_ART_DIRECTION.md` (mobile-first visual/technical-art bible).
- `ART_DIRECTION.md` now defers to those two where they conflict (note
  added at its top); a fuller mobile-first reconciliation of ARCHITECTURE
  (input), ART_DIRECTION, DIALOGUE UI, and TECHNICAL_ROADMAP happens after
  the Phase 1 core is validated.
- **Identified foundation gap:** Phase 1 controls are keyboard/mouse only
  (LOOK is mouse-only, no touch). A "Phase 1b" mobile input/settings/
  lifecycle layer is required **before Phase 2**. Not yet built (Phase 2 is
  on hold pending Phase 1 validation).
- Added `godot/PHASE1_TEST_PLAN.md` — the in-editor manual validation
  checklist for the current core (still `NEEDS TESTING`; nothing marked
  `IMPLEMENTED`/`VERIFIED` until the user runs it in Godot 4).

### Phase 1 — Foundation (`NEEDS TESTING` in-editor)

First gameplay code. Built under `godot/` to stay cleanly separated from
the retired Node.js MMORPG at the repo root (DESIGN.md §0,
TECHNICAL_ROADMAP.md §2.4); the retirement commit will move it to root and
delete the old code once validated in-engine.

> Authored without a running Godot editor — **not yet launched/verified
> in-engine.** Correctness was reviewed by inspection; see
> `godot/README.md` for the manual test checklist. Nothing here is marked
> `IMPLEMENTED` until it actually runs.

**Added**
- Godot 4 project scaffold: `project.godot` (Forward+, code-registered
  input map, main scene), `.gitignore`, placeholder icon, `main.tscn`.
- Autoloads (ARCHITECTURE.md §5): `WorldEvents` (pure signal bus),
  `SaveManager` (versioned save file + register/pull `get_save_data`/
  `load_save_data` contract), `ItemRegistry` (JSON→typed `ItemDefinition`
  loader — the reference implementation of the data pattern,
  TECHNICAL_ROADMAP.md §2.1), `TimeManager` (authoritative clock + time
  blocks).
- Typed data classes: `ItemDefinition`, `ItemInstance` (definition-vs-
  instance split, GAME_SYSTEMS.md §9).
- Modular first-person player (ARCHITECTURE.md §4): `Player` orchestrator
  delegating to `PlayerMovement` (walk/sprint/crouch/jump), `PlayerCamera`
  (Yaw/Pitch rig + crouch height), `HeadBob` (toggleable camera-effect
  module), `PlayerInteraction` (forward raycast), `PlayerInventory`.
- Typed `Interactable` contract + `Door`, `PickupItem`,
  `LocationEntryPoint`, `LocationExitPoint` (ARCHITECTURE.md §6,
  GAME_SYSTEMS.md §3).
- Scene management (ARCHITECTURE.md §3): `RegionLoader` / `LocationLoader`
  (synchronous now, interface shaped for a later threaded swap), a
  `world_root` persistent root that fulfils transition requests via
  WorldEvents, and code-built primitive blockout region + interior
  (ART_DIRECTION.md §6 step 1) via a shared `BlockoutUtil`.
- Placeholder `Hud` (crosshair, interaction prompt, clock/inventory info,
  save/load toast) — signal-driven, never polling.
- Content data: `data/items/{fish,rice,egg}.json`.
- Docs: `DIALOGUE_DESIGN.md` (AI-powered hybrid dialogue architecture;
  implementation deferred to Phase 3+), `godot/README.md`.

**Decisions**
- Data format resolved to **JSON + strict typed-parsing layer**
  (TECHNICAL_ROADMAP.md §2.1, ARCHITECTURE.md §9); `ItemRegistry` is the
  reference implementation.
- New project lives under `godot/` during Phase 1 to avoid mixing with /
  being `.gitignore`-swallowed by the retired root code.

**Not in this phase** (per TECHNICAL_ROADMAP.md): NPCs, schedules,
dialogue runtime, relationships, cooking, quests, weather, real art,
automated test harness, streaming.

---

## [Phase 0] — Research & foundation docs

- Analyzed 8 reference repositories (`reference_analysis/`) for
  architecture patterns and licenses — no code/assets copied.
- Wrote `DESIGN.md`, `ARCHITECTURE.md`, `AI_RULES.md`, `GAME_SYSTEMS.md`,
  `ART_DIRECTION.md`, `TECHNICAL_ROADMAP.md`.
- Chose engine: Godot 4, GDScript, Forward+.
