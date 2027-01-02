class_name PlacedPieces
extends Node3D
## Draws what the player has put down (Village.placed_in) in this region, and answers
## whether a piece fits somewhere. Grass under a flat or solid piece is hidden while it
## stands there, and the villagers' navmesh follows.

const GROUP := &"placed_pieces"
const PAD := 0.65   # villagers keep this far off (more than half a navmesh cell)

var _terrain: TerrainField
var _nav: NpcNavigation
var _off_houses: Callable     # (p, r) -> p moved clear of the houses
var _taken: Callable          # () -> Array[Rect2] of the solid things that stand here anyway
var _nodes: Dictionary = {}   # uid -> Node3D
var _covers: Dictionary = {}  # uid -> hidden grass
var _keep: Array = []         # [a, b, name] walks and spots a villager needs
var _stops: Array[Vector2] = []

func setup(terrain: TerrainField, nav: NpcNavigation, off_houses: Callable, taken: Array) -> void:
	_terrain = terrain
	_nav = nav
	_off_houses = off_houses
	_taken = func() -> Array: return taken
	for v: Dictionary in Villagers.all():
		var s := NpcSchedule.load_for(v["id"])
		for id: String in s.place_ids():
			var way := s.path_to(id)
			_stops.append(way[0])
			for i in way.size():
				_keep.append([way[maxi(i - 1, 0)], way[i], v["name"]])

func _ready() -> void:
	add_to_group(GROUP)
	WorldEvents.placed_changed.connect(_on_changed)
	WorldEvents.day_started.connect(func(_d): _regrow())
	_on_changed("")

## What stands here: uid -> as in Village.placed(). RoomPieces answers for a house.
func entries() -> Dictionary:
	return Village.placed_in(false)

## Whether the player may rearrange it.
func is_players() -> bool:
	return true

## The pieces around the player now, or null where nothing may be moved.
static func current(tree: SceneTree) -> PlacedPieces:
	for n: PlacedPieces in tree.get_nodes_in_group(GROUP):
		if (n is RoomPieces) == (Homes.here != "") and n.is_players() and not n.is_queued_for_deletion():
			return n
	return null

func put(n: Node3D, p: Dictionary, x: float, z: float, yaw: float) -> void:
	stand(n, p, x, z, yaw)

## Ground height for the look of someone holding `p` ({} = empty hands).
func look_height(at: Vector2, _p: Dictionary) -> float:
	return GroundSampler.height_at(at.x, at.y)

func clamp_look(at: Vector2) -> Vector2:
	return at

## Where a piece aimed at `at` ends up: [place, yaw].
func settle(_p: Dictionary, at: Vector2, yaw: float, _size: float) -> Array:
	return [at, yaw]

func _on_changed(uid: String) -> void:
	for u: String in ([uid] if uid != "" else _nodes.keys() + entries().keys()):
		_redo(u)
	_refresh_nav()

func _regrow() -> void:
	for uid: String in entries():
		if Village.piece(entries()[uid]["id"]).has("grow_days"):
			_redo(uid)

func _redo(uid: String) -> void:
	if _nodes.has(uid):
		(_nodes[uid] as Node).queue_free()
		_nodes.erase(uid)
	GlbScatter.uncover(_covers.get(uid, []))
	_covers.erase(uid)
	if not entries().has(uid):
		return
	var e: Dictionary = entries()[uid]
	var p := Village.piece(e["id"])
	var n := build(p, float(e["size"]) * lerpf(0.3, 1.0, Village.grown(uid)), true)
	put(n, p, float(e["x"]), float(e["z"]), float(e["yaw"]))
	_give_use(n, p, uid, e)
	add_child(n)
	_nodes[uid] = n
	if bool(p.get("clear", false)):
		_covers[uid] = GlbScatter.cover_up(get_tree(), area(p, e["x"], e["z"], e["yaw"], e["size"], 0.1))

