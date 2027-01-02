class_name Mirror
extends SubViewport
## What the stream and the puddles reflect: the village, drawn once more, small, by a camera
## hanging upside down under the water. Only while there is water to be seen, and not on LOW.
## Shaders look a picture up by the direction the light comes from (mirror.gdshaderinc), so a
## picture one frame old, or a puddle a little higher than the stream, still fits.

const SKIPPED := 1 << 19            # render layer of what is left out: grass, the water itself
const COPIED: Array[StringName] = [&"ambient_light_color", &"ambient_light_energy", &"ambient_light_sky_contribution",
	&"background_mode", &"background_color", &"fog_enabled", &"fog_mode", &"fog_depth_begin", &"fog_depth_end", &"fog_depth_curve", &"fog_sun_scatter", &"fog_density", &"fog_light_color", &"fog_aerial_perspective"]

var height := TerrainField.WATER_Y  # of the water it is right for
var _eye := Camera3D.new()
var _env: Environment
var _world: Environment
var _player: Node3D
var _frame := 0
var _on := false

func setup(player: Node3D, world: Environment) -> void:
	_player = player
	_world = world

func _ready() -> void:
	process_priority = 100          # after the camera has moved
	render_target_update_mode = UPDATE_DISABLED
	_env = _world.duplicate() as Environment
	_env.sky = _world.sky
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR   # the picture is graded once, as a whole
	_env.tonemap_exposure = 1.0
	_env.adjustment_enabled = false
	_env.glow_enabled = false
	_env.ssao_enabled = false
	_eye.environment = _env
	_eye.cull_mask = 0xFFFFF & ~SKIPPED
	add_child(_eye)
	_eye.make_current()
	_show(false)

## Takes something out of the reflection.
static func skip(n: VisualInstance3D) -> void:
	n.layers = SKIPPED

## Where the camera stands, seen in water at height `y`. Turned so that it is a real camera
## again (a mirrored one would show every surface inside out).
static func below(from: Transform3D, y: float) -> Transform3D:
	var flip := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	return Transform3D(Basis(-flip.call(from.basis.x), flip.call(from.basis.y), flip.call(from.basis.z)),
		Vector3(from.origin.x, 2.0 * y - from.origin.y, from.origin.z))

func _process(_delta: float) -> void:
	var share := float(GraphicsManager.get_params()["mirror"])
	var cam := get_tree().root.get_camera_3d()
	if share <= 0.0 or cam == null or not _wanted(cam):
		if _on:
			_show(false)
		return
	_frame += 1
	if _on and _frame % int(GraphicsManager.get_params()["mirror_every"]) != 0:
		return
	var want := Vector2i(get_tree().root.get_visible_rect().size * share)
	if size != want:
		size = want
	mesh_lod_threshold = float(GraphicsManager.get_params()["lod_px"]) * 4.0      # small and rippled: coarse will do
	for k in COPIED:
		if _env.get(k) != _world.get(k):
			_env.set(k, _world.get(k))
	_eye.fov = minf(cam.fov * 1.12, 120.0)      # a margin for what ripples bring in
	_eye.keep_aspect = cam.keep_aspect
	_eye.near = cam.near
	_eye.far = cam.far
	_eye.global_transform = below(cam.global_transform.orthonormalized(), height)
	render_target_update_mode = UPDATE_ONCE
	RenderingServer.global_shader_parameter_set(&"mirror_view", _eye.get_camera_projection() * Projection(_eye.global_transform.affine_inverse()))
	if not _on:
		_show(true)

func _show(on: bool) -> void:
	_on = on
	if not on:
		render_target_update_mode = UPDATE_DISABLED
	RenderingServer.global_shader_parameter_set(&"mirror_on", 1.0 if on else 0.0)
	var picture := get_texture()
	TerrainBuilder.material().set_shader_parameter("mirror", picture)
	for m: MeshInstance3D in get_tree().get_nodes_in_group(&"stream_water"):
		(m.material_override as ShaderMaterial).set_shader_parameter("mirror", picture)

## Is there water in view? Sets the height of the nearest.
func _wanted(cam: Camera3D) -> bool:
	var region := get_tree().get_first_node_in_group(&"stream_region")
	if region == null or cam.global_position.x > 500.0:      # indoors
		return false
	var at := cam.global_position
	var w: Vector3 = region.nearest_stream(at)
	var puddles := float(TerrainBuilder.material().get_shader_parameter("wet")) > 0.1 and float(Seasons.season()["look"]["snow"]) < 0.5
	height = TerrainField.WATER_Y
	if puddles and Vector2(w.x - at.x, w.z - at.z).length() > 7.0:
		height = GroundSampler.height_at(at.x, at.z)
	return puddles or in_view(cam, region.STREAM)

static func in_view(cam: Camera3D, stream: PackedVector2Array) -> bool:
	for p in stream:
		if cam.is_position_in_frustum(Vector3(p.x, TerrainField.WATER_Y, p.y)):
			return true
	return false
