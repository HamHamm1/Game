extends Node3D
## M2.4-B hero village — a small, deliberately composed Japanese mountain
## village staged for on-device visual review. Two fidelity tiers, one art
## direction (ARCHITECTURE.md fidelity hierarchy):
##
##   HERO       — the two original Meshy houses (House A / House B). Highest
##                fidelity, fully PLAYABLE.
##   VILLAGE    — the three imported GLB village houses (House 3 / 4 / 7):
##                real high-quality Japanese rural models, normalised to
##                believable size, staged around the hero pair. Some enterable,
##                some solid — all with mesh-derived compound box collision.
##
## M2.4-D.3 — SMALL LOCAL GROUND: the terrain is a compact, gentle, near-flat
## patch covering only the playable village; beyond it is open sky (no island,
## no cliff, no surrounding plane, no distant terrain, no BACKGROUND silhouette
## tier). A ring of invisible collision panels (`_play_boundary`) at the ground
## edge keeps the player in the local area, so the village reads as a small place
## inside a much larger unseen world. All vegetation is the supplied GLBs, kept
## inside the patch.
##
## EVERY hero + village house is a real GLB placed through one code path
## (`_glb_house`): grounded, uniformly scaled to a target width, with the
## entrance + collision DERIVED FROM THE ACTUAL MESH (GLB_PROFILES — real
## door/wall lines measured off offscreen orthographic renders), never guessed
## from the bounding box. The entry point is an INVISIBLE trigger at the real
## doorway (the EXISTING LocationEntryPoint → world_root → house_interior_wood
## system); collision is a simple compound of invisible boxes leaving the
## doorway clear; the render mesh is never used as collision.
##
## Composition: curved stone lanes, clustered houses at varied setbacks/facing,
## foreground gardens, mounds for depth, and SELECTIVE dressing (fences,
## firewood, lanterns, pots — not prop spam). Uses M2.2 lighting + M2.3 weather
## unchanged (they attach at world_root); this region supplies geometry + a tag.
##
## M2.4-D vegetation rule: ALL visible plants and rocks are owner-supplied GLBs
## (see PropKit's SAKURA_*/PINE_*/GRASS_LITE/FLOWERS_*/RIVER_ROCKS_*/PATH_ROCKS),
## staged intentionally in _place_vegetation. NO procedural/primitive vegetation
## or rocks are created here any more — no VegetationField MultiMesh grass, no
## BlockoutUtil sphere-blob trees, no SphereMesh bank rocks. The broad lawn is
## the textured terrain itself; the BACKGROUND house silhouettes remain as the
## cheap distant horizon.

const HOUSE_A := "res://assets/meshes/houses/house_a.glb"
const HOUSE_B := "res://assets/meshes/houses/house_b.glb"
const HOUSE_3 := "res://assets/meshes/houses/village_house3.glb"
const HOUSE_4 := "res://assets/meshes/houses/village_house4.glb"
const HOUSE_7 := "res://assets/meshes/houses/village_house7.glb"
const LAMP_POST := "res://assets/meshes/yard/lamp_post.glb"
const INTERIOR := "res://src/world/locations/house_interior_wood.tscn"
## Props the player can take a quest item from (SearchSpot).
const SEARCHABLE := {PropKit.DRYING_RACK: &"fish", PropKit.STORAGE_SHED: &"rice",
	PropKit.FIREWOOD_RACK: &"firewood"}
var _shade: GroundShade
var _lamp_posts: Array[Vector2] = []   # solid too: the NPC must walk around them
var _house_boxes: Array[Transform2D] = []   # each house from above, eaves included (unit square -> world XZ)
const NPC_PROTO := "res://src/npc/npc_prototype.tscn"   # M2.5 first NPC prototype

## Lighting-profile tag read by RegionLightingController (M2.2). Residential.
@export var lighting_category: StringName = &"residential"

# M2.4-C — terrain area (metres) + the stream centreline (curved, threaded
# through the open foreground between the spawn and the houses so it never
# crosses a building pad). Water surface sits at TerrainField.WATER_Y.
# M2.4-D.3 — SMALL LOCAL GROUND: the terrain is a compact, gentle, near-flat
# patch covering ONLY the playable village (houses, paths, stream). No island,
# no cliff, no surrounding plane, no distant terrain — the mesh just ends at the
# village bounds and everything beyond is open sky. Bounds are pulled in tight
# around the houses + stream (the stream flows off the east edge into the unseen
# world). Centred ~ the village.
const TERR_MIN := Vector2(-42.0, -54.0)
const TERR_MAX := Vector2(44.0, 26.0)
# 1 m grid: divides the bounds exactly (at 2.5 m it did not, which left the
# collider half a metre off the visible ground) and follows the banks closely, so
# props grounded on the height field sit on the drawn surface too.
const TERR_RES := 1.0
# The stream skirts SOUTH of every house levelling pad (E and F used to sit on
# top of it) and runs from the east ground edge to the west one.
static var STREAM := _smooth([
	Vector2(44.0, 9.5), Vector2(36.0, 11.5), Vector2(28.0, 12.8), Vector2(19.0, 13.3),
	Vector2(8.0, 13.5), Vector2(-3.0, 13.5), Vector2(-10.0, 15.0), Vector2(-16.0, 18.0),
	Vector2(-23.0, 20.6), Vector2(-32.0, 22.0), Vector2(-42.0, 22.4),
])

