class_name HouseInterior
extends Node3D
## The inside of a house: which one is Homes.here. The model of its plan (HousePlan), simple walls to bump
## into, the door out, the furniture (RoomPieces) and whoever has come to visit.

## Lighting-profile tag read by RegionLightingController (M2.2).
@export var lighting_category: StringName = &"residential"

var pieces: RoomPieces
var plan: HousePlan

var _home: Dictionary
var _guests: Dictionary = {}    # villager id -> NpcPrototype
var _daylight: Array[OmniLight3D] = []
var _tick: float = 0.0
var _leaving: bool = false

func _ready() -> void:
	_home = Homes.get_one(Homes.here)
	plan = Homes.plan(Homes.here)
	var h := plan.size * 0.5
	var inst := (load(plan.model()) as PackedScene).instantiate() as Node3D
	add_child(inst)
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("glow"):
			mi.material_override = HouseGlow.window()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.material_override = HouseGlow.surface(mi.name)

	for d in plan.lights:   # what falls in through the paper
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.95, 0.86)
		l.omni_range = d["reach"]
		l.shadow_enabled = false
		l.position = Vector3(d["at"].x, 1.5, d["at"].y)
		add_child(l)
		_daylight.append(l)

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
	pieces.things = _home.get("things", [])
	add_child(pieces)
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
		l.light_energy = 0.9 * day
	var here := Homes.guests(Homes.here).map(func(v): return v["id"])
	for id: String in _guests.keys():
		if id not in here and not (_guests[id] as NpcPrototype).is_busy_talking():
			(_guests[id] as Node).queue_free()
			_guests.erase(id)
	for id: String in here:
		if not _guests.has(id):
			_welcome(id)
	var who := Homes.asleep(Homes.here)
	if who != "" and not _leaving and not GameInput.is_panel_open():
		_leaving = true
		WorldEvents.notice_posted.emit("%s กลับมานอนแล้ว ออกไปก่อนดีกว่า" % Villagers.name_of(who))
		WorldEvents.location_exit_requested.emit()

## A second body for a villager who has gone in; the one outside stays hidden.
func _welcome(id: String) -> void:
	var v := Villagers.get_one(id)
	var n := NpcPrototype.new()
	n.name = "Guest_" + id
	n.display_name = v["name"]
	n.dialogue_id = id
	n.model = v.get("model", NpcPrototype.MODEL)
	add_child(n)
	n.remove_from_group(Villagers.GROUP)   # that is the one outside
	var at := _seat()
	n.position = Vector3(at.x, 0.12, at.y)
	n.look_at_player(global_position + Vector3(0.0, 0.0, 2.0))
	n.face_now(Vector2(global_position.x, global_position.z + 2.0))
	n.take_pose(NpcLife.Pose.GROUND, true)
	_guests[id] = n

func _seat() -> Vector2:
	var spots: Array[Vector2] = []
	for r in plan.rooms:
		var inner := (r["inner"] as Rect2).grow(-0.4)
		for i in 9:
			spots.append(inner.position + inner.size * Vector2(i % 3, i / 3) * 0.5)
	spots = spots.filter(func(s): return plan.is_free(s, 0.35) and not plan.ways.any(func(w): return w.has_point(s)))
	for e: Dictionary in pieces.entries().values():   # a cushion before the bare floor
		if e["id"] == "cushion":
			spots.push_front(Vector2(e["x"], e["z"]))
	for s: Vector2 in spots:
		var free := _guests.values().all(func(g): return Vector2(g.position.x, g.position.z).distance_to(s) > 0.8)
		for e: Dictionary in pieces.entries().values():
			var p := Village.piece(e["id"])
			if p.has("wall") or p.has("flat") or e["id"] == "cushion":
				continue
			free = free and not PlacedPieces.inside(PlacedPieces.area(p, e["x"], e["z"], e["yaw"], e["size"], 0.15), s)
		if free:
			return s
	return spots[-1]
