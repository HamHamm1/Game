class_name Foliage
extends Node
## Makes the owner's plants move in the wind (foliage.gdshader). One material per
## species, shared by every copy. The node added by world_root feeds them the weather's
## wind and the player's position.

## species (file name) -> sway, flutter, part (metres)
const MOTION := {
	"grass_clump": [0.09, 0.012, 0.22],
	"flowers": [0.07, 0.012, 0.16],
	"sakura_large": [0.66, 0.035, 0.0],
	"sakura_small": [0.50, 0.032, 0.0],
	"pine": [0.42, 0.018, 0.0],
}

const BLOSSOM := "res://assets/meshes/veg/spray_blossom.png"
const NEEDLES := "res://assets/meshes/veg/spray_needles.png"

## The season's colours (SeasonFx): leaf, bloom, green, snow ...
static var season: Dictionary = {}:
	set(v):
		season = v
		for path: String in _materials:
			_colour(path)

static var _materials: Dictionary = {}

var _player: Node3D
var _wind: float = 0.3

## The stones of the same owner set share the season and the rain (stone.gdshader).
const STONES := "river_rocks"

## Rain soaked in, 0..1 (SeasonFx).
static var wet: float = 0.0:
	set(v):
		wet = v
		for path: String in _materials:
			if STONES in path or path.ends_with("#body"):
				_materials[path].set_shader_parameter("wet", v)

## The material for a plant or stone GLB with this mesh box, or null (props).
## Trees have two: `part` is "body" or "sprays", the names in their GLB.
static func material_for(path: String, aabb: AABB, part: String = "") -> ShaderMaterial:
	var species := path.get_file().get_basename()
	# Only the vertex-coloured copies: the originals carry photo textures.
	if not (MOTION.has(species) or species == STONES) or not ("/lite/" in path or "/mid/" in path):
		return null
	if species == STONES and not _materials.has(path):
		var s := ShaderMaterial.new()
		s.shader = load("res://src/world/shaders/stone.gdshader")
		s.set_shader_parameter("grain", SoftShade.grain())
		s.set_shader_parameter("bumps", SoftShade.bumps())
		s.set_shader_parameter("water_y", TerrainField.WATER_Y)
		s.set_shader_parameter("wet", wet)
		_materials[path] = s
		_colour(path)
	if "sakura" in species or species == "pine":
		path += "#" + part
	if not _materials.has(path):
		var m := ShaderMaterial.new()
		if part == "sprays":
			m.shader = load("res://src/world/shaders/tree_sprays.gdshader")
			m.set_shader_parameter("spray", load(NEEDLES if species == "pine" else BLOSSOM))
		elif part == "body":
			m.shader = load("res://src/world/shaders/tree_wood.gdshader")
			m.set_shader_parameter("wet", wet)
			m.set_shader_parameter("wear_map", load(HouseGlow.WEAR))
			m.set_shader_parameter("wear_relief", load(HouseGlow.RELIEF))
			m.set_shader_parameter("grain", SoftShade.grain())
		else:
			m.shader = load("res://src/world/shaders/foliage.gdshader")
		m.set_shader_parameter("needles", 1.0 if species == "pine" else 0.0)
		m.set_shader_parameter("base_y", aabb.position.y)
		m.set_shader_parameter("tall", aabb.size.y)
		m.set_shader_parameter("wide", maxf(aabb.size.x, aabb.size.z) * 0.5)
		m.set_shader_parameter("low", 1.0 if species in ["grass_clump", "flowers"] else 0.0)
		m.set_shader_parameter("sway", MOTION[species][0])
		m.set_shader_parameter("flutter", MOTION[species][1])
		m.set_shader_parameter("part", MOTION[species][2])
		_materials[path] = m
		_colour(path)
	return _materials[path]

static func _colour(path: String) -> void:
	if season.is_empty():
		return
	var m: ShaderMaterial = _materials[path]
	m.set_shader_parameter("snow", season["snow"])
	if STONES in path:
		return
	var kind := "bloom" if "flowers" in path else "leaf"
	m.set_shader_parameter("petal", season[kind])
	m.set_shader_parameter("petal_mix", season[kind + "_mix"] if "sakura" in path or "flowers" in path else 0.0)
	m.set_shader_parameter("green", season["green"] if not "pine" in path else Color(1, 1, 1))

## The gust passing over a place now, 0..1: the wave of wind.gdshaderinc.
static func gust(at: Vector3) -> float:
	var t := Time.get_ticks_msec() * 0.001
	var along := at.x * 0.86 + at.z * 0.50
	var across := at.z * 0.86 - at.x * 0.50
	var a := sin(t * 1.25 - along * 0.20 + sin(across * 0.11 + t * 0.13) * 1.4)
	return lerpf(0.16, 1.0, smoothstep(-0.7, 1.4, a + sin(t * 0.37 - along * 0.07 + 1.3) * 0.6))

func setup(player: Node3D) -> void:
	_player = player

func _process(delta: float) -> void:
	_wind = move_toward(_wind, 0.35 + 0.65 * clampf(WeatherManager.wind, 0.0, 1.0), delta * 0.1)
	for m: ShaderMaterial in _materials.values():
		m.set_shader_parameter("wind", _wind)
		if _player != null:
			m.set_shader_parameter("walker", _player.global_position)
