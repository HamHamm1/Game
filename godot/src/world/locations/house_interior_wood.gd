class_name HouseInterior
extends Node3D
## The inside of a house: which one is Homes.here. The room model, simple walls to bump
## into, the door out, the furniture (RoomPieces) and whoever has come to visit.

const WALL_HEIGHT := 2.6
## Where visitors settle, the first free one: x, z.
const SEATS: Array[Vector2] = [Vector2(0.0, -0.2), Vector2(1.1, 0.5), Vector2(-1.1, 0.5), Vector2(0.9, -1.5),
	Vector2(-0.9, -1.5), Vector2(1.7, 1.6), Vector2(-1.7, 1.6)]

## Lighting-profile tag read by RegionLightingController (M2.2).
@export var lighting_category: StringName = &"residential"

var pieces: RoomPieces

var _home: Dictionary
var _guests: Dictionary = {}    # villager id -> NpcPrototype
var _daylight: Array[OmniLight3D] = []
var _tick: float = 0.0
var _leaving: bool = false

func _ready() -> void:
	_home = Homes.get_one(Homes.here)
	var room := Homes.room(Homes.here)
	var size: Vector2 = room["size"]
	var h := size * 0.5
	var inst := (load(room["model"]) as PackedScene).instantiate() as Node3D
	add_child(inst)
	for mi: MeshInstance3D in inst.find_children("glow*", "MeshInstance3D", true, false):
		mi.material_override = HouseGlow.window()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for side: float in [-1.0, 1.0]:   # what falls in through the paper
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.95, 0.86)
		l.omni_range = size.x * 1.1
		l.shadow_enabled = false
		l.position = Vector3(side * (h.x - 0.6), 1.35, -Homes.DOMA * 0.5)
		add_child(l)
		_daylight.append(l)

	const T := 0.5
	_wall(Vector3(size.x + 1.0, 0.4, size.y + 1.0), Vector3(0.0, -0.2, 0.0))
	_wall(Vector3(size.x + 1.0, 0.4, size.y + 1.0), Vector3(0.0, WALL_HEIGHT + 0.2, 0.0))
	_wall(Vector3(size.x + 1.0, WALL_HEIGHT, T), Vector3(0.0, WALL_HEIGHT * 0.5, -h.y - T * 0.5))
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(T, WALL_HEIGHT, size.y), Vector3(side * (h.x + T * 0.5), WALL_HEIGHT * 0.5, 0.0))
		_wall(Vector3(h.x - 0.8, WALL_HEIGHT, T), Vector3(side * (h.x + 0.8) * 0.5, WALL_HEIGHT * 0.5, h.y + T * 0.5))
	var door := _wall(Vector3(1.6, WALL_HEIGHT, T), Vector3(0.0, WALL_HEIGHT * 0.5, h.y + T * 0.5))
	var exit := LocationExitPoint.new()
	door.add_child(exit)
	BlockoutUtil.add_spawn(self, "PlayerSpawn", Vector3(0.0, 0.05, h.y - 0.55))

	pieces = RoomPieces.new()
	pieces.name = "RoomPieces"
	pieces.size = size
	pieces.window = room["window"]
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
	var spots := SEATS.duplicate()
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
	return Vector2(1.6, 1.6)
