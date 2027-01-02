class_name HouseGlow
extends RefCounted
## What the inside of a house is made of. Two shining papers: the windows, bright by day,
## and the lamps, lit at night; HouseInterior keeps them up to date. And the surfaces all
## houses share (tools/furniture/surfaces.py): each house tints them by its corner colours.

const HALO := &"lamp_halo"
const PHOTOS := "res://assets/textures/house/"

## kind -> [roughness, relief, mirrors windows, patina]
const SURFACES := {"wood": [0.55, 0.6, 0.8, 0.24], "plaster": [0.95, 0.9, 0.0, 0.16], "tatami": [0.8, 0.9, 0.16, 0.16],
	"earth": [0.95, 1.0, 0.0, 0.30], "stone": [0.7, 1.0, 0.25, 0.25], "cloth": [1.0, 0.6, 0.0, 0.10], "fusuma": [0.75, 0.5, 0.0, 0.06]}
## kind -> how it ages: [cracks, damp and soot, dust, scratches and tread]
const AGE := {"wood": [0.25, 0.25, 0.7, 1.0], "plaster": [0.85, 1.0, 0.0, 0.0], "tatami": [0.0, 0.0, 0.25, 0.3],
	"earth": [0.7, 0.2, 0.8, 0.0], "stone": [0.9, 0.5, 0.8, 0.3], "cloth": [0.0, 0.15, 0.3, 0.0], "fusuma": [0.0, 0.25, 0.0, 0.0]}
const WEAR := "res://assets/textures/fx/wear.png"
const RELIEF := "res://assets/textures/fx/wear_relief.png"
const MUTE := {"wood": 0.74, "plaster": 0.80, "tatami": 0.76, "earth": 0.75, "stone": 0.8, "cloth": 0.8, "fusuma": 0.72}
const DAY := &"house_day"

static var _window: ShaderMaterial
static var _lamp: ShaderMaterial

static func window() -> ShaderMaterial:
	if _window == null:
		_window = ShaderMaterial.new()
		_window.shader = load("res://src/world/shaders/window_paper.gdshader")
		_window.set_shader_parameter("leaves", load(PHOTOS + "leaves.jpg"))
		_window.set_shader_parameter("grain", SoftShade.grain())
	return _window

static func lamp() -> ShaderMaterial:
	if _lamp == null:
		_lamp = ShaderMaterial.new()
		_lamp.shader = load("res://src/world/shaders/lamp_paper.gdshader")
		_lamp.set_shader_parameter("grain", SoftShade.grain())
	return _lamp

## The surfaces of one house; its floors know its windows.
static func surfaces(plan: HousePlan) -> Dictionary:
	var at: Array[Vector4] = []
	var into: Array[Vector4] = []
	var room: Array[Vector4] = []
	for w in plan.windows:
		if at.size() == 8:
			break
		var k: Array = WindowLight.KINDS[w["kind"]]
		var r: Rect2 = plan.rooms[plan.room_at(w["at"])]["rect"]
		at.append(Vector4(w["at"].x, (k[0] + k[1]) * 0.5, w["at"].y, float(w["width"]) * 0.5))
		into.append(Vector4(sin(w["yaw"]), cos(w["yaw"]), (k[1] - k[0]) * 0.5, 1.0))
		room.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	var out := {}
	for kind: String in SURFACES:
		var v: Array = SURFACES[kind]
		var m := ShaderMaterial.new()
		m.shader = load("res://src/world/shaders/room.gdshader")
		m.set_shader_parameter("look", load(PHOTOS + kind + ".jpg"))
		m.set_shader_parameter("relief", load(PHOTOS + kind + "_normal.png"))
		m.set_shader_parameter("grain", SoftShade.grain())
		m.set_shader_parameter("rough", v[0])
		m.set_shader_parameter("depth", v[1])
		m.set_shader_parameter("polish", v[2] if GraphicsManager.preset_name() != "LOW" else 0.0)
		m.set_shader_parameter("wear", v[3])
		m.set_shader_parameter("mute", MUTE[kind])
		var a: Array = AGE[kind]
		m.set_shader_parameter("wear_map", load(WEAR))
		m.set_shader_parameter("wear_relief", load(RELIEF))
		m.set_shader_parameter("worn", 0.0 if GraphicsManager.preset_name() == "LOW" else 1.0)
		m.set_shader_parameter("gold", 1.0 if kind == "fusuma" else 0.0)
		m.set_shader_parameter("age", Vector4(a[0], a[1], a[2], a[3]))
		m.set_shader_parameter("house", Vector2(absi(Homes.here.hash()) % 97, absi(Homes.here.hash()) % 89) * 0.37)
		m.set_shader_parameter("panes", at.size())
		m.set_shader_parameter("pane_at", at)
		m.set_shader_parameter("pane_in", into)
		m.set_shader_parameter("pane_room", room)
		out[kind] = m
	return out

static var _halo: ShaderMaterial

## The glow in the air around a lamp, `size` metres across; only there once lamps are lit.
static func halo(size: float) -> MeshInstance3D:
	if _halo == null:
		_halo = ShaderMaterial.new()
		_halo.shader = load("res://src/world/shaders/halo.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = quad
	mi.scale = Vector3.ONE * size
	mi.material_override = _halo
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	mi.add_to_group(HALO)
	return mi

static func _grey() -> float:
	return 0.0 if WeatherManager.current_state() == WeatherTypes.State.CLEAR else 1.0

static func update(minute: int) -> void:
	var night := NightLamps.strength(minute)
	var sky := LightingProfile.exterior_at(minute)
	var gold := Color(1.0, 0.90, 0.74).lerp(sky.sun_color, 0.6)
	window().set_shader_parameter("light", Color(0.97, 0.94, 0.86).lerp(gold, 0.6).lerp(Color(0.17, 0.20, 0.30), night))
	window().set_shader_parameter("day", 1.0 - night)
	RenderingServer.global_shader_parameter_set(DAY, Vector4(gold.r, gold.g, gold.b, (1.0 - night) * (1.0 - 0.3 * _grey())))
	lamp().set_shader_parameter("light", Color(0.86, 0.81, 0.70).lerp(Color(1.0, 0.80, 0.50) * 1.25, night))
	lamp().set_shader_parameter("lit", night)
	if _halo != null:
		_halo.set_shader_parameter("strength", night)
		for h: Node3D in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(HALO):
			h.visible = night > 0.0
