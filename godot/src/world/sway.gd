class_name Sway
extends RefCounted
## Gives the models that swim or flutter their moving material (sway.gdshader).

## file name -> shader parameters
const MOTION := {
	"koinobori": {"along": Vector3(1, 0, 0), "from": 0.12, "to": 1.7, "amount": 0.22, "waves": 4.0, "speed": 3.2, "lift": 0.6, "cloth": 1.0},
	"ayu": {"from": -0.08, "to": 0.13, "amount": 0.022, "waves": 16.0, "speed": 9.0},
	"masu": {"from": -0.14, "to": 0.24, "amount": 0.035, "waves": 9.0, "speed": 7.0},
	"namazu": {"from": -0.15, "to": 0.30, "amount": 0.055, "waves": 8.0, "speed": 5.0},
	"koi": {"from": -0.25, "to": 0.45, "amount": 0.075, "waves": 5.0, "speed": 4.0},
}

static var _made: Dictionary = {}   # path -> ShaderMaterial

static func dress(path: String, n: Node3D) -> void:
	var kind := path.get_file().get_basename()
	if not MOTION.has(kind):
		return
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not _made.has(path):
			var m := ShaderMaterial.new()
			m.shader = load("res://src/world/shaders/sway.gdshader")
			m.set_shader_parameter("skin", (mi.get_active_material(0) as BaseMaterial3D).albedo_texture)
			for k: String in MOTION[kind]:
				m.set_shader_parameter(k, MOTION[kind][k])
			_made[path] = m
		mi.material_override = _made[path]
