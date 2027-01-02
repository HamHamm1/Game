class_name FishingGear
extends Node
## What is seen while fishing: the rod in hand, line and float, and the fish that came up.
## FishingPanel says what happens; nothing here decides anything.

const DIR := "res://assets/meshes/fishing/"
const TIP := Vector3(0.0, 0.10, -2.35)      # of the rod, in its own axes
const LENGTH := {"ayu": 0.22, "masu": 0.40, "namazu": 0.50, "old_koi": 0.78}   # of the models
const REST := Vector3(0.34, -0.36, -0.42)

var pull: float = 0.0        # 0 = slack, 1 = something on the hook

var _camera: Camera3D
var _rod: Node3D
var _float: Node3D
var _line: MeshInstance3D
var _fish: Node3D
var _spot := Vector3.ZERO
var _bend: float = 0.0
var _in_water: bool = false
var _t: float = 0.0

func begin(camera: Camera3D, spot: Vector3) -> void:
	end()
	_camera = camera
	_spot = Vector3(spot.x, TerrainField.WATER_Y, spot.z)
	_rod = (load(DIR + "rod.glb") as PackedScene).instantiate()
	camera.add_child(_rod)
	_float = (load(DIR + "bobber.glb") as PackedScene).instantiate()
	_float.top_level = true
	camera.add_child(_float)
	_line = MeshInstance3D.new()
	_line.mesh = ImmediateMesh.new()
	_line.top_level = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.92, 0.92, 0.88)
	_line.material_override = m
	camera.add_child(_line)
	for n: Node3D in [_rod, _float]:
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_process(0.0)

func end() -> void:
	for n: Node in [_rod, _float, _line, _fish]:
		if is_instance_valid(n):
			n.queue_free()
	_rod = null
	_fish = null

func cast() -> void:
	_in_water = true
	if is_instance_valid(_fish):
		_fish.queue_free()
	_fish = null

func lift() -> void:
	_in_water = false
	pull = 0.0

## Held up to look at, side on, as large as it was caught.
func show_fish(id: String, metres: float) -> void:
	var n := (load(DIR + ("koi" if id == "old_koi" else id) + ".glb") as PackedScene).instantiate() as Node3D
	Sway.dress(DIR + ("koi" if id == "old_koi" else id) + ".glb", n)
	var far := 0.42 + metres * 1.15
	n.scale = Vector3.ONE * metres / float(LENGTH[id])
	n.position = Vector3(0.0, far * 0.17, -far)
	n.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	_camera.add_child(n)
	_fish = n

func _process(delta: float) -> void:
	if _rod == null:
		return
	_t += delta
	_bend = lerpf(_bend, pull, 1.0 - exp(-8.0 * delta))
	var shake := sin(_t * 23.0) * 0.012 * _bend
	_rod.position = REST + Vector3(0.0, 0.03 * _bend, 0.0)
	_rod.rotation = Vector3(0.16 + 0.16 * _bend + shake, 0.10 + sin(_t * 9.0) * 0.03 * _bend, 0.0)
	var tip := _rod.to_global(TIP)
	var at := tip + Vector3(0.0, -0.7, 0.0)
	if _in_water:
		at = _spot + Vector3(sin(_t * 7.0) * 0.06 * _bend, 0.012 + sin(_t * 2.1) * 0.008 - 0.16 * _bend, cos(_t * 5.0) * 0.06 * _bend)
	_float.visible = not is_instance_valid(_fish)
	_line.visible = _float.visible
	_float.global_position = at
	_float.global_basis = Basis(Vector3.RIGHT, sin(_t * 1.7) * 0.08).scaled(Vector3.ONE * 2.6)   # larger than life, to be seen
	var im := _line.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var sag := 0.35 * (1.0 - _bend) if _in_water else 0.0
	for i in 13:
		var k := i / 12.0
		im.surface_add_vertex(tip.lerp(at + Vector3(0.0, 0.26, 0.0), k) + Vector3(0.0, -sag * 4.0 * k * (1.0 - k), 0.0))
	im.surface_end()