static func path_of(p: Dictionary) -> String:
	return "res://assets/meshes/" + String(p["model"])

static func scale_of(p: Dictionary, size: float) -> float:
	return float(p["scale"]) * size

static func build(p: Dictionary, size: float, solid: bool) -> Node3D:
	var n := PropKit.make(path_of(p), scale_of(p, size), String(p.get("collide", "")) if solid else "",
		float(p.get("cap", 0.0)) * size, 150.0 if p.has("grow_days") else 70.0)
	# There can be many of these: a lighter mesh of the same model, in its own material.
	var light := path_of(p).get_base_dir() + "/mid/" + path_of(p).get_file()
	if ResourceLoader.exists(light):
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		mi.material_override = mi.get_active_material(0)
		mi.mesh = GlbScatter.mesh_of(light)
	return n

static func stand(n: Node3D, p: Dictionary, x: float, z: float, yaw: float) -> void:
	var path := path_of(p)
	var base := PropKit.base_of(path)
	n.position = Vector3(x, GroundSampler.low_height(x, z, float(base["r"]) * float(p["scale"]))
		- float(base["sink"]) * float(p["scale"]), z)
	n.basis = PropKit.ground_basis(path, yaw, GroundSampler.normal_at(x, z))

## What the piece is good for, once it stands.
func _give_use(n: Node3D, p: Dictionary, uid: String, e: Dictionary) -> void:
	var tall := PropKit.height(path_of(p), scale_of(p, float(e["size"])))
	var spot: Interactable = null
	match String(p.get("use", "")):
		"rest": spot = RestSpot.new("cushion" if p.has("room") else "bench")
		"cook":
			spot = CookSpot.new()
			if p.has("room"):
				embers(n, tall)
		"trade": spot = TradeSpot.new()
		"dry", "crop", "sign", "sleep", "tea", "read": spot = PieceSpot.new(uid, p["use"])
		"lamp": light_up(n, tall * 0.6)
	if spot != null:
		n.add_child(spot)
		if String(p.get("collide", "")) == "":
			var f := PropKit.footprint(path_of(p), scale_of(p, float(e["size"])))
			aim_box(n, Vector3(f.x, tall, f.y))
	if String(e.get("text", "")) != "":
		var words := Label3D.new()
		words.text = e["text"]
		words.font = load("res://assets/fonts/anuphan_medium.ttf")
		words.font_size = 48
		words.outline_size = 12
		words.pixel_size = 0.004
		words.outline_modulate = UiKit.CLOTH
		words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		words.position.y = tall + 0.22
		words.visibility_range_end = 14.0
		n.add_child(words)

## Coals in a hearth indoors: a small warm light low in the room, against the cool day.
static func embers(n: Node3D, tall: float) -> void:
	var glow := HouseGlow.halo(0.45)
	glow.position.y = tall * 0.7
	n.add_child(glow)
	if GraphicsManager.preset_name() == "LOW":
		return
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.46, 0.16)
	l.light_energy = 0.9
	l.omni_range = 2.4
	l.omni_attenuation = 1.4
	l.position.y = tall + 0.25
	n.add_child(l)

## A lamp: NightLamps lights it when it is near, and its paper glows.
static func light_up(n: Node3D, high: float) -> void:
	var lamp := Marker3D.new()
	lamp.position.y = high
	lamp.add_to_group(NightLamps.GROUP)
	n.add_child(lamp)
	lamp.add_child(HouseGlow.halo(clampf(high * 1.7, 0.5, 1.9)))
	for mi: MeshInstance3D in n.find_children("glow*", "MeshInstance3D", true, false):
		mi.material_override = HouseGlow.lamp()

