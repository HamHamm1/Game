class_name ShadeMaps
extends RefCounted
## How much open sky each part of a model sees, worked out beforehand (tools/bake_shade.py):
## the phone renderer has no ambient occlusion of its own. Houses and things have one grey
## value for each vertex; villagers a picture laid out like their own texture.

const DIR := "res://assets/textures/shade/"
const ROW := 256           # values in a row of the picture

static func name_of(what: Resource) -> String:
	var file := what.resource_path.get_slice("::", 0)
	return ("mid_" if "/mid/" in file else "") + file.get_file().get_basename()

## The values for a mesh, or null if there are none or they belong to other vertices.
static func of_mesh(mesh: Mesh) -> Texture2D:
	if not mesh is ArrayMesh or mesh.get_surface_count() != 1:
		return null
	var t := _picture(name_of(mesh))
	return t if t != null and t.get_width() == ROW and t.get_height() == ceili(float((mesh as ArrayMesh).surface_get_array_len(0)) / ROW) else null

static func of_body(m: Material) -> Texture2D:
	return _picture(name_of(m))

static func _picture(id: String) -> Texture2D:
	var path := DIR + id + ".png"
	return load(path) as Texture2D if not id.is_empty() and ResourceLoader.exists(path) else null
