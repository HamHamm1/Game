extends SceneTree
## Writes the vertices of model files as the game sees them, for tools/bake_shade.py.
##   godot --headless --path godot -s $PWD/tools/dump_meshes.gd -- <folder> res://a.glb res://b.glb

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(1, args.size()):
		var n := (load(args[i]) as PackedScene).instantiate()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
			if mi.name == "glow" or mi.mesh.get_surface_count() != 1:
				continue
			var a := mi.mesh.surface_get_arrays(0)
			var f := FileAccess.open(args[0] + "/" + ShadeMaps.name_of(mi.mesh) + ".bin", FileAccess.WRITE)
			f.store_32((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			f.store_32((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size())
			f.store_buffer((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
			f.store_buffer((a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
			f.store_buffer((a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
			print("DUMP ", ShadeMaps.name_of(mi.mesh))
		n.free()
	quit()
