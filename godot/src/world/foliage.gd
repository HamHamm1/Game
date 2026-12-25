class_name Foliage
extends Node
## Makes the owner's plants move in the wind (foliage.gdshader). One material per
## species, shared by every copy. The node added by world_root feeds them the weather's
## wind and the player's position.

## species (file name) -> sway, flutter, part (metres)
const MOTION := {
	"grass_clump": [0.09, 0.012, 0.22],
	"flowers": [0.07, 0.012, 0.16],
	"sakura_large": [0.10, 0.018, 0.0],
	"sakura_small": [0.08, 0.016, 0.0],
	"pine": [0.07, 0.010, 0.0],
}

## The season's colours (SeasonFx): leaf, bloom, green, snow ...
static var season: Dictionary = {}:
	set(v):
		season = v
		for path: String in _materials:
			_colour(path)

static var _materials: Dictionary = {}

var _player: Node3D
var _wind: float = 0.3

## The moving material for a plant GLB with this mesh box, or null (rocks, props).
static func material_for(path: String, aabb: AABB) -> ShaderMaterial:
	var species := path.get_file().get_basename()
	# Only the vertex-coloured copies: the originals carry photo textures.
	if not MOTION.has(species) or not ("/lite/" in path or "/mid/" in path):
		return null
	if not _materials.has(path):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/world/shaders/foliage.gdshader")
		m.set_shader_parameter("base_y", aabb.position.y)
		m.set_shader_parameter("tall", aabb.size.y)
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
	var kind := "bloom" if "flowers" in path else "leaf"
	m.set_shader_parameter("petal", season[kind])
	m.set_shader_parameter("petal_mix", season[kind + "_mix"] if "sakura" in path or "flowers" in path else 0.0)
	m.set_shader_parameter("green", season["green"] if not "pine" in path else Color(1, 1, 1))
	m.set_shader_parameter("snow", season["snow"])
	m.set_shader_parameter("low", 1.0 if "grass" in path or "flowers" in path else 0.0)

func setup(player: Node3D) -> void:
	_player = player

func _process(delta: float) -> void:
	_wind = move_toward(_wind, 0.35 + 0.65 * clampf(WeatherManager.wind, 0.0, 1.0), delta * 0.1)
	for m: ShaderMaterial in _materials.values():
		m.set_shader_parameter("wind", _wind)
		if _player != null:
			m.set_shader_parameter("walker", _player.global_position)
