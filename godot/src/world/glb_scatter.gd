class_name GlbScatter
extends RefCounted
## Dense planting of an owner GLB on a phone: one shared mesh + material per
## species, GPU-instanced into per-tile MultiMeshInstance3D chunks, each with a
## visibility_range so distant chunks are not drawn at all. The caller chooses the
## positions; this never creates geometry of its own.

static var _cache: Dictionary = {}   # path -> {mesh, mat, aabb}

static func _extract(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var data: Dictionary = {}
	var packed := load(path) as PackedScene
	if packed != null:
		var inst := packed.instantiate()
		var mi := _find_mesh(inst)
		if mi != null:
			data = {"mesh": mi.mesh, "mat": mi.get_active_material(0), "aabb": mi.get_aabb()}
		inst.queue_free()
	_cache[path] = data
	return data

static func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var r := _find_mesh(c)
		if r != null:
			return r
	return null

## Build chunked MultiMesh tiles of `path` from ready world transforms (feet at the
## given origins). `tints` (one per transform) multiplies the model's colour, so a
## meadow isn't one flat green. Tiles past `lod_end` are not drawn.
static func from_points(path: String, xforms: Array[Transform3D], tints: PackedColorArray,
		tile: float, lod_end: float) -> Node3D:
	var root := Node3D.new()
	root.name = "GlbScatter"
	var d := _extract(path)
	if d.is_empty():
		push_error("GlbScatter: no mesh in '%s'" % path)
		return root
	var aabb: AABB = d["aabb"]
	var base := Vector3(-(aabb.position.x + aabb.size.x * 0.5),
		-aabb.position.y - float(PropKit.base_of(path)["sink"]),
		-(aabb.position.z + aabb.size.z * 0.5))
	# Kept for tests/tools: a headless MultiMesh cannot be read back.
	var feet := PackedVector2Array()
	for t in xforms:
		feet.append(Vector2(t.origin.x, t.origin.z))
	root.set_meta("feet", feet)
	var tiles := {}   # Vector2i -> Array of indices
	for i in xforms.size():
		var o := xforms[i].origin
		var key := Vector2i(floori(o.x / tile), floori(o.z / tile))
		if not tiles.has(key):
			tiles[key] = []
		tiles[key].append(i)
	for key: Vector2i in tiles:
		var ids: Array = tiles[key]
		var centre := Vector3((key.x + 0.5) * tile, 0.0, (key.y + 0.5) * tile)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = d["mesh"]
		mm.instance_count = ids.size()
		for k in ids.size():
			var t := xforms[ids[k]]
			t.origin += t.basis * base - centre
			mm.set_instance_transform(k, t)
			mm.set_instance_color(k, tints[ids[k]])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.position = centre
		mmi.material_override = Foliage.material_for(path, aabb)
		mmi.visibility_range_end = lod_end
		mmi.visibility_range_end_margin = lod_end * 0.2
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)
	return root
