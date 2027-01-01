class_name Smoke
extends CPUParticles3D
## Soft grey puffs: thin steam over a pot, or the smoke of a kitchen through its roof.

static var _look: StandardMaterial3D

func _init(size: float = 0.25, count: int = 8, rise: float = 0.35, seconds: float = 3.0) -> void:
	if _look == null:
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)])
		fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var puff := GradientTexture2D.new()
		puff.gradient = fade
		puff.fill = GradientTexture2D.FILL_RADIAL
		puff.fill_from = Vector2(0.5, 0.5)
		puff.fill_to = Vector2(1.0, 0.5)
		puff.width = 64
		puff.height = 64
		_look = StandardMaterial3D.new()
		_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_look.vertex_color_use_as_albedo = true
		_look.albedo_texture = puff
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mesh = q
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	amount = count
	lifetime = seconds
	local_coords = false
	direction = Vector3.UP
	spread = 12.0
	gravity = Vector3(0.05, 0.02, 0.03)
	initial_velocity_min = rise * 0.7
	initial_velocity_max = rise
	angle_max = 180.0
	emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emission_sphere_radius = size * 0.25
	scale_amount_min = size * 0.8
	scale_amount_max = size * 1.3
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(1, 2.6))
	scale_amount_curve = grow
	var thin := Gradient.new()
	thin.colors = PackedColorArray([Color(0.86, 0.86, 0.88, 0.0), Color(0.9, 0.9, 0.92, 0.5), Color(0.88, 0.88, 0.9, 0.0)])
	thin.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	color_ramp = thin
	emitting = false
