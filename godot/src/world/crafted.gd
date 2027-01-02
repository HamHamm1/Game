class_name Crafted
extends RefCounted
## Gives the furniture in assets/meshes/home its material (crafted.gdshader), one for each
## model, made from what the model brings.

static var _made: Dictionary = {}

static func dress(path: String, inst: Node3D) -> void:
	if not path.begins_with("res://assets/meshes/home/"):
		return
	for mi: MeshInstance3D in inst.find_children("main*", "MeshInstance3D", true, false):
		var old := mi.mesh.surface_get_material(0) as StandardMaterial3D
		if old == null or old.albedo_texture == null or old.normal_texture == null or old.roughness_texture == null:
			continue
		if not _made.has(path):
			var m := ShaderMaterial.new()
			m.shader = load("res://src/world/shaders/crafted.gdshader")
			m.set_shader_parameter("look", old.albedo_texture)
			m.set_shader_parameter("relief", old.normal_texture)
			m.set_shader_parameter("finish", old.roughness_texture)
			m.set_shader_parameter("grain", SoftShade.grain())
			m.set_shader_parameter("tall", mi.mesh.get_aabb().end.y)
			m.set_shader_parameter("glass", 1.0 if path.get_file() == "mirror.glb" else 0.0)
			_made[path] = m
		mi.material_override = _made[path]

## Gives a piece the daylight of the place where it stands.
static func light(n: Node3D, reach: float, from: Vector2) -> void:
	for mi: MeshInstance3D in n.find_children("main*", "MeshInstance3D", true, false):
		if mi.material_override is ShaderMaterial:
			mi.set_instance_shader_parameter("lit", Vector4(reach, from.x, from.y, 1.0))