## Catmull-Rom subdivision of a coarse centreline (3 steps per span), so the
## stream bends instead of kinking.
static func _smooth(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var d: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for k in 3:
			out.append(b.cubic_interpolate(c, a, d, float(k) / 3.0))
	out.append(pts[pts.size() - 1])
	return out

## The 8 approved houses (A–H), every one enterable. [path, pos, yaw, prompt].
const HOUSE_LAYOUT := [
	[HOUSE_A, Vector3(-7.5, 0.0, -3.0), 22.0, "haruki"],
	[HOUSE_B, Vector3(8.0, 0.0, -13.0), -38.0, "gen_mio"],
	[HOUSE_4, Vector3(-6.5, 0.0, -42.0), 5.0, "hall"],
	[HOUSE_3, Vector3(-28.0, 0.0, -16.0), 32.0, "store"],
	[HOUSE_3, Vector3(18.0, 0.0, -6.0), -40.0, "mine"],
	[HOUSE_3, Vector3(-26.0, 0.0, 6.0), 10.0, "spare"],
	[HOUSE_7, Vector3(15.0, 0.0, -28.0), -28.0, "guest"],
	[HOUSE_7, Vector3(-30.0, 0.0, -34.0), 48.0, "books"],
]

var _excl: Array[Rect2] = []
var _open_ground: Array[Rect2] = []
var _stream_excl := {}
var _terrain: TerrainField
var _house_centers: Array[Vector2] = []
var _nav: NpcNavigation

# M2.4-D.4 — path centrelines (also drive the terrain gravel zone + path-edge
# rocks + vegetation exclusions) and cultivated garden discs (farming-soil zone).
static var LANES := [
	{"pts": [Vector2(0, 20.0), Vector2(0, 13.0), Vector2(0.5, 9.4), Vector2(-1.5, 4.0),
		Vector2(1.0, -1.0), Vector2(-1.2, -7.0), Vector2(0.8, -13.0), Vector2(1.6, -19.0),
		Vector2(-0.6, -25.0), Vector2(-4.0, -32.0)], "w": 2.6},
	{"pts": [Vector2(1.0, -1.0), Vector2(7.0, -2.0), Vector2(13.0, -3.5)], "w": 2.0},
	{"pts": [Vector2(-1.2, -7.0), Vector2(-9.0, -9.0), Vector2(-17.0, -12.0)], "w": 2.0},
	{"pts": [Vector2(-0.6, -25.0), Vector2(-6.0, -29.0)], "w": 2.0},
]
static var GARDENS := [
	{"c": Vector2(22.0, 4.0), "r": 4.2},
	{"c": Vector2(-21.0, 8.0), "r": 4.6},
	{"c": Vector2(-3.5, 2.6), "r": 3.4},
]

func _ready() -> void:
	# Terrain first: configure the height field with a flat, levelled pad under
	# each house (so every approved house stays grounded) + the carved stream,
	# then register it as the ground provider so the chunked vegetation follows.
	_terrain = TerrainField.new()
	_shade = GroundShade.new(TERR_MIN, TERR_MAX)
	var pads := _house_pads()
	for p in pads:
		_house_centers.append(p["center"])
	_terrain.configure(pads, STREAM)
	GroundSampler.set_height_provider(_terrain.height_at)
	add_child(TerrainBuilder.build(_terrain, TERR_MIN.x, TERR_MIN.y, TERR_MAX.x, TERR_MAX.y,
		TERR_RES, _zone_weights))

	var mountains := Backdrop.new()
	mountains.name = "Backdrop"
	add_child(mountains)
	# Player starts to the south, looking north across the stream to the village.
	BlockoutUtil.add_spawn(self, "PlayerSpawn", Vector3(0.0, _g(0.0, 18.8) + 0.2, 18.8))
	_place_glb_houses()
	_build_stream()
	_build_lanes()
	_place_props()      # M2.4-C dressing: real GLB structure props staged by area
	# What ground cover must keep off: everything so far except the stream's coarse
	# rects (the cover tests the true stream distance instead).
	_open_ground = _excl.filter(func(q: Rect2) -> bool: return not _stream_excl.has(q))
	_place_vegetation() # M2.4-D: ONLY owner-supplied vegetation + rock GLBs
	for q in _house_boxes:
		_shade.box(q, GroundShade.WALL, 0.75)
	_shade.hand_to(TerrainBuilder.material())
	_play_boundary()    # M2.4-D.3: invisible edge wall at the small ground's rim
	_build_navigation() # M2.5.1: village navmesh from terrain + collider footprints
	_build_placed()     # M2.13: what the player has put down
	_place_villagers()
	add_to_group(&"stream_region")   # SeasonFx
	var afloat := Afloat.new()
	afloat.name = "Afloat"
	afloat.setup(STREAM)
	add_child(afloat)
	var fish := StreamFish.new()
	fish.name = "StreamFish"
	fish.setup(STREAM)
	add_child(fish)

## Clear the global ground provider when this region leaves the tree, so nothing
## keeps sampling this terrain after it is unloaded (and headless tests stay flat).
func _exit_tree() -> void:
	if GroundSampler.has_height_provider():
		GroundSampler.clear_height_provider()

## Terrain height at world XZ (convenience for grounding props/paths/dressing).
func _g(x: float, z: float) -> float:
	return _terrain.height_at(x, z) if _terrain != null else 0.0

# --- 8-texture ground zones (M2.4-D.4) --------------------------------------
#
# Per-vertex weights for the eight ground textures, blended by terrain_splat.
# Slots: 0 grass · 1 dry soil · 2 gravel · 3 moist soil · 4 farming soil ·
#        5 fallen leaves · 6 river rock · 7 path-edge rock. Natural material
# zones (worn paths, wet riverbanks, cultivated gardens, maintained yards,
# forest-edge leaf litter) melt together; a little value noise breaks the
# boundaries so there are no square patches. Returns raw weights (the shader
# normalizes).
func _dist_to_lanes(x: float, z: float) -> Dictionary:
	var best := 1.0e9
	var wid := 2.4
	var p := Vector2(x, z)
	for lane in LANES:
		var pts: Array = lane["pts"]
		for i in pts.size() - 1:
			var d := _seg_dist(p, pts[i], pts[i + 1])
			if d < best:
				best = d
				wid = float(lane["w"])
	return {"d": best, "w": wid}

func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0))

func _zone_weights(x: float, z: float) -> PackedFloat32Array:
	var p := Vector2(x, z)
	# deterministic value noise to soften every boundary
	var n := 0.5 + 0.5 * sin(x * 0.7 + z * 0.9) * cos(x * 0.5 - z * 0.6)
	var half := _terrain.stream_half_width()
	var ds := _terrain.stream_distance(x, z)
	var lane := _dist_to_lanes(x, z)
	var dp: float = lane["d"]
	var pw: float = float(lane["w"]) * 0.5

	var w := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	# 6 river rock — in/at the channel; 3 moist soil — the wet bank just beyond.
	var river := smoothstep(half + 1.4 + n * 0.6, half - 0.4, ds)
	var moist := clampf(smoothstep(half + 3.4, half + 0.8, ds) - river, 0.0, 1.0)
	# 2 gravel — worn path; 7 path-edge rock — a thin irregular band along it.
	var gravel := smoothstep(pw + 0.5 + n * 0.4, pw - 0.5, dp)
	var pathrock := clampf(smoothstep(pw + 1.5 + n * 0.6, pw + 0.3, dp) - gravel, 0.0, 1.0) * 0.7
	# 4 farming soil — cultivated garden discs.
	var farm := 0.0
	for gd in GARDENS:
		farm = maxf(farm, smoothstep(float(gd["r"]) + 1.2, float(gd["r"]) - 0.8, p.distance_to(gd["c"])))
	# 1 dry soil — maintained/worn ground around the houses (yards).
	var dry := 0.0
	for c in _house_centers:
		dry = maxf(dry, smoothstep(7.5, 3.0, p.distance_to(c)))
	dry *= 0.75 * (0.7 + 0.6 * n)
	# 5 fallen leaves — the outer forest-edge ring (under the pines).
	var dc := p.distance_to(_terrain.village_center())
	var leaves := smoothstep(33.0, 42.0, dc) * (0.5 + 0.5 * n)

	w[6] = river * 1.4
	w[3] = moist
	w[2] = gravel * 1.4
	w[7] = pathrock
	w[4] = farm
	w[1] = dry
	w[5] = leaves * 0.7
	# 0 grass — fills whatever the zones above leave, so most open ground reads as
	# short grass with soil showing through (never a bare single fill).
	var taken := w[1] + w[2] + w[3] + w[4] + w[5] + w[6] + w[7]
	w[0] = maxf(0.12, 1.5 - taken) * (0.75 + 0.5 * n)
	return w

## Compute a flat levelling pad {center, radius} under each house from its real
## footprint, so the terrain is level where houses stand (no tilt/sink/float).
func _house_pads() -> Array:
	var pads: Array = []
	for e in HOUSE_LAYOUT:
		var c := _house_center(e[0], e[1], e[2])
		var fp := _house_footprint(e[0])
		pads.append({"center": Vector2(c.x, c.z), "radius": 0.5 * maxf(fp.x, fp.y) + 2.5})
	return pads

func _house_center(path: String, pos: Vector3, yaw_deg: float) -> Vector3:
	var fp := _house_footprint(path)
	var basis := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	return pos + basis * Vector3(fp.x * 0.5, 0.0, fp.y * 0.5)

func _house_footprint(path: String) -> Vector2:
	var m := HeroAsset.aabb_and_scale(path, float(GLB_PROFILES[path]["width"]))
	var aabb: AABB = m["aabb"]
	var s: float = m["scale"]
	return Vector2(aabb.size.x * s, aabb.size.z * s)

# --- HERO + VILLAGE tier (real GLB houses) ---------------------------------
#
# Every hero + village house is a real imported GLB, placed through ONE builder.
# The entrance + collision are DERIVED FROM THE ACTUAL MESH, not the bounding
# box: these houses have deep eaves + a recessed veranda, so the AABB front face
# is up to ~1.5 m proud of the true door (a slab there floats). Each house has a
# measured profile of real wall/door lines in RAW mesh space (read off rendered
# orthographic elevations), mapped into built node space via
# HeroAsset.aabb_and_scale (node = (raw - aabb.position) * scale). From it we
# build an INVISIBLE entry trigger AT the real doorway (no visible slab) + a
# simple compound of INVISIBLE box colliders (back + 2 sides + 2 front pieces)
# leaving the doorway gap + veranda clear so the player reaches the actual door.
# The render mesh is never used as collision. Front is local +z for all of them.

