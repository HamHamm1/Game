class_name SkyDome
extends RefCounted
## Feeds the sky shader from the resolved LightingProfile + weather. Owned by
## RegionLightingController; writes only the sky material.

var _mat := ShaderMaterial.new()

func attach(env: Environment) -> void:
	_mat.shader = load("res://src/world/shaders/sky.gdshader")
	var fn := FastNoiseLite.new()
	fn.seed = 7
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	var img := fn.get_seamless_image(256, 256)
	img.generate_mipmaps()
	_mat.set_shader_parameter("noise_tex", ImageTexture.create_from_image(img))
	var sky := Sky.new()
	sky.sky_material = _mat
	# Only blurry reflections use this; one small layer a frame is enough.
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_sky_affect = 0.0

## 1 = an ordinary moon.
func set_moon(size: float) -> void:
	_mat.set_shader_parameter("moon", size)

func apply(p: LightingProfile, cover: float) -> void:
	var night := clampf((0.55 - p.sun_energy) / 0.35, 0.0, 1.0)
	# Overhead the open sky is a deeper blue than the haze near the ground.
	var clear := (1.0 - night) * (1.0 - cover * 0.7)
	_mat.set_shader_parameter("zenith", p.bg_color.lerp(Color(0.25, 0.40, 0.66), 0.66 * clear))
	_mat.set_shader_parameter("horizon", p.fog_color)
	_mat.set_shader_parameter("glow", p.sun_color)
	_mat.set_shader_parameter("cloud_lit", p.fog_color.lerp(p.sun_color, 0.40 * (1.0 - night)))
	_mat.set_shader_parameter("cloud_cover", cover)
	_mat.set_shader_parameter("night", night)
	_mat.set_shader_parameter("ground", Color(0.42, 0.36, 0.25) * clampf(p.sun_energy, 0.15, 1.0) * p.sun_color)
	var far := Color(0.16, 0.27, 0.34).lerp(Color(0.24, 0.20, 0.30), clampf((p.sun_color.r - p.sun_color.b) * 2.0, 0.0, 1.0))
	_mat.set_shader_parameter("hills", far.lerp(Color(0.025, 0.035, 0.07), night).lerp(p.fog_color * 0.6, cover * 0.45))
	_mat.set_shader_parameter("woods", Color(0.235, 0.30, 0.19).lerp(Color(0.30, 0.25, 0.18), clampf((p.sun_color.r - p.sun_color.b) * 1.5, 0.0, 1.0)).lerp(Color(0.03, 0.04, 0.06), night).lerp(p.fog_color * 0.6, cover * 0.4))
	_mat.set_shader_parameter("mist", lerpf(0.55, 0.90, cover))
	RenderingServer.global_shader_parameter_set(&"cloud_shade", (1.0 - night) * (1.0 - smoothstep(0.45, 0.8, cover)))
