class_name WindowLight
extends Node3D
## Daylight through the windows of a house: a patch on the floor with the shadow of the
## lattice, a faint beam, and dust turning in it. Follows the sun: windows to the east are
## bright in the morning, those to the west in the evening. Draws no shadows, costs no light.

const SHADER := "res://src/world/shaders/sunbeam.gdshader"
## kind -> [sill, top, bars across per metre, bars along]
const KINDS := {"paper": [0.62, 1.88, 3.4, 4.0], "bars": [0.92, 1.88, 8.0, 1.0],
	"high": [2.1, 2.7, 5.0, 1.0], "round": [0.9, 1.9, 3.4, 4.0]}

var plan: HousePlan
var _panes: Array[Dictionary] = []     # {yaw, patch, beam}
var _dust: Array[CPUParticles3D] = []

func _ready() -> void:
	for w in plan.windows:
		var k: Array = KINDS[w["kind"]]
		var room: Rect2 = plan.rooms[plan.room_at(w["at"])]["rect"]
		var deep := room.size.y if is_zero_approx(sin(w["yaw"])) else room.size.x
		var reach := minf(0.5 + float(k[1]) * 1.05, deep - 0.3)
		var half := float(w["width"]) * 0.46
		var pane := Node3D.new()
		pane.position = Vector3(w["at"].x, 0.0, w["at"].y)
		pane.rotation.y = w["yaw"]
		add_child(pane)
		var patch := _skin(roundf(float(w["width"]) * float(k[2])), float(k[3]))
		var beam := _skin(0.0, 0.0)
		const FLOOR := 0.024          # over the mats
		_sheet(pane, patch, Vector3(-half, FLOOR, 0.12), Vector3(half, FLOOR, 0.12),
			Vector3(half * 1.15, FLOOR, reach), Vector3(-half * 1.15, FLOOR, reach))
		_sheet(pane, beam, Vector3(-half, k[1], 0.06), Vector3(half, k[1], 0.06),
			Vector3(half * 1.1, 0.03, reach), Vector3(-half * 1.1, 0.03, reach))
		for i in 3:
			var x := half * 0.7 * (i - 1)
			_sheet(pane, beam, Vector3(x, k[1], 0.06), Vector3(x, k[0], 0.06),
				Vector3(x * 1.1, 0.03, reach * 0.55), Vector3(x * 1.1, 0.03, reach))
		_panes.append({"yaw": w["yaw"], "patch": patch, "beam": beam})
		if GraphicsManager.preset_name() != "LOW":
			_dust.append(_motes(pane, Vector3(half, 0.5, reach * 0.35), Vector3(0.0, 0.95, reach * 0.45)))

static func _skin(across: float, along: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("lattice", across)
	m.set_shader_parameter("rails", along)
	return m

static func _sheet(pane: Node3D, m: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# In strips: one stretched quad would bend the pattern along its diagonal.
	const STEPS := 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in STEPS + 1:
		var t := float(i) / STEPS
		st.set_uv(Vector2(0.0, t))
		st.add_vertex(a.lerp(d, t))
		st.set_uv(Vector2(1.0, t))
		st.add_vertex(b.lerp(c, t))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.add_child(mi)

static func _motes(pane: Node3D, box: Vector3, at: Vector3) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.005, 0.005)
	e.mesh = quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.80, 0.70, 0.54)
	e.material_override = m
	e.amount = 16
	e.lifetime = 9.0
	e.preprocess = 9.0
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = box
	e.direction = Vector3.UP
	e.spread = 180.0
	e.gravity = Vector3(0.0, -0.002, 0.0)
	e.initial_velocity_min = 0.01
	e.initial_velocity_max = 0.05
	var curve := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.3, 1), Vector2(0.7, 1), Vector2(1, 0)]:
		curve.add_point(p)
	e.scale_amount_curve = curve
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.position = at
	pane.add_child(e)
	return e

## How much sun a window looking in along `yaw` gets at this minute, 0..1.
static func sun_through(yaw: float, minute: int) -> float:
	var sky := LightingProfile.exterior_at(minute)
	var going := Vector2(-sin(deg_to_rad(sky.sun_yaw_deg)), -cos(deg_to_rad(sky.sun_yaw_deg)))
	var into := Vector2(sin(yaw), cos(yaw))
	return 0.35 + 0.65 * maxf(going.dot(into), 0.0)

func update(minute: int) -> void:
	var day := 1.0 - NightLamps.strength(minute)
	var clear := 1.0 if WeatherManager.current_state() == WeatherTypes.State.CLEAR else 0.4
	var gold := Color(1.0, 0.82, 0.55).lerp(LightingProfile.exterior_at(minute).sun_color, 0.35)
	visible = day > 0.0
	for p in _panes:
		var k := day * clear * sun_through(p["yaw"], minute)
		for part: String in ["patch", "beam"]:
			var m: ShaderMaterial = p[part]
			m.set_shader_parameter("colour", gold)
			m.set_shader_parameter("strength", k * (0.75 if part == "patch" else 0.06))
	for e in _dust:
		e.emitting = day * clear > 0.5