## Measured real-geometry profile per GLB house, in RAW mesh coordinates (metres,
## before scaling). width = target real-world width (uniform scale to it).
## x_min/x_max = enclosed wall span; z_back = rear wall; z_front = the true front
## wall / doorway line (well inside the eave); y_top = top of the collided walls
## (roof above is not collided); door_x = doorway centre in x; door_gap = clear
## doorway width. All read off orthographic elevations rendered from the GLBs.
const GLB_PROFILES := {
	HOUSE_A: {   # hero: open engawa house, wide central veranda opening
		"width": 7.6, "x_min": -0.68, "x_max": 0.68, "z_back": -0.34, "z_front": 0.47,
		"y_top": 0.11, "door_x": 0.0, "door_gap": 0.5,
		# Metres, measured off the mesh: stone porch and the steps up to it.
		"porch": {"height": 0.40, "width": 5.8, "depth": 0.62, "steps_end": 1.12, "steps_width": 1.4},
	},
	HOUSE_B: {   # hero: gabled entry, door on the main block (left of +x wing)
		"width": 6.8, "x_min": -0.85, "x_max": 0.90, "z_back": -0.45, "z_front": 0.45,
		"y_top": 0.055, "door_x": -0.25, "door_gap": 0.42,
	},
	# Village widths are chosen from DOOR HEIGHT for believable human scale
	# (validated against a 1.75 m reference): a person matches the doorway, so the
	# houses no longer read as short. x_min/x_max/z_back/z_front are the real wall
	# lines, so the compound collider matches the visible walls (no walk-through).
	HOUSE_3: {   # two-storey gabled farmhouse, stepped central door
		"width": 9.0, "x_min": -0.73, "x_max": 0.75, "z_back": -0.63, "z_front": 0.49,
		"y_top": 0.45, "door_x": 0.18, "door_gap": 0.34,
	},
	HOUSE_4: {   # large manor/hall, wrap-around engawa, genkan on -x (landmark)
		"width": 13.0, "x_min": -0.80, "x_max": 0.80, "z_back": -0.60, "z_front": 0.45,
		"y_top": -0.04, "door_x": -0.17, "door_gap": 0.30,
	},
	HOUSE_7: {   # two-storey minka, -x side wing, veranda doors centre
		"width": 12.5, "x_min": -0.80, "x_max": 0.82, "z_back": -0.60, "z_front": 0.40,
		"y_top": -0.05, "door_x": 0.10, "door_gap": 0.34,
	},
}

## Place one real GLB house: grounded, rotated, on a stone plinth under the walls,
## with mesh-derived compound collision + an invisible entry trigger at the real
## doorway (the EXISTING entry system) when `interior` is given.
func _glb_house(path: String, pos: Vector3, yaw_deg: float,
		interior: String, home: String) -> void:
	var p: Dictionary = GLB_PROFILES[path]
	var width: float = p["width"]
	# collide=false: we build our own mesh-derived collider, never the AABB box.
	var h := HeroAsset.make_house(path, width, false)
	h.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	# Ground the house onto the terrain: its pad is levelled to the terrain height
	# at its centre, so the base sits flat on the pad (no tilt/sink/float).
	var center := _house_center(path, pos, yaw_deg)
	h.position = Vector3(pos.x, _g(center.x, center.z), pos.z)
	add_child(h)
	var foot := HeroAsset.aabb_and_scale(path, width)
	var fs: Vector3 = (foot["aabb"] as AABB).size * float(foot["scale"])
	_house_boxes.append(Transform2D(
		Vector2(h.basis.x.x, h.basis.x.z) * fs.x, Vector2(h.basis.z.x, h.basis.z.z) * fs.z,
		Vector2(h.position.x, h.position.z)))

	var m := HeroAsset.aabb_and_scale(path, width)
	var aabb: AABB = m["aabb"]
	var s: float = m["scale"]

	# Map the raw wall/door lines into the built house's local node space.
	var lo := (Vector3(p["x_min"], aabb.position.y, p["z_back"]) - aabb.position) * s
	var hi := (Vector3(p["x_max"], p["y_top"], p["z_front"]) - aabb.position) * s
	var doorx := (float(p["door_x"]) - aabb.position.x) * s
	var half := float(p["door_gap"]) * s * 0.5
	var mid_y := (lo.y + hi.y) * 0.5
	var mid_z := (lo.z + hi.z) * 0.5
	var wall_h := hi.y - lo.y
	const T := 0.4   # thick enough that the player can never tunnel a wall

	# Compound INVISIBLE collision (children of the house so they rotate with it).
	# Back + two sides fully enclose; two front pieces flank a clear doorway gap.
	h.add_child(_col(Vector3(hi.x - lo.x, wall_h, T), Vector3((lo.x + hi.x) * 0.5, mid_y, lo.z)))       # back
	h.add_child(_col(Vector3(T, wall_h, hi.z - lo.z), Vector3(lo.x, mid_y, mid_z)))                     # left
	h.add_child(_col(Vector3(T, wall_h, hi.z - lo.z), Vector3(hi.x, mid_y, mid_z)))                     # right
	var fl_w := maxf((doorx - half) - lo.x, 0.0)
	if fl_w > 0.05:
		h.add_child(_col(Vector3(fl_w, wall_h, T), Vector3((lo.x + (doorx - half)) * 0.5, mid_y, hi.z)))  # front-left
	var fr_w := maxf(hi.x - (doorx + half), 0.0)
	if fr_w > 0.05:
		h.add_child(_col(Vector3(fr_w, wall_h, T), Vector3(((doorx + half) + hi.x) * 0.5, mid_y, hi.z)))  # front-right

	# Invisible entry trigger sitting IN the doorway gap, slightly proud of the
	# wall line so the interaction raycast resolves it (not the flanking walls).
	if not interior.is_empty():
		var trigger := _col(Vector3(half * 2.0, wall_h, T), Vector3(doorx, mid_y, hi.z + 0.06))
		h.add_child(trigger)
		var entry := LocationEntryPoint.new()
		entry.location_scene = interior
		entry.spawn_name = "PlayerSpawn"
		entry.home = home
		trigger.add_child(entry)
		var plate := Label3D.new()   # whose house, read from close by
		Mirror.skip(plate)
		var name_it := func() -> void:
			plate.text = Homes.label(home)
			entry.prompt = "เข้า" + plate.text
		name_it.call()
		WorldEvents.story_changed.connect(name_it)
		plate.tree_exiting.connect(WorldEvents.story_changed.disconnect.bind(name_it))
		plate.font = load("res://assets/fonts/anuphan_medium.ttf")
		plate.font_size = 48
		plate.outline_size = 12
		plate.pixel_size = 0.004
		plate.outline_modulate = UiKit.CLOTH
		plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		plate.visibility_range_end = 9.0
		plate.position = Vector3(doorx, lo.y + minf(wall_h * 0.68, 2.6), hi.z + 1.0)
		h.add_child(plate)
		var signs := HouseSigns.new()
		signs.home = home
		signs.door = Vector3(doorx, lo.y + 1.7, hi.z + 0.7)
		signs.roof = Vector3(lerpf(lo.x, hi.x, 0.3), aabb.size.y * s * 0.93, mid_z)
		h.add_child(signs)

	# The model's porch and its steps, solid enough to stand on (the drawn ones are
	# only a picture): a deck, and a ramp over the steps.
	if p.has("porch"):
		var q: Dictionary = p["porch"]
		var top: float = q["height"]
		var z0 := hi.z + 0.06
		h.add_child(_col(Vector3(q["width"], top, q["depth"]),
			Vector3(doorx, top * 0.5, z0 + float(q["depth"]) * 0.5)))
		var run := float(q["steps_end"]) - float(q["depth"])
		var ramp := _col(Vector3(q["steps_width"], 0.2, Vector2(run, top).length()), Vector3.ZERO)
		ramp.rotation.x = atan2(top, run)
		ramp.position = Vector3(doorx, top * 0.5, z0 + float(q["depth"]) + run * 0.5) - ramp.basis.y * 0.1
		h.add_child(ramp)

	# Stone plinth under the walls (not out to the eaves), rotates with the house.
	var pc := Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.z + hi.z) * 0.5)
	h.add_child(BlockoutUtil.visual_box_mat(
		Vector3((hi.x - lo.x) + 0.8, 0.3, (hi.z - lo.z) + 0.8), pc + Vector3(0.0, 0.15, 0.0),
		MaterialLibrary.get_mat(&"stone")))

	# Vegetation exclusion around the real footprint (world space).
	var world_c := h.to_global(pc)
	var pad := maxf(hi.x - lo.x, hi.z - lo.z) + 3.0
	_excl.append(Rect2(world_c.x - pad * 0.5, world_c.z - pad * 0.5, pad, pad))