## Lets the interaction ray find something that nothing bumps into.
static func aim_box(n: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 << (FishSpot.LAYER - 1)
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position.y = size.y * 0.5
	body.add_child(cs)
	n.add_child(body)

# --- does it fit ------------------------------------------------------------

## The ground a piece covers: {to: world -> its own axes, half: half its size}.
static func area(p: Dictionary, x: float, z: float, yaw: float, size: float, pad: float) -> Dictionary:
	var f := PropKit.footprint(path_of(p), scale_of(p, size)) * 0.5
	if String(p.get("collide", "")) == "post":
		f = Vector2(0.175, 0.175)
	return {"to": Transform2D(-yaw, Vector2(x, z)).affine_inverse(), "half": f + Vector2(pad, pad)}

static func inside(a: Dictionary, at: Vector2) -> bool:
	var l: Vector2 = (a["to"] as Transform2D) * at
	return absf(l.x) < a["half"].x and absf(l.y) < a["half"].y

func _solids(skip: String) -> Array:
	var out: Array = []
	for uid: String in entries():
		var e: Dictionary = entries()[uid]
		var p := Village.piece(e["id"])
		if uid != skip and String(p.get("collide", "")) != "":
			out.append(area(p, e["x"], e["z"], e["yaw"], e["size"], PAD))
	return out

## Quick reasons, cheap enough for every frame. "" = fits.
func reason(p: Dictionary, x: float, z: float, yaw: float, size: float, skip: String = "") -> String:
	var at := Vector2(x, z)
	var f := PropKit.footprint(path_of(p), scale_of(p, size)) * 0.5
	var r := 0.4 if String(p.get("collide", "")) == "post" else minf(f.x, f.y)
	if at.distance_to(_terrain.village_center()) > _terrain.play_radius() - 1.0 - r:
		return "ไกลเกินไป"
	if not bool(p.get("water", false)) and _terrain.stream_distance(x, z) < _terrain.stream_half_width() + r + 0.3:
		return "ตรงนี้เป็นน้ำ"
	if (_off_houses.call(at, r) as Vector2).distance_to(at) > 0.01:
		return "ติดตัวบ้าน"
	if String(p.get("collide", "")) == "":
		return ""
	for q: Rect2 in _taken.call():
		if q.grow(minf(r, 0.6) - 0.4).has_point(at):
			return "มีของอยู่แล้ว"
	var mine := area(p, x, z, yaw, size, 0.0)
	for uid: String in entries():
		var e: Dictionary = entries()[uid]
		var other := Village.piece(e["id"])
		if uid != skip and String(other.get("collide", "")) != "" \
				and (inside(mine, Vector2(e["x"], e["z"])) or inside(area(other, e["x"], e["z"], e["yaw"], e["size"], 0.0), at)):
			return "มีของอยู่แล้ว"
	var near := area(p, x, z, yaw, size, 0.55)
	for w: Array in _keep:
		for i in 5:
			if inside(near, (w[0] as Vector2).lerp(w[1], i / 4.0)):
				return "%s ใช้ตรงนี้อยู่" % w[2]
	return ""

## The slower question, asked once: would it shut a villager in or out?
func blocks_way(p: Dictionary, x: float, z: float, yaw: float, size: float, skip: String = "") -> bool:
	if String(p.get("collide", "")) == "":
		return false
	return not _nav.still_joined(_solids(skip) + [area(p, x, z, yaw, size, PAD)], _stops)

func _refresh_nav() -> void:
	_nav.set_extra(_solids(""))

## The placed piece nearest to a spot on the ground, "" when none is close.
func piece_at(at: Vector2) -> String:
	var best := ""
	var best_d := 1.0
	for uid: String in entries():
		var e: Dictionary = entries()[uid]
		var a := area(Village.piece(e["id"]), e["x"], e["z"], e["yaw"], e["size"], 0.0)
		var l := ((a["to"] as Transform2D) * at).abs() - (a["half"] as Vector2)
		var d := Vector2(maxf(l.x, 0.0), maxf(l.y, 0.0)).length()
		if d < best_d:
			best_d = d
			best = uid
	return best

func node_of(uid: String) -> Node3D:
	return _nodes.get(uid)
