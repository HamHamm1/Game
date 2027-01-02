class_name HouseInterior
extends Node3D
## The inside of a house: which one is Homes.here. The model of its plan (HousePlan), simple walls to bump
## into, the door out, the furniture (RoomPieces) and whoever is in (HousePeople).

## Lighting-profile tag read by RegionLightingController (M2.2).
@export var lighting_category: StringName = &"residential"

var pieces: RoomPieces
var plan: HousePlan
var people: HousePeople

var _home: Dictionary
var _daylight: Array[OmniLight3D] = []
var _sunlight: WindowLight
var _mirrors: RoomMirrors
var _tick: float = 0.0
var _leaving: bool = false

func _ready() -> void:
	_home = Homes.get_one(Homes.here)
	plan = Homes.plan(Homes.here)
	var h := plan.size * 0.5
	var inst := (load(plan.model()) as PackedScene).instantiate() as Node3D
	add_child(inst)
	var made_of := HouseGlow.surfaces(plan)
	var shade := RoomShade.new(plan)
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("glow"):
			mi.material_override = HouseGlow.window()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.material_override = made_of[String(mi.name)]
			if String(mi.name) in ["tatami", "earth", "stone", "wood"]:
				shade.learn(mi.mesh)
			if mi.name != &"plaster":      # the walls are enough to keep light in its room
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for d in plan.lights:   # what falls in through the paper
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.95, 0.86)
		l.omni_range = d["reach"]
		l.shadow_enabled = false
		l.omni_attenuation = 1.2
		l.position = Vector3(d["at"].x, 1.5, d["at"].y)
		add_child(l)
		_daylight.append(l)
	# The furniture throws real shadows from the brightest window only.
	if not _daylight.is_empty() and GraphicsManager.get_params()["shadows"]:
		var main: OmniLight3D = _daylight.reduce(func(a, b): return a if a.omni_range >= b.omni_range else b)
		main.shadow_enabled = true
		main.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		main.shadow_blur = 2.0
		main.shadow_bias = 0.25
		main.shadow_normal_bias = 3.0
		main.shadow_opacity = 0.8

	const T := 0.5
	var tall := plan.height
	_wall(Vector3(plan.size.x + 1.0, 0.4, plan.size.y + 1.0), Vector3(0.0, -0.2, 0.0))
	_wall(Vector3(plan.size.x + 1.0, 0.4, plan.size.y + 1.0), Vector3(0.0, tall + 0.2, 0.0))
	_wall(Vector3(plan.size.x + 1.0, tall, T), Vector3(0.0, tall * 0.5, -h.y - T * 0.5))
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(T, tall, plan.size.y), Vector3(side * (h.x + T * 0.5), tall * 0.5, 0.0))
		var w := h.x - side * plan.door - HousePlan.DOOR * 0.5     # beside the door
		_wall(Vector3(w, tall, T), Vector3(side * (h.x - w * 0.5), tall * 0.5, h.y + T * 0.5))
	for r in plan.solids:
		_wall(Vector3(r.size.x, tall, r.size.y), Vector3(r.get_center().x, tall * 0.5, r.get_center().y))
	var door := _wall(Vector3(HousePlan.DOOR, tall, T), Vector3(plan.door, tall * 0.5, h.y + T * 0.5))
	var exit := LocationExitPoint.new()
	door.add_child(exit)
	BlockoutUtil.add_spawn(self, "PlayerSpawn", Vector3(plan.door, 0.05, h.y - 0.55))

	pieces = RoomPieces.new()
	pieces.name = "RoomPieces"
	pieces.plan = plan
	pieces.mine = Homes.is_mine(Homes.here)
	pieces.shade = shade
	pieces.skins = made_of.values()
	pieces.things = _home.get("things", [])
	add_child(pieces)
	people = HousePeople.new()
	people.name = "People"
	people.plan = plan
	people.pieces = pieces
	add_child(people)
	_mirrors = RoomMirrors.new()
	_mirrors.name = "RoomMirrors"
	_mirrors.setup(plan)
	add_child(_mirrors)
	_sunlight = WindowLight.new()
	_sunlight.name = "WindowLight"
	_sunlight.plan = plan
	add_child(_sunlight)
	_update()

func _wall(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	add_child(body)
	return body

func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		_update()

func _update() -> void:
	HouseGlow.update(TimeManager.minutes_into_day)
	var day := 1.0 - NightLamps.strength(TimeManager.minutes_into_day)
	for l in _daylight:
		l.visible = day > 0.0
		l.light_energy = 2.3 * day
	_sunlight.update(TimeManager.minutes_into_day)
	_mirrors.update(TimeManager.minutes_into_day)
	people.update()
	var who := Homes.asleep(Homes.here)
	if who != "" and not _leaving and not GameInput.is_panel_open():
		_leaving = true
		WorldEvents.notice_posted.emit("%s กลับมานอนแล้ว ออกไปก่อนดีกว่า" % Villagers.name_of(who))
		WorldEvents.location_exit_requested.emit()
