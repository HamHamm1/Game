class_name SeasonFx
extends Node3D
## Shows the season on what is already there: recolours the owner's plants and ground
## through their shaders, lays age and snow on houses and things, thins the grass in winter, and brings out
## fireflies, embers and the festival moon. Adds no new models.

const FIRE := Vector3(0.5, 0.0, 3.4)       # the hearth
const SKIN := "res://src/world/shaders/weathered.gdshader"
const FADE := 0.25                          # of the way per second

var _player: Node3D
var _look: Dictionary = {}
var _tick: float = 0.0
var _flies: CPUParticles3D
var _embers: CPUParticles3D
var _twins: Dictionary = {}                # original material -> its weathered twin
var _dressed: Variant                        # the region whose models wear them
var _cover: float = -1.0
var _indoors: bool = false
var _wet: float = -1.0                     # how soaked the ground is, 0..1

func setup(player: Node3D) -> void:
	_player = player

func _ready() -> void:
	_flies = _specks(Color(0.75, 1.0, 0.25), 26, Vector3(7, 0.7, 4), Vector3(0, 0.02, 0), 5.0, 0.07)
	_embers = _specks(Color(1.0, 0.42, 0.10), 40, Vector3(0.3, 0.1, 0.3), Vector3(0.1, 0.5, 0.05), 2.6, 0.055)
	_embers.position = FIRE + Vector3(0, GroundSampler.height_at(FIRE.x, FIRE.z) + 0.55, 0)
	WorldEvents.game_loaded.connect(snap)
	WorldEvents.time_skipped.connect(func(): snap.call_deferred())
	WorldEvents.placed_changed.connect(func(_u: String): _dress.call_deferred())
	GraphicsManager.changed.connect(_age)
	_age()
	WorldEvents.location_entered.connect(func(_p: String): _indoors = true)
	WorldEvents.location_exited.connect(func(): _indoors = false)
	snap()

## Glowing motes: the owner's petal, very small.
func _specks(color: Color, amount: int, box: Vector3, pull: Vector3, life: float, size: float) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	e.mesh = Petals.petal_mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color * 1.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	e.material_override = m
	e.amount = amount
	e.lifetime = life
	e.randomness = 0.8
	e.local_coords = false
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = box
	e.direction = Vector3.UP
	e.spread = 180.0
	e.initial_velocity_min = 0.08
	e.initial_velocity_max = 0.35
	e.gravity = pull
	e.angular_velocity_max = 90.0
	e.scale_amount_min = size * 0.7
	e.scale_amount_max = size
	var curve := Curve.new()                # they fade in and out by size
	for p: Vector2 in [Vector2(0, 0), Vector2(0.2, 1), Vector2(0.5, 0.35), Vector2(0.7, 1), Vector2(1, 0)]:
		curve.add_point(p)
	e.scale_amount_curve = curve
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.emitting = false
	add_child(e)
	return e

## Be in the right season at once.
func snap() -> void:
	_wet = -1.0
	_look = _target()
	_apply()

static func _target() -> Dictionary:
	var out := {}
	for k: String in Seasons.season()["look"]:
		var v: Variant = Seasons.season()["look"][k]
		out[k] = Color(v[0], v[1], v[2]) if v is Array else float(v)
	return out

func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.25
	_soak(0.25)
	var want := _target()
	if want != _look:
		for k: String in want:
			var next: Variant = lerp(_look[k], want[k], FADE)
			_look[k] = want[k] if _near(next, want[k]) else next
		_apply()
	elif not is_instance_valid(_dressed) or _dressed != get_tree().get_first_node_in_group(&"stream_region"):
		_dress()
	_particles()

## Rain darkens the ground within half a minute; the sun needs a few to dry it.
func _soak(delta: float) -> void:
	var rain := 0.0 if Seasons.is_snowing() else WeatherManager.fx_spec().rain
	var want := 1.0 if rain > 0.0 else 0.0
	var next := want if _wet < 0.0 else move_toward(_wet, want, delta * (0.035 if want > _wet else 0.006))
	if not is_equal_approx(next, _wet):
		_wet = next
		TerrainBuilder.material().set_shader_parameter("wet", next)
		Foliage.wet = next
		for m: ShaderMaterial in _twins.values():
			m.set_shader_parameter("wet", next)
	TerrainBuilder.material().set_shader_parameter("rain", clampf(rain, 0.0, 1.0))
	for m: MeshInstance3D in get_tree().get_nodes_in_group(&"stream_water"):
		(m.material_override as ShaderMaterial).set_shader_parameter("rain", clampf(rain, 0.0, 1.0))

static func _near(a: Variant, b: Variant) -> bool:
	if a is Color:
		return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.01
	return absf(a - b) < 0.01

