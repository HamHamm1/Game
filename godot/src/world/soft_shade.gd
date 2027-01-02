class_name SoftShade
extends RefCounted
## The dark patch under furniture and feet (soft_shade.gdshader), and the two small
## pictures of noise that stones and water share.

const SHADER := "res://src/world/shaders/soft_shade.gdshader"

static var _mats: Dictionary = {}
static var _quad: PlaneMesh
static var _grain: ImageTexture
static var _bumps: ImageTexture

## A patch `size` metres wide and deep, to lie on the floor under something.
static func under(size: Vector2, strength: float, oval: bool = false) -> MeshInstance3D:
	var key := [snappedf(strength, 0.05), oval]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER)
		m.set_shader_parameter("strength", key[0])
		m.set_shader_parameter("oval", oval)
		m.render_priority = -1
		_mats[key] = m
	if _quad == null:
		_quad = PlaneMesh.new()
		_quad.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.name = "SoftShade"
	mi.mesh = _quad
	mi.scale = Vector3(size.x, 1.0, size.y)
	mi.material_override = _mats[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func grain() -> ImageTexture:
	if _grain == null:
		_grain = _noise(false)
	return _grain

static func bumps() -> ImageTexture:
	if _bumps == null:
		_bumps = _noise(true)
	return _bumps

static func _noise(as_normals: bool) -> ImageTexture:
	var fn := FastNoiseLite.new()
	fn.seed = 31
	fn.frequency = 0.022
	fn.fractal_octaves = 4
	var img := fn.get_seamless_image(256, 256)
	if as_normals:
		img.convert(Image.FORMAT_RGBA8)
		img.bump_map_to_normal_map(6.0)
	img.generate_mipmaps(as_normals)
	return ImageTexture.create_from_image(img)
