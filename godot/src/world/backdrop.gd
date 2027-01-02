class_name Backdrop
extends Node3D
## The mountains, woods and the valley of the stream around the village: scenery only. The
## ground to walk on is no larger than before, and nothing here has a body. Seen behind
## everything (backdrop.gdshaderinc), at any view distance.

const DIR := "res://assets/meshes/backdrop/"

static var _land: ShaderMaterial
static var _woods: ShaderMaterial

static func _make() -> void:
	if _land != null:
		return
	_land = ShaderMaterial.new()
	_land.shader = load("res://src/world/shaders/backdrop_land.gdshader")
	_land.set_shader_parameter("land", load(DIR + "land.png"))
	_land.set_shader_parameter("grain", SoftShade.grain())
	_land.set_shader_parameter("grass", load(TerrainBuilder.TEXROOT + TerrainBuilder.TEX[0]))
	_woods = ShaderMaterial.new()
	_woods.shader = load("res://src/world/shaders/backdrop_woods.gdshader")
	_woods.set_shader_parameter("trees", load(DIR + "trees.png"))

func _ready() -> void:
	_make()
	var scene := (load(DIR + "mountains.glb") as PackedScene).instantiate()
	add_child(scene)
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _land if mi.name == &"land" else _woods
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 16000.0       # the shader decides how far it is
		if mi.name == &"woods_more":
			GraphicsManager.changed.connect(_thin.bind(mi))
			_thin(mi)
	WorldEvents.location_entered.connect(func(_p: String): hide())
	WorldEvents.location_exited.connect(show)

static func _thin(mi: MeshInstance3D) -> void:
	mi.visible = float(GraphicsManager.get_params()["vegetation"]) > 0.5

static func season(look: Dictionary) -> void:
	_make()
	for m: ShaderMaterial in [_land, _woods]:
		m.set_shader_parameter("snow", look["snow"])
		m.set_shader_parameter("petal", look["leaf"])
		m.set_shader_parameter("petal_mix", look["leaf_mix"])
		m.set_shader_parameter("green", look["green"])
	_land.set_shader_parameter("ground_tint", look["ground"])

## The haze of the sky (SkyDome).
static func air(p: LightingProfile, cover: float, night: float) -> void:
	_make()
	var to_sun := Basis.from_euler(Vector3(deg_to_rad(p.sun_pitch_deg), deg_to_rad(p.sun_yaw_deg), 0.0)).z
	var blue := Color(0.50, 0.62, 0.76).lerp(p.fog_color, 0.55 + 0.45 * cover)
	for m: ShaderMaterial in [_land, _woods]:
		m.set_shader_parameter("air", blue.lerp(p.fog_color, night))
		m.set_shader_parameter("glow", p.sun_color)
		m.set_shader_parameter("mist", lerpf(0.45, 0.9, cover))
		m.set_shader_parameter("to_sun", to_sun)
		m.set_shader_parameter("low_sun", (1.0 - smoothstep(0.08, 0.5, to_sun.y)) * (1.0 - night))

## Misty air (RegionLightingController), in step with the fog in the village.
static func thicken(by: float) -> void:
	_make()
	for m: ShaderMaterial in [_land, _woods]:
		m.set_shader_parameter("thick", by)
