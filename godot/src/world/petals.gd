class_name Petals
extends Node3D
## Petals drifting down from the cherry trees nearest the player. The petal is a piece
## of the owner's flower model (tools/make_petal.py). Trees join the group with their
## canopy as metadata; a small pool of emitters moves between them.

const GROUP := &"sakura"
const POOL := 3
const MESH := "res://assets/meshes/veg/lite/petal.glb"

var _player: Node3D
var _emitters: Array[CPUParticles3D] = []
var _trees: Array[Node3D] = []
var _tick: float = 0.0
var _indoors: bool = false
var _skin: StandardMaterial3D
static var _mesh: Mesh

static func petal_mesh() -> Mesh:
	if _mesh == null:
		var scene := (load(MESH) as PackedScene).instantiate()
		_mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	return _mesh

## The model's own colour, brought up by `tint` and never fully dark: a speck this
## small reads as a fly otherwise.
static func skin(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	m.emission_enabled = true
	m.emission = tint * 0.11
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	return m

func setup(player: Node3D) -> void:
	_player = player

func _ready() -> void:
	_skin = skin(Color.WHITE)
	for i in POOL:
		var e := CPUParticles3D.new()
		e.mesh = petal_mesh()
		e.material_override = _skin
		e.amount = 34
		e.lifetime = 6.5
		e.randomness = 0.6
		e.local_coords = false
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		e.direction = Vector3(0.86, -0.4, 0.5)
		e.spread = 50.0
		e.initial_velocity_min = 0.1
		e.initial_velocity_max = 0.45
		e.gravity = Vector3(0.05, -0.13, 0.03)
		e.damping_min = 0.02
		e.damping_max = 0.06
		e.angle_min = -180.0
		e.angle_max = 180.0
		e.angular_velocity_min = -120.0
		e.angular_velocity_max = 120.0
		e.particle_flag_rotate_y = true
		e.scale_amount_min = 0.05
		e.scale_amount_max = 0.085
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.emitting = false
		add_child(e)
		_emitters.append(e)
		_trees.append(null)
	WorldEvents.location_entered.connect(func(_p: String): _indoors = true)
	WorldEvents.location_exited.connect(func(): _indoors = false)

func _process(delta: float) -> void:
	for e in _emitters:                       # a gust carries them off sideways
		var g := Foliage.gust(e.global_position) * (0.5 + WeatherManager.wind)
		e.gravity = Vector3(0.03 + 0.62 * g, -0.15 + 0.07 * g, 0.02 + 0.36 * g)
	_tick -= delta
	if _tick > 0.0 or _player == null:
		return
	_tick = 0.7
	var want: Array[Node] = []
	var drift: Array = Seasons.season().get("drift", [])   # nothing falls in summer and winter
	if not drift.is_empty():
		_skin.albedo_color = Color(drift[0], drift[1], drift[2]) * 0.8
		_skin.emission = _skin.albedo_color * 0.11
	if not _indoors and not drift.is_empty():
		want = get_tree().get_nodes_in_group(GROUP)
	var at := _player.global_position
	var nearer := func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at)
	want.sort_custom(nearer)
	want.resize(mini(want.size(), 1 if GraphicsManager.preset_name() == "LOW" else POOL))
	# A tree that stays wanted keeps its emitter, so its petals never jump.
	for i in POOL:
		if _trees[i] != null and _trees[i] in want:
			want.erase(_trees[i])
		else:
			_trees[i] = null
	for i in POOL:
		if _trees[i] == null and not want.is_empty():
			_trees[i] = want.pop_front()
			var top: Vector3 = _trees[i].get_meta("canopy")   # radius, height, radius
			_emitters[i].global_position = _trees[i].global_position + Vector3(0, top.y * 0.62, 0)
			_emitters[i].emission_box_extents = Vector3(top.x * 0.75, top.y * 0.16, top.z * 0.75)
		_emitters[i].emitting = _trees[i] != null
