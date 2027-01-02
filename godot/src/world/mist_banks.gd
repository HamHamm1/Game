class_name MistBanks
extends MultiMeshInstance3D
## Mist over the stream and the low meadows (mist.gdshader), drawn in one go. Thick at dawn,
## thin in the evening, nearly none at noon; more on misty and rainy days. None on LOW.

const SHEETS := 34               # on HIGH; fewer where "vegetation" is thinner

var _mat := ShaderMaterial.new()
var _weather := 0.0

## How misty the hour is, 0..1.
static func of_hour(minute: int) -> float:
	var m := float(minute)
	var dawn := smoothstep(200.0, 320.0, m) * (1.0 - smoothstep(400.0, 560.0, m))
	var dusk := smoothstep(1000.0, 1110.0, m) * 0.45
	var small := (1.0 - smoothstep(200.0, 320.0, m)) * 0.45
	return maxf(maxf(dawn, maxf(dusk, small)), 0.06)

func _ready() -> void:
	_mat.shader = load("res://src/world/shaders/mist.gdshader")
	_mat.set_shader_parameter("grain", SoftShade.grain())
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Mirror.skip(self)
	WorldEvents.minute_passed.connect(func(_d: int, _m: int): _tell())

func lay(stream: PackedVector2Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var sheet := QuadMesh.new()
	sheet.center_offset = Vector3(0.0, 0.5, 0.0)
	multimesh.mesh = sheet
	multimesh.instance_count = SHEETS
	for i in SHEETS:
		var p := stream[int(fposmod(i * 0.618, 1.0) * (stream.size() - 1))]
		# Half of them lie on the water, the others have crept up the banks.
		if i % 2 == 1:
			p += Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(4.0, 20.0) * (1.0 if rng.randf() < 0.5 else -1.0))
		var y := maxf(GroundSampler.height_at(p.x, p.y), TerrainField.WATER_Y) - 0.15
		var size := Vector3(rng.randf_range(9.0, 15.0), rng.randf_range(1.5, 2.8), 1.0)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(size), Vector3(p.x, y, p.y)))
		multimesh.set_instance_custom_data(i, Color(rng.randf(), 0.0, 0.0))
	_tell()

func weather(mist: float, share: float) -> void:
	_weather = mist
	visible = share > 0.0
	if multimesh != null:
		multimesh.visible_instance_count = ceili(SHEETS * clampf(share, 0.0, 1.0))
	_tell()

func _tell() -> void:
	_mat.set_shader_parameter("amount", clampf(maxf(of_hour(TimeManager.minutes_into_day), _weather * 1.1), 0.0, 1.0))
