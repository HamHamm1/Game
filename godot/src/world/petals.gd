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

func setup(player: Node3D) -> void:
	_player = player

func _ready() -> void:
	var scene := (load(MESH) as PackedScene).instantiate()
	var mesh := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	# The model's own colour, brought up to the blossom's pink and never fully dark:
	# a speck this small reads as a fly otherwise.
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.albedo_color = Color(1.45, 1.25, 1.55)
	skin.emission_enabled = true
	skin.emission = Color(0.16, 0.09, 0.11)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = 1.0
	for i in POOL:
		var e := CPUParticles3D.new()
		e.mesh = mesh
		e.material_override = skin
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
	_tick -= delta
	if _tick > 0.0 or _player == null:
		return
	_tick = 0.7
	var want: Array[Node] = []
	if not _indoors:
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
