extends SceneTree
## Pictures of the OWNER'S trees from afar, for the woods on the mountains.
##   xvfb-run godot --path godot --rendering-method mobile -s "$PWD/tools/trees/portraits.gd" -- out.png
## Eight trees in two rows: pine x4, large cherry x2, small cherry x2. The light is flat;
## the woods are lit in backdrop_woods.gdshader.
const CELL := 256
func _initialize() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL * 2, CELL * 2); vp.transparent_bg = true; vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X
	root.add_child(vp)
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE; env.ambient_light_energy = 0.62; we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-62, -25, 0); sun.light_energy = 0.9; vp.add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1.0; cam.far = 20; vp.add_child(cam)
	cam.position = Vector3(0, 0.5 + 0.9, 5); cam.look_at(Vector3(0, 0.5, 0)); cam.rotation.x = -0.10; cam.position = Vector3(0, 0.5 + 0.5, 5)
	var kit: GDScript = load("res://src/world/prop_kit.gd")
	var out := Image.create(CELL * 4, CELL * 2, false, Image.FORMAT_RGBA8)
	var i := 0
	for t: Array in [["PINE_MID", 20], ["PINE_MID", 110], ["SAKURA_LARGE_MID", 0], ["SAKURA_SMALL_MID", 30],
			["PINE_MID", 200], ["PINE_MID", 290], ["SAKURA_LARGE_MID", 120], ["SAKURA_SMALL_MID", 200]]:
		var path: String = kit.get_script_constant_map()[t[0]]
		var f: Vector2 = kit.footprint(path, 1.0)
		var tall: float = kit.height(path, 1.0)
		var n: Node3D = kit.make(path, 0.94 / maxf(tall, maxf(f.x, f.y)))
		n.rotation_degrees.y = t[1]; vp.add_child(n)
		for m: ShaderMaterial in load("res://src/world/foliage.gd")._materials.values(): m.set_shader_parameter("wind", 0.0)   # standing still
		for k in 6: await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8); img.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i((i % 4) * CELL, i / 4 * CELL)); i += 1
		n.free()
	out.save_png(OS.get_cmdline_user_args()[0]); quit()