func _apply() -> void:
	Foliage.season = _look
	Backdrop.season(_look)
	var ground := TerrainBuilder.material()
	ground.set_shader_parameter("snow", _look["snow"])
	ground.set_shader_parameter("ground_tint", _look["ground"])
	for m: ShaderMaterial in _twins.values():
		m.set_shader_parameter("snow", _look["snow"])
	if not is_instance_valid(_dressed):
		_dress()
	if not is_equal_approx(_cover, _look["cover"]):
		_cover = _look["cover"]
		for mmi: MultiMeshInstance3D in get_tree().get_nodes_in_group(GlbScatter.GROUP):
			var n := mmi.multimesh.instance_count
			mmi.multimesh.visible_instance_count = -1 if _cover >= 1.0 else int(n * _cover)

func _particles() -> void:
	if _player == null:
		return
	var out := not _indoors and GraphicsManager.preset_name() != "LOW"
	var dark := NightLamps.strength(TimeManager.minutes_into_day) > 0.4
	var region := get_tree().get_first_node_in_group(&"stream_region")
	_flies.emitting = out and dark and bool(Seasons.season().get("fireflies", false)) and region != null
	if _flies.emitting:
		var w: Vector3 = region.nearest_stream(_player.global_position)
		_flies.global_position = Vector3(w.x, w.y + 1.3, w.z - 1.5)
	_embers.emitting = not _indoors and Seasons.is_glowing() and bool(Seasons.season()["festival"].get("embers", false))

# --- age and snow on houses and props -----------------------------------------

## Swap each model's material for a twin that ages it (weathered.gdshader) and whitens what
## faces the sky: one pass as before. May be called again when something new stands there.
func _dress() -> void:
	var region := get_tree().get_first_node_in_group(&"stream_region") if is_inside_tree() else null
	if region == null:
		return
	_dressed = region
	for mi: MeshInstance3D in region.find_children("*", "MeshInstance3D", true, false):
		var plinth := mi.material_override == MaterialLibrary.get_mat(&"stone")
		if plinth:
			mi.material_override = null
			mi.set_surface_override_material(0, MaterialLibrary.get_mat(&"stone"))
		if mi.material_override != null or mi.mesh == null or _is_person(mi) or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			if m.albedo_texture == null and not m.vertex_color_use_as_albedo and m != MaterialLibrary.get_mat(&"stone"):
				continue
			mi.set_surface_override_material(i, _twin(m, ShadeMaps.of_mesh(mi.mesh)))
			var at := mi.global_position
			mi.set_instance_shader_parameter("ground", GroundSampler.height_at(at.x, at.z))
			var roofed := (mi.global_transform.basis * mi.mesh.get_aabb().size).abs().y > 3.0
			mi.set_instance_shader_parameter("eaves", 1.0 if roofed or plinth else 0.0)

## LOW keeps the houses as the models came.
func _age() -> void:
	TerrainBuilder.material().set_shader_parameter("relief", 0.0 if GraphicsManager.preset_name() == "LOW" else 1.0)
	for m: ShaderMaterial in _twins.values():
		m.set_shader_parameter("worn", 0.0 if GraphicsManager.preset_name() == "LOW" else 1.0)

static func _is_person(n: Node) -> bool:
	while n != null:
		if n is NpcPrototype:
			return true
		n = n.get_parent()
	return false

func _twin(m: BaseMaterial3D, sky: Texture2D = null) -> ShaderMaterial:
	var key := [m, sky]      # a lighter copy of a model shares its material, not its vertices
	if not _twins.has(key):
		var s := ShaderMaterial.new()
		s.shader = load(SKIN)
		s.set_shader_parameter("wear_map", load(HouseGlow.WEAR))
		s.set_shader_parameter("wear_relief", load(HouseGlow.RELIEF))
		s.set_shader_parameter("laid", 1.0 if m.albedo_texture == null and not m.vertex_color_use_as_albedo else 0.0)
		s.set_shader_parameter("worn", 0.0 if GraphicsManager.preset_name() == "LOW" else 1.0)
		s.set_shader_parameter("tex", m.albedo_texture)
		s.set_shader_parameter("tint", m.albedo_color)
		s.set_shader_parameter("open_sky", sky)
		s.set_shader_parameter("canopy", 1.5 if "parasol" in m.resource_path else 0.0)
		s.set_shader_parameter("has_sky", 1.0 if sky != null else 0.0)
		s.set_shader_parameter("painted", 1.0 if m.vertex_color_use_as_albedo else 0.0)
		s.set_shader_parameter("bumps", m.normal_texture)
		s.set_shader_parameter("bump_depth", m.normal_scale if m.normal_enabled else 0.0)
		s.set_shader_parameter("rough_tex", m.roughness_texture)
		s.set_shader_parameter("rough", m.roughness)
		s.set_shader_parameter("snow", _look["snow"])
		s.set_shader_parameter("wet", maxf(_wet, 0.0))
		_twins[key] = s
	return _twins[key]