## An invisible collision-only box (StaticBody3D + CollisionShape3D, no mesh).
func _col(size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	return body

func _place_glb_houses() -> void:
	# EIGHT real houses (A–H), EVERY one enterable via the existing entry system,
	# each grounded onto its levelled terrain pad. Layout in HOUSE_LAYOUT.
	for e in HOUSE_LAYOUT:
		_glb_house(e[0], e[1], e[2], INTERIOR, e[3])

# --- STREAM (M2.4-C) --------------------------------------------------------

## A curved stream following STREAM: a water ribbon at WATER_Y (mobile water
## shader) + channel exclusions so nothing sits in the water. The banks are
## dressed with the real river-rock GLB in _place_vegetation (ZONE-STREAM), and
## the crossing is the real bridge (placed in _place_props) — no procedural bank
## rocks or reeds any more.
func _build_stream() -> void:
	_build_water_ribbon()
	_build_fish_spot()
	_add_stream_exclusions()

func _water_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/world/shaders/stream_water.gdshader")
	m.set_shader_parameter("bumps", SoftShade.bumps())
	m.set_shader_parameter("grain", SoftShade.grain())
	return m

func _stream_tangent(i: int) -> Vector2:
	if i == 0:
		return (STREAM[1] - STREAM[0]).normalized()
	if i == STREAM.size() - 1:
		return (STREAM[i] - STREAM[i - 1]).normalized()
	return (STREAM[i + 1] - STREAM[i - 1]).normalized()

## The water as something to aim at (FishSpot): a low invisible volume over the
## stream, on a layer that nothing walks into.
func _build_fish_spot() -> void:
	var body := StaticBody3D.new()
	body.name = "FishWater"
	body.collision_layer = 1 << (FishSpot.LAYER - 1)
	body.collision_mask = 0
	var spot := FishSpot.new()
	spot.nearest_water = nearest_stream
	body.add_child(spot)
	for i in STREAM.size() - 1:
		var a := STREAM[i]
		var b := STREAM[i + 1]
		var shape := BoxShape3D.new()
		shape.size = Vector3(_terrain.stream_reach() * 1.5, 0.45, a.distance_to(b) + 0.4)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3((a.x + b.x) * 0.5, TerrainField.WATER_Y + 0.2, (a.y + b.y) * 0.5)
		cs.rotation.y = atan2(b.x - a.x, b.y - a.y)
		body.add_child(cs)
	add_child(body)

func _build_water_ribbon() -> void:
	# Wide enough to run INTO both banks: the visible shoreline is then the real
	# line where the ground rises out of the water, never the edge of this strip.
	var half := _terrain.stream_reach() * 0.9
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var depths := PackedColorArray()
	const ACROSS := 14
	var idx := PackedInt32Array()
	var run := 0.0
	for i in STREAM.size():
		var c := STREAM[i]
		var nrm := Vector2(-_stream_tangent(i).y, _stream_tangent(i).x)
		for k in ACROSS + 1:
			var at := c + nrm * half * (1.0 - 2.0 * k / ACROSS)
			verts.append(Vector3(at.x, TerrainField.WATER_Y, at.y))
			normals.append(Vector3.UP)
			uvs.append(Vector2(float(k) / ACROSS, run * 0.12))
			depths.append(Color(clampf(TerrainField.WATER_Y - _g(at.x, at.y), 0.0, 1.0), 0.0, 0.0))
		if i > 0:
			for k in ACROSS:
				var b := (i - 1) * (ACROSS + 1) + k
				var e := b + ACROSS + 1
				idx.append_array([b, e, b + 1, b + 1, e, e + 1])
		if i < STREAM.size() - 1:
			run += c.distance_to(STREAM[i + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = depths
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "StreamWater"
	mi.add_to_group(&"stream_water")
	mi.mesh = mesh
	mi.material_override = _water_material()
	Mirror.skip(mi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Exclude the whole channel, banks included, from scattered vegetation. Stepped
## every metre: excluding only the centreline's control points left gaps where
## trees and grass landed in the water.
func _add_stream_exclusions() -> void:
	var r := _terrain.stream_reach() + 0.4
	for i in STREAM.size() - 1:
		var steps := maxi(int(ceil(STREAM[i].distance_to(STREAM[i + 1]))), 1)
		for k in steps + 1:
			var c := STREAM[i].lerp(STREAM[i + 1], float(k) / float(steps))
			var rect := Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0)
			_excl.append(rect)
			_stream_excl[rect] = true

# --- PLAY-AREA BOUNDARY ------------------------------------------------------
#
# The village sits on a small local ground patch (see TerrainField); beyond it is
# open sky. A ring of INVISIBLE collision panels at the edge of the patch keeps
# the player inside the local area (so nobody walks off the ground into the
# empty surrounding space). No visible geometry — just the boundary.
func _play_boundary() -> void:
	var c := _terrain.village_center()
	var r := _terrain.play_radius()   # the edge of the walkable ground
	var body := StaticBody3D.new()
	body.name = "PlayBoundary"
	var segs := 64
	for i in segs:
		var ang := TAU * float(i) / float(segs)
		var p := c + Vector2(cos(ang), sin(ang)) * r
		var y := _g(p.x, p.y)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var chord := TAU * r / float(segs) + 0.6   # overlap so there are no gaps
		box.size = Vector3(chord, 6.0, 1.2)
		cs.shape = box
		cs.position = Vector3(p.x, y + 2.5, p.y)
		cs.rotation = Vector3(0.0, -ang, 0.0)       # face the panel tangent to the ring
		body.add_child(cs)
	add_child(body)

# --- Lanes ------------------------------------------------------------------

func _build_lanes() -> void:
	# The paths are now the terrain's GRAVEL texture zone (see _zone_weights /
	# LANES) with path-edge rocks along them — no raised grey slabs. This pass only
	# registers the vegetation exclusions along every lane so grass/flowers never
	# grow in the middle of a walking route (the route stays readable + clear).
	for lane in LANES:
		var pts: Array = lane["pts"]
		var w: float = float(lane["w"])
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var steps := maxi(int(a.distance_to(b) / (w * 0.5)), 1)
			for s in steps + 1:
				var c := a.lerp(b, float(s) / float(steps))
				_excl.append(Rect2(c.x - w * 0.5, c.y - w * 0.5, w, w))

# --- M2.4-C dressing props (real GLB assets, staged by area) ----------------
#
# Every prop is a reusable PropKit instance (shared mesh/material via the
# resource cache), grounded onto the terrain (base at the terrain height) with
# simple collision only where it matters. Placed in intentional AREAS, not
# scattered uniformly; larger props register a vegetation exclusion so grass
# doesn't grow through them.

## Place one grounded prop. `s` uniform scale; `collide`/`cap` per PropKit;
## `y_off` raises it (e.g. a hung lantern); `lod` fades big vegetation; `excl`
## carves a grass-exclusion square of that size. Anything aimed into the stream
## channel is moved out onto the bank — only _bank_rocks and the bridge belong there.
func _prop(path: String, x: float, z: float, yaw: float, s: float,
		collide: String = "", cap: float = 0.0, y_off: float = 0.0,
		lod: float = 0.0, excl: float = 0.0) -> void:
	var p := _terrain.push_off_stream(x, z, _terrain.stream_reach() + 0.2)
	if path != PropKit.LANTERN and path != PropKit.PATH_ROCKS \
			and path != PropKit.FENCE_LOW and path != PropKit.FENCE_TALL:
		var fp := PropKit.footprint(path, s)
		# Trees by their trunk (branches may reach over a roof), the rest by size.
		p = _push_off_houses(p, 0.6 if collide == "post" else maxf(fp.x, fp.y) * 0.5)
	x = p.x
	z = p.y
	var n := PropKit.make(path, s, collide, cap, lod)
	if SEARCHABLE.has(path):
		var spot := SearchSpot.new()
		spot.item_id = SEARCHABLE[path]
		n.add_child(spot)
	elif "stone_lantern" in path:
		PlacedPieces.light_up(n, 1.1)
	elif path == PropKit.BENCH or "parasol" in path:
		n.add_child(RestSpot.new())
	elif path == PropKit.BASKETS:
		n.add_child(TradeSpot.new())
		PlacedPieces.aim_box(n, Vector3(1.9, 0.7, 1.6) * s)
	var find := ForageSpot.for_model(path, x, z)
	if find != null:
		n.add_child(find)
		if collide.is_empty():
			PlacedPieces.aim_box(n, Vector3(1.6, 1.8, 1.6) * s)
	_stand(n, path, x, z, yaw, s, y_off)
	if excl > 0.0:
		_excl.append(Rect2(x - excl * 0.5, z - excl * 0.5, excl, excl))

## Move a round footprint of radius `r` at `p` out from under any house, eaves
## included, by the shortest way.
func _push_off_houses(p: Vector2, r: float) -> Vector2:
	for pass_i in 2:
		for q: Transform2D in _house_boxes:
			var size := Vector2(q.x.length(), q.y.length())
			var l := q.affine_inverse() * p * size   # metres along the house's own axes
			var out := Vector2(minf(l.x, size.x - l.x), minf(l.y, size.y - l.y)) + Vector2(r, r)
			if out.x <= 0.0 or out.y <= 0.0:
				continue
			if out.x < out.y:
				p += q.x.normalized() * (out.x if l.x > size.x * 0.5 else -out.x)
			else:
				p += q.y.normalized() * (out.y if l.y > size.y * 0.5 else -out.y)
	return p

## Stand a prop on the ground: its own base buried, no edge hanging over a slope.
func _stand(n: Node3D, path: String, x: float, z: float, yaw: float, s: float,
		y_off: float = 0.0) -> void:
	var base: Dictionary = PropKit.base_of(path)
	var y := GroundSampler.low_height(x, z, float(base["r"]) * s)
	n.position = Vector3(x, y - float(base["sink"]) * s + y_off, z)
	n.basis = PropKit.ground_basis(path, deg_to_rad(yaw), GroundSampler.normal_at(x, z))
	add_child(n)
	var tree := "sakura" in path or "pine" in path
	var f := PropKit.footprint(path, s)
	if tree:
		_shade.spot(Vector2(x, z), maxf(f.x, f.y) * 0.42, 0.34)
		_shade.spot(Vector2(x, z), float(base["r"]) * s + 0.5, 0.75)
	elif y_off == 0.0 and minf(f.x, f.y) > 0.0:   # hanging things shade nothing
		var t := Transform2D(-deg_to_rad(yaw), Vector2(x, z))
		t.x *= f.x * 0.8
		t.y *= f.y * 0.8
		t.origin -= (t.x + t.y) * 0.5
		_shade.box(t, 0.4, 0.6)

## The footbridge, spanning the stream along Z at (x, z): its stone abutments sit
## in the two banks and the ends of its deck meet the path level. (It used to be
## grounded at its centre, i.e. on the stream bed.) Collision follows the measured
## deck profile, plus the two railings.
const BRIDGE_SCALE := 3.0
const BRIDGE_DECK := [[0.0, 0.215], [0.3, 0.255], [0.7, 0.28], [0.95, 0.283],
	[1.2, 0.28], [1.6, 0.255], [1.9, 0.215]]   # [along, height] raw mesh units
func _bridge(x: float, z: float) -> void:
	var s := BRIDGE_SCALE
	var n := PropKit.make(PropKit.BRIDGE, s)
	var end := PropKit.footprint(PropKit.BRIDGE, s).x * 0.5
	var bank := minf(_g(x, z - end), _g(x, z + end))
	n.position = Vector3(x, bank - float(BRIDGE_DECK[0][1]) * s + 0.04, z)
	n.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	var body := StaticBody3D.new()
	body.name = "PropCollision"
	var pts := PackedVector3Array()
	var half_w := 0.36 * s
	for side: float in [-half_w, half_w]:
		# Short ramps into the ground at both ends, so there is no lip to trip on.
		pts.append(Vector3(-end - 0.8, 0.30, side))
		pts.append(Vector3(end + 0.8, 0.30, side))
		for d in BRIDGE_DECK:
			pts.append(Vector3(float(d[0]) * s - end, float(d[1]) * s, side))
	var hull := ConvexPolygonShape3D.new()
	hull.points = pts
	var deck := CollisionShape3D.new()
	deck.shape = hull
	body.add_child(deck)
	for side: float in [-half_w, half_w]:
		var rail := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(end * 2.0, 1.1, 0.12)
		rail.shape = box
		rail.position = Vector3(0.0, 1.35, side)
		body.add_child(rail)
	n.add_child(body)
	add_child(n)
	var feed := Node3D.new()
	feed.name = "FeedSpot"
	feed.position = Vector3(0.0, 0.84, half_w)
	feed.add_child(FeedSpot.new())
	PlacedPieces.aim_box(feed, Vector3(2.0, 1.1, 0.3))   # stands out from the railing
	n.add_child(feed)
	var water := Vector3(x + 1.6, 0.0, z)
	WorldEvents.koi_rose.connect(func(): FeedSpot.rings(get_tree(), water))

## A CONTIGUOUS fence run from (x0,z0) to (x1,z1): panels are stepped by their
## own width so they join edge-to-edge (no gaps) and face along the run.
func _fence(path: String, x0: float, z0: float, x1: float, z1: float, s: float) -> void:
	var pw := maxf(PropKit.footprint(path, s).x, 0.2)
	var run := Vector2(x1 - x0, z1 - z0)
	var total := run.length()
	var dir := run / maxf(total, 0.001)
	var yaw := rad_to_deg(atan2(-dir.y, dir.x))
	var n := maxi(int(round(total / pw)), 1)
	for i in n:
		var c := Vector2(x0, z0) + dir * (pw * (float(i) + 0.5))
		_prop(path, c.x, c.y, yaw, s, "box", 0.0, 0.0, 0.0, 1.0)

## A hung lantern on a wooden lamp-post (so it never floats).
func _lamp(x: float, z: float) -> void:
	_lamp_posts.append(Vector2(x, z))
	var y := _g(x, z)
	var post := StaticBody3D.new()
	post.position = Vector3(x, y, z)
	post.add_child((load(LAMP_POST) as PackedScene).instantiate())
	var solid := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.14, 2.6, 0.14)
	solid.shape = box
	solid.position.y = 1.3
	post.add_child(solid)
	add_child(post)
	_prop(PropKit.LANTERN, x + 0.3, z, 0.0, 0.5, "", 0.0, 1.95)
	var light := Marker3D.new()   # NightLamps lights the nearest ones after dark
	light.position = Vector3(x + 0.3, y + 2.1, z)
	light.add_to_group(NightLamps.GROUP)
	add_child(light)
	light.add_child(HouseGlow.halo(1.7))
	_shade.spot(Vector2(x, z), 0.45, 0.6)

## The point of the stream nearest to `at`, on the water.
func nearest_stream(at: Vector3) -> Vector3:
	var p := Vector2(at.x, at.z)
	var best := STREAM[0]
	for i in STREAM.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, STREAM[i], STREAM[i + 1])
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return Vector3(best.x, TerrainField.WATER_Y, best.y)

## The owner's clay pot of ash in the central yard doubles as the cooking hearth.
func _hearth(x: float, z: float) -> void:
	var n := PropKit.make(PropKit.PLANTER, 0.35, "box")
	n.add_child(CookSpot.new())
	_stand(n, PropKit.PLANTER, x, z, 0.0, 0.35)
	_excl.append(Rect2(x - 0.9, z - 0.9, 1.8, 1.8))

func _place_props() -> void:
	# ZONE 1 — VILLAGE ENTRANCE (south bank, by the spawn) ------------------
	_prop(PropKit.SIGNPOST, 3.6, 19.6, -20.0, 0.85, "post", 0.0, 0.0, 0.0, 1.0)
	_lamp(-2.2, 17.6)
	_lamp(2.2, 17.6)
	# (Entrance trees + blossoms are vegetation — see _place_vegetation ZONE-A.)

	# ZONE 2 — STREAM / BRIDGE ---------------------------------------------
	# Bridge across the crossing (span along Z, the path direction).
	_bridge(0.0, 13.5)
	_prop(PropKit.BENCH, 6.0, 18.2, 200.0, 0.85, "box", 0.5, 0.0, 0.0, 1.6)
	_prop(PropKit.BENCH, -6.2, 18.9, 150.0, 0.85, "box", 0.5, 0.0, 0.0, 1.6)
	_lamp(2.2, 9.4)
	# (River rocks + bankside blossoms are vegetation — see _place_vegetation.)

	# ZONE 3 — RESIDENTIAL LANE + GARDENS (around the houses) --------------
	# House E (east, ~ x23,z-1): garden with fence, planters, tools.
	_fence(PropKit.FENCE_LOW, 18.0, 6.4, 26.0, 6.4, 0.85)
	_prop(PropKit.PLANTER, 22.6, 5.2, 0.0, 0.35)
	_prop(PropKit.PLANTER, 23.8, 5.2, 0.0, 0.35)
	_prop(PropKit.FARM_TOOLS, 25.0, 4.6, 30.0, 0.30)
	_prop(PropKit.DRYING_RACK, 26.5, -1.0, -80.0, 1.0, "box", 0.0, 0.0, 0.0, 2.4)

	# House B area (~ x11,z-8): storage shed + baskets + firewood.
	_prop(PropKit.STORAGE_SHED, 15.5, -2.0, -110.0, 1.5, "box", 0.0, 0.0, 0.0, 3.4)
	_prop(PropKit.BASKETS, 11.6, -2.2, 0.0, 0.55, "", 0.0, 0.0, 0.0, 1.2)
	_prop(PropKit.FIREWOOD_RACK, 14.0, -12.5, 20.0, 1.0, "box", 0.0, 0.0, 0.0, 2.4)

	# House A area (~ x-3,z-1) central: a lived-in yard.
	_prop(PropKit.BASKETS, -4.5, 2.2, 40.0, 0.5)
	_hearth(0.5, 3.4)   # clear of the way to House A's steps
	_lamp(2.4, 3.2)

	# Houses D/F (west, ~ x-22..-26): fenced gardens, firewood, drying, tools.
	_fence(PropKit.FENCE_TALL, -17.5, 3.0, -24.5, 3.0, 0.8)
	_prop(PropKit.FIREWOOD_RACK, -18.5, -12.0, -30.0, 1.0, "box", 0.0, 0.0, 0.0, 2.4)
	_prop(PropKit.DRYING_RACK, -21.0, 0.6, 15.0, 1.0, "box", 0.0, 0.0, 0.0, 2.4)
	_prop(PropKit.PLANTER, -23.6, 2.2, 0.0, 0.35)
	_prop(PropKit.FARM_TOOLS, -18.6, 1.6, -20.0, 0.30)

	# Houses G/H (north-west, ~ x21/-23, z-23..-28): farm props.
	_prop(PropKit.STORAGE_SHED, 22.0, -22.0, 120.0, 1.5, "box", 0.0, 0.0, 0.0, 3.4)
	_prop(PropKit.DRYING_RACK, -24.0, -22.0, 40.0, 1.0, "box", 0.0, 0.0, 0.0, 2.4)
	_prop(PropKit.FIREWOOD_RACK, -26.0, -30.0, 50.0, 1.0, "box", 0.0, 0.0, 0.0, 2.4)
	_prop(PropKit.BASKETS, 20.0, -25.0, 10.0, 0.55)

	# Lane lanterns + a fork signpost (the path itself is the terrain gravel zone).
	_lamp(-1.0, -6.0)
	_lamp(1.0, -18.0)
	_prop(PropKit.SIGNPOST, 2.4, -1.6, 30.0, 0.85, "post", 0.0, 0.0, 0.0, 1.0)

	# ZONE 4 — MANOR FORECOURT (~ x0,z-35): a small civic space.
	_lamp(-6.4, -28.6)
	_lamp(5.5, -29.0)

	# M2.21 — things made for the village (tools/furniture/yard.py). [name, x, z, yaw]
	for t: Array in [["well", 6.6, 8.4, 25.0], ["shrine", -16.0, -21.5, 50.0], ["stone_lantern", -13.4, -20.4, 0.0],
			["stone_lantern", -2.9, 6.9, 0.0], ["cart", -7.6, -5.0, 70.0], ["barrels", 3.4, -30.6, 0.0],
			["scarecrow", 20.6, 4.4, 10.0], ["koinobori", -9.8, -1.6, 0.0], ["harvest", -8.6, 4.8, 20.0],
			["parasol", -8.4, 9.4, 0.0], ["chop_block", -13.2, -7.2, 30.0], ["deer_scare", 9.6, 9.4, 15.0]]:
		var p := Village.piece(t[0])
		var path := PlacedPieces.path_of(p)
		var f := PropKit.footprint(path, 1.0)
		_prop(path, t[1], t[2], t[3], 1.0, p["collide"], float(p.get("cap", 0.0)), 0.0, 0.0, 0.8 if p["collide"] == "post" else maxf(f.x, f.y))
	# (Forecourt cherry + blossoms are vegetation — see _place_vegetation ZONE-D.)

# --- NPC prototype (M2.5) ---------------------------------------------------

# --- NPC navigation + placement (M2.5 / M2.5.1) -----------------------------

## Safe destination anchors the roaming brain seeds from (open village spaces:
## House A yard, central yard, path bends, stream-side, bridge approach, garden
## edges). Each is jittered + validated walkable at runtime, so routes vary.
static var NPC_ANCHORS := [
	Vector2(4.5, 4.0), Vector2(0.0, 1.0), Vector2(-6.0, 7.0), Vector2(9.0, 5.0),
	Vector2(-13.0, 3.0), Vector2(2.0, -8.0), Vector2(-2.0, -18.0), Vector2(12.0, -2.0),
	Vector2(-16.0, -6.0), Vector2(0.0, 12.0),
]

## Build the reusable village NavigationService from the existing terrain + real
## collider footprints (houses via their level pads, solid props via their
## PropCollision bodies), the stream, and the play-area disc. Nothing inside a
## house becomes walkable; the NPC's physics capsule is the second safety net.
func _build_navigation() -> void:
	_nav = NpcNavigation.new()
	_nav.name = "NpcNavigation"
	add_child(_nav)
	_nav.configure(_g, _terrain.stream_distance, _terrain.stream_half_width(),
		_terrain.village_center(), _terrain.play_radius(),
		_house_pads(), _gather_nav_blockers(), NPC_ANCHORS)
	_nav.build()

func _build_placed() -> void:
	var pieces := PlacedPieces.new()
	pieces.name = "PlacedPieces"
	pieces.setup(_terrain, _nav, _push_off_houses, _gather_nav_blockers())
	add_child(pieces)

## Solid-prop footprints (bridge deck, sheds, racks, benches, fences, big rocks,
## tree trunks, signposts) as XZ rects, from their PropKit "PropCollision" bodies,
## expanded by the agent radius so the NPC routes around them.
func _gather_nav_blockers() -> Array:
	var out: Array = []
	for body in _find_all_named(self, "PropCollision"):
		var b := body as StaticBody3D
		if b == null:
			continue
		for cs in b.get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
				out.append(_box_world_rect(cs as CollisionShape3D, 0.4))
	for p in _lamp_posts:
		out.append(Rect2(p - Vector2(0.7, 0.7), Vector2(1.4, 1.4)))
	return out

## World-space XZ Rect2 of a box collider (accounts for rotation), padded by the
## agent radius so the NPC routes cleanly around the prop.
func _box_world_rect(cs: CollisionShape3D, pad: float) -> Rect2:
	var half := ((cs.shape as BoxShape3D).size) * 0.5
	var xf := cs.global_transform
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var p := xf * Vector3(half.x * sx, half.y * sy, half.z * sz)
				min_x = minf(min_x, p.x); max_x = maxf(max_x, p.x)
				min_z = minf(min_z, p.z); max_z = maxf(max_z, p.z)
	return Rect2(min_x - pad, min_z - pad, (max_x - min_x) + pad * 2.0, (max_z - min_z) + pad * 2.0)

func _find_all_named(n: Node, nm: String) -> Array:
	var out: Array = []
	if n.name == nm:
		out.append(n)
	for c in n.get_children():
		out.append_array(_find_all_named(c, nm))
	return out

## Everyone in data/villagers.json, grounded, each with a roaming brain that follows
## their day. The environment is not rearranged for them.
func _place_villagers() -> void:
	var packed := load(NPC_PROTO) as PackedScene
	for v: Dictionary in Villagers.all():
		var npc := packed.instantiate() as NpcPrototype
		npc.name = "NpcPrototype" if v["id"] == "haruki" else "Villager_" + String(v["id"])
		npc.become(v)
		var at := NpcSchedule.point(v["at"])
		npc.position = Vector3(at.x, _g(at.x, at.y), at.y)
		add_child(npc)
		var brain := NpcRoaming.new()
		brain.name = "NpcRoaming"
		npc.add_child(brain)
		brain.setup(_nav, 91771 + hash(v["id"]) % 1000)

# --- Vegetation (M2.4-D) ----------------------------------------------------
#
# EVERY visible plant and rock in the region is one of SEVEN owner-supplied GLBs
# (PropKit.SAKURA_*/PINE_*/GRASS_LITE/FLOWERS_*/RIVER_ROCKS_*/PATH_ROCKS). There is NO
# procedural/primitive vegetation, no MultiMesh grass field, no sphere-blob trees
# or rocks any more — the broad lawn is the textured terrain itself; plants are
# placed intentionally as landmarks, framing and selective accents. Each is a
# shared PropKit instance (no mesh/material duplication), grounded to the terrain
# and given trunk/box collision only where a body would actually block it. Big
# vegetation fades with a visibility_range LOD; import LODs keep distant copies
# cheap.

## A small natural cluster of `path` around (cx,cz): `count` copies within
## `radius`, jittered in position/scale/yaw off `seed`. For selective grass +
## flower tufts (never a uniform field). `y_off` lets a base disc sink slightly.
func _cluster(path: String, cx: float, cz: float, count: int, radius: float,
		smin: float, smax: float, lod: float, seed: int, y_off: float = 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var a := rng.randf() * TAU
		var r := radius * sqrt(rng.randf())
		var x := cx + cos(a) * r
		var z := cz + sin(a) * r
		_prop(path, x, z, rng.randf_range(0.0, 360.0), rng.randf_range(smin, smax),
			"", 0.0, y_off, lod, 0.0)

## True if (x,z) falls inside any registered exclusion (a house pad, a lane, the
## stream channel, or a placed prop) — so scattered ground cover never grows on a
## path, in a building, or in the water.
func _in_excl(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	for r in _excl:
		if r.has_point(p):
			return true
	return false

func _place_vegetation() -> void:
	# ZONE-A — ENTRANCE: a hero cherry landmark + framing pines + welcome blossoms.
	_prop(PropKit.SAKURA_LARGE_MID, -7.5, 20.5, 20.0, 3.0, "post", 0.0, 0.0, 170.0, 3.0)
	_prop(PropKit.PINE_MID, 9.5, 20.5, -30.0, 3.6, "post", 0.0, 0.0, 160.0, 2.5)
	_prop(PropKit.PINE_MID, -12.5, 22.4, 15.0, 3.3, "post", 0.0, 0.0, 160.0, 2.5)
	_cluster(PropKit.FLOWERS_MID, -4.5, 18.0, 2, 1.0, 0.32, 0.42, 45.0, 6001)
	_cluster(PropKit.FLOWERS_MID, 5.0, 18.6, 2, 1.0, 0.32, 0.42, 45.0, 6002)
	_cluster(PropKit.GRASS_LITE, 3.4, 18.0, 3, 1.2, 0.26, 0.36, 42.0, 6003)
	_cluster(PropKit.GRASS_LITE, -3.4, 18.6, 3, 1.2, 0.26, 0.36, 42.0, 6004)

	# ZONE-STREAM — cherries by the water + river rocks lining the banks + tufts.
	_prop(PropKit.SAKURA_LARGE_MID, 11.5, 8.0, -25.0, 2.8, "post", 0.0, 0.0, 170.0, 3.0)
	_prop(PropKit.SAKURA_LARGE_MID, -11.8, 10.6, 30.0, 2.7, "post", 0.0, 0.0, 170.0, 3.0)
	_prop(PropKit.SAKURA_SMALL_MID, 8.4, 18.8, 60.0, 1.5, "post", 0.0, 0.0, 150.0, 2.0)
	# River-rock GLB spreads set along the banks (following the stream centreline).
	# [x along the stream, bank (-1 north / +1 south), yaw, scale]. Heavier by the
	# bridge approaches (a focal point), sparser further out.
	for e in [[8.5, -1, 20.0, 1.3], [-9.0, 1, -40.0, 1.35], [15.0, 1, 60.0, 1.0],
			[-15.5, -1, 10.0, 1.1], [22.5, -1, -20.0, 1.2], [-22.0, 1, 45.0, 1.0],
			[3.4, -1, 10.0, 1.25], [-3.6, 1, -30.0, 1.2], [3.2, 1, 70.0, 0.85],
			[-3.2, -1, 120.0, 0.9]]:
		_bank_rocks(e[0], e[1], e[2], e[3])
	_cluster(PropKit.GRASS_LITE, 13.0, 18.4, 4, 2.0, 0.24, 0.34, 45.0, 6011)
	_cluster(PropKit.GRASS_LITE, -8.5, 10.0, 4, 2.0, 0.24, 0.34, 45.0, 6012)
	_cluster(PropKit.FLOWERS_MID, 7.6, 18.6, 2, 1.2, 0.30, 0.40, 42.0, 6013)

	# ZONE-GARDENS — selective grass + flowers inside the fenced house yards.
	_cluster(PropKit.FLOWERS_MID, 24.0, 3.6, 3, 1.2, 0.30, 0.42, 42.0, 6021)   # east garden
	_cluster(PropKit.GRASS_LITE, 17.5, 3.0, 3, 1.4, 0.24, 0.34, 42.0, 6022)
	_cluster(PropKit.FLOWERS_MID, -20.0, 9.4, 3, 1.4, 0.30, 0.42, 42.0, 6023)  # west garden
	_cluster(PropKit.GRASS_LITE, -18.5, 6.5, 3, 1.4, 0.24, 0.34, 42.0, 6024)
	_prop(PropKit.SAKURA_SMALL_MID, 22.8, 6.2, 40.0, 1.4, "post", 0.0, 0.0, 150.0, 2.0)
	_prop(PropKit.SAKURA_SMALL_MID, -23.0, 10.2, -20.0, 1.4, "post", 0.0, 0.0, 150.0, 2.0)
	_cluster(PropKit.GRASS_LITE, -3.5, 1.2, 3, 1.4, 0.24, 0.34, 42.0, 6025)  # central yard
	_prop(PropKit.SAKURA_SMALL_MID, -4.0, 4.2, 15.0, 1.4, "post", 0.0, 0.0, 150.0, 2.0)

	# ZONE-D — MANOR FORECOURT: a big cherry landmark + flanking blossoms.
	_prop(PropKit.SAKURA_LARGE_MID, 5.5, -34.0, -10.0, 3.0, "post", 0.0, 0.0, 170.0, 3.0)
	_prop(PropKit.SAKURA_SMALL_MID, -6.0, -33.0, 25.0, 1.5, "post", 0.0, 0.0, 150.0, 2.0)
	_cluster(PropKit.FLOWERS_MID, -7.0, -28.0, 2, 1.2, 0.30, 0.42, 42.0, 6031)
	_cluster(PropKit.FLOWERS_MID, 7.0, -28.0, 2, 1.2, 0.30, 0.42, 42.0, 6032)

	# ZONE-PATHS — flat flagstone edging set beside the lanes (decorative, no coll).
	for e in [[2.4, -1.0, 0.0], [-2.6, -7.0, 20.0], [2.0, -13.0, -15.0],
			[-2.6, -19.0, 10.0], [1.8, -25.0, -20.0], [10.0, -3.2, 40.0],
			[-13.0, -11.0, -30.0], [2.4, 20.6, 0.0], [-2.4, 20.6, 12.0]]:
		_prop(PropKit.PATH_ROCKS, e[0], e[1], e[2], 0.85)

	# ZONE-BACKGROUND — a woodland belt just inside the ground edge closes the view
	# on every side (the ground itself is no bigger), with cherries woven in.
	_prop(PropKit.SAKURA_LARGE_MID, 14.0, 22.0, -35.0, 3.2, "post", 0.0, 0.0, 170.0, 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5201
	var c := _terrain.village_center()
	const BELT := 58
	for i in BELT:
		var a := TAU * (float(i) + rng.randf_range(-0.35, 0.35)) / float(BELT)
		var r := rng.randf_range(32.5, 39.0)
		var x := c.x + cos(a) * r
		var z := c.y + sin(a) * r
		if absf(x) < 5.0 and z > 12.0:
			continue   # keep the entrance open
		_tree(rng, x, z, 0.24, 3.2, 4.9)

	# ZONE-GROVES — loose groups of 3-5 trees filling the gaps between the houses.
	for g in [[-12.0, -20.0], [-11.0, -27.5], [9.0, -19.0], [28.5, -9.0], [-13.0, 1.5],
			[-32.0, -5.0], [29.0, -30.0], [11.5, 3.0], [-33.0, -24.0], [-10.5, -15.0],
			[8.5, -27.0], [24.0, 18.5], [13.0, 20.5], [-13.0, -40.0]]:
		for _k in rng.randi_range(3, 5):
			var a := rng.randf() * TAU
			var r := 3.4 * sqrt(rng.randf())
			_tree(rng, g[0] + cos(a) * r, g[1] + sin(a) * r, 0.5, 1.9, 3.6)

	_ground_cover()

## One background/filler tree: `cherry` = chance of a cherry instead of a pine.
## Skipped where it would stand on a path, house, prop, the stream or another tree.
func _tree(rng: RandomNumberGenerator, x: float, z: float, cherry: float,
		smin: float, smax: float) -> void:
	var path := PropKit.PINE_LITE
	var s := rng.randf_range(smin, smax)
	if rng.randf() < cherry:
		path = PropKit.SAKURA_LARGE_LITE if rng.randf() < 0.6 else PropKit.SAKURA_SMALL_LITE
		s *= 0.72
	var yaw := rng.randf_range(0.0, 360.0)
	if _in_excl(x, z) or Vector2(x, z).distance_to(_terrain.village_center()) > 39.3:
		return
	_prop(path, x, z, yaw, s, "post", 0.0, 0.0, 150.0, 2.2)

# --- Ground cover ------------------------------------------------------------
#
# Meadow grass, wild flowers and field stones over all the open ground, drawn as
# chunked MultiMeshes of the lite GLBs. The amount follows the graphics preset
# ("vegetation"), and short draw distances keep the phone's load bounded.

const COVER_CELL := 0.5

## Byte map (COVER_CELL grid) of ground the cover must leave clear.
func _cover_blocked(w: int, d: int) -> PackedByteArray:
	var map := PackedByteArray()
	map.resize(w * d)
	for r in _open_ground:
		var i0 := clampi(floori((r.position.x - TERR_MIN.x) / COVER_CELL), 0, w - 1)
		var i1 := clampi(floori((r.end.x - TERR_MIN.x) / COVER_CELL), 0, w - 1)
		var j0 := clampi(floori((r.position.y - TERR_MIN.y) / COVER_CELL), 0, d - 1)
		var j1 := clampi(floori((r.end.y - TERR_MIN.y) / COVER_CELL), 0, d - 1)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				map[j * w + i] = 1
	# The stream by its true distance, so plants reach the top of the bank.
	for r: Rect2 in _stream_excl:
		for j in range(maxi(floori((r.position.y - TERR_MIN.y) / COVER_CELL), 0),
				mini(floori((r.end.y - TERR_MIN.y) / COVER_CELL) + 1, d)):
			for i in range(maxi(floori((r.position.x - TERR_MIN.x) / COVER_CELL), 0),
					mini(floori((r.end.x - TERR_MIN.x) / COVER_CELL) + 1, w)):
				if map[j * w + i] == 0:
					var ds := _terrain.stream_distance(TERR_MIN.x + (i + 0.5) * COVER_CELL,
						TERR_MIN.y + (j + 0.5) * COVER_CELL)
					map[j * w + i] = 1 if ds < _terrain.stream_reach() + 0.4 else 2
	return map

func _ground_cover() -> void:
	var amount := float(GraphicsManager.get_params()["vegetation"])
	var w := int((TERR_MAX.x - TERR_MIN.x) / COVER_CELL)
	var d := int((TERR_MAX.y - TERR_MIN.y) / COVER_CELL)
	var blocked := _cover_blocked(w, d)
	# A low short-range layer thickens the grass around the player; a taller,
	# sparser one carries it into the distance.
	_cover(PropKit.GRASS_LITE, blocked, w, d, 7.0 * amount, 0.24, 0.42, 13.0, 7001, 0)
	_cover(PropKit.GRASS_LITE, blocked, w, d, 3.2 * amount, 0.34, 0.58, 27.0, 7002, 0)
	_cover(PropKit.FLOWERS_LITE, blocked, w, d, 1.0 * amount, 0.24, 0.42, 24.0, 7003, 1)
	_cover(PropKit.RIVER_ROCKS_LITE, blocked, w, d, 0.035 * amount, 0.22, 0.6, 32.0, 7004, 2)

## Spread `per_m2` copies over the open ground. kind 0 = grass (thick and thin
## drifts), 1 = flowers (only inside scattered patches), 2 = stones (anywhere).
func _cover(path: String, blocked: PackedByteArray, w: int, d: int, per_m2: float,
		smin: float, smax: float, lod: float, seed: int, kind: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 0.14 if kind == 1 else 0.09
	var shape := (get_node("Terrain/TerrainCollision") as CollisionShape3D).shape as HeightMapShape3D
	var heights := shape.map_data
	var gw := shape.map_width
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	for _i in int(per_m2 * w * d * COVER_CELL * COVER_CELL):
		var x := rng.randf_range(TERR_MIN.x + 0.5, TERR_MAX.x - 0.5)
		var z := rng.randf_range(TERR_MIN.y + 0.5, TERR_MAX.y - 0.5)
		var yaw := rng.randf() * TAU
		var s := rng.randf_range(smin, smax)
		var roll := rng.randf()
		var tone := rng.randf()
		if blocked[int((z - TERR_MIN.y) / COVER_CELL) * w + int((x - TERR_MIN.x) / COVER_CELL)] == 1:
			continue
		var n := noise.get_noise_2d(x, z)   # about -0.6..0.6
		if kind == 0 and roll > 0.85 + n * 1.2:
			continue
		if kind == 1 and n < 0.2:
			continue
		# Height + slope straight from the built terrain grid (tens of thousands of
		# lookups: evaluating the height function for each would slow loading).
		var gx := (x - TERR_MIN.x) / TERR_RES
		var gz := (z - TERR_MIN.y) / TERR_RES
		var q := int(gz) * gw + int(gx)
		var fx := gx - floorf(gx)
		var fz := gz - floorf(gz)
		var h0 := lerpf(heights[q], heights[q + 1], fx)
		var h1 := lerpf(heights[q + gw], heights[q + gw + 1], fx)
		var up := Vector3(heights[q] - heights[q + 1], TERR_RES,
			heights[q] - heights[q + gw]).normalized()
		var b := PropKit.ground_basis(path, yaw, up)
		if kind == 0:
			_shade.grass(x, z)
		elif kind == 2:
			_shade.spot(Vector2(x, z), s * 1.1, 0.5)
		xf.append(Transform3D(b.scaled(Vector3(s, s, s)), Vector3(x, lerpf(h0, h1, fz), z)))
		# Settle the model's bright green into the ground photo's olive tones.
		tints.append(Color(0.86, 0.72, 0.62).lerp(Color(0.62, 0.62, 0.60), tone) if kind == 0
			else Color.WHITE)
	add_child(GlbScatter.from_points(path, xf, tints, 7.0, lod))

## River rocks lying ON the bank at the waterline, beside the stream at `x`: the
## outer stones are on dry ground and only the inner edge touches the water.
func _bank_rocks(x: float, side: int, yaw: float, s: float) -> void:
	for i in STREAM.size() - 1:
		var a := STREAM[i]
		var b := STREAM[i + 1]
		if x > a.x or x < b.x:   # the stream runs east -> west
			continue
		var c := a.lerp(b, (a.x - x) / (a.x - b.x))
		var out := Vector2((b - a).y, -(b - a).x).normalized()   # north or south
		if signf(out.y) != signf(float(side)):
			out = -out
		var p := c + out * (_terrain.stream_half_width() + 0.45 * s + 0.4)
		var rocks := PropKit.make(PropKit.RIVER_ROCKS_MID, s, "box", 0.3)
		rocks.add_child(ForageSpot.for_model(PropKit.RIVER_ROCKS_MID, p.x, p.y))
		_stand(rocks, PropKit.RIVER_ROCKS_MID, p.x, p.y, yaw, s)
		return
