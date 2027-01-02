class_name HousePeople
extends Node3D
## Who is in the house the player has entered, and what they are doing there. A villager
## whose place (NpcSchedule) is `inside` this house gets a second body here; the one
## outside stays hidden. A place with a `spot` [x, z] has them walk to it between the
## furniture and do what it `does` (NpcLife.DOES); one without is a visit: they take a seat.

const CELL := 0.2
const BODY := 0.32       # kept clear of walls and furniture on the way

var plan: HousePlan
var pieces: RoomPieces
var bodies: Dictionary = {}          # villager id -> NpcPrototype

var _at: Dictionary = {}             # id -> the place they are at or going to
var _ways: Dictionary = {}           # body -> Array[Vector2] still to walk
var _stuck: Dictionary = {}          # body -> [where, seconds]
var _said: Dictionary = {}
var _noise: Dictionary = {}          # id -> seconds to the next sound
var _fire: AudioStreamPlayer3D
var _glow: OmniLight3D
var _steam: Smoke
var _hearth_yaw: float = 0.0
var _first: bool = true

func _ready() -> void:
	_fire = AudioStreamPlayer3D.new()
	_fire.stream = Sound.loop("fire")
	_fire.volume_db = -14.0
	_fire.unit_size = 4.0
	add_child(_fire)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.52, 0.22)
	_glow.omni_range = 3.5
	_glow.shadow_enabled = false
	_glow.visible = false
	add_child(_glow)
	_steam = Smoke.new(0.16, 6, 0.35, 2.2)
	add_child(_steam)

func update() -> void:
	var here := Homes.guests(Homes.here).map(func(v): return v["id"])
	for id: String in bodies.keys():
		if id not in here and not (bodies[id] as NpcPrototype).is_busy_talking():
			_see_out(id)
	for id: String in here:
		var place := StoryState.place_of(id)
		if not bodies.has(id):
			_welcome(id, place)
		elif _at[id] != place and not DialogueManager.is_open():   # nobody gets up in the middle of a story
			var from: Variant = _place(id).get("spot")
			_at[id] = place
			if from != null and from == _place(id).get("spot") and not _ways.has(bodies[id]):
				_settle(bodies[id])   # only something else to do there
			else:
				_send(bodies[id], _spot(id))
	_first = false
	var hearth := _hearth()
	if (hearth != Vector3.INF) != _fire.playing:
		_fire.playing = hearth != Vector3.INF
	_glow.visible = _fire.playing
	if hearth != Vector3.INF:
		_fire.position = hearth
		_glow.position = hearth + Vector3(0.0, 0.35, 0.5).rotated(Vector3.UP, _hearth_yaw)
		_steam.position = hearth + Vector3(0.0, 0.65, 0.0)
	_steam.emitting = Homes.cooking(Homes.here)

## Where a fire burns in here, or INF.
func _hearth() -> Vector3:
	if not Homes.has_fire(Homes.here):
		return Vector3.INF
	for e: Dictionary in pieces.entries().values():
		if Village.piece(e["id"]).get("use", "") == "cook":
			_hearth_yaw = e["yaw"]
			return Vector3(e["x"], 0.3, e["z"])
	return Vector3.INF

func _place(id: String) -> Dictionary:
	return NpcSchedule.load_for(id).place(_at.get(id, ""))

func _spot(id: String) -> Vector2:
	return NpcSchedule.point(_place(id)["spot"]) if _place(id).has("spot") else _seat()

func _welcome(id: String, place: String) -> void:
	var v := Villagers.get_one(id)
	var n := NpcPrototype.new()
	n.name = "Guest_" + id
	n.become(v)
	n.walk_speed = minf(n.walk_speed, 1.2)
	_at[id] = place
	var to := _spot(id)
	add_child(n)
	n.remove_from_group(Villagers.GROUP)   # that is the one outside
	n.add_to_group(Villagers.INSIDE)
	bodies[id] = n
	n.reached_destination.connect(_on_arrived)
	n.talk_ended.connect(func(_n): _settle(n))
	if _first or not _place(id).has("spot"):
		n.position = Vector3(to.x, 0.05, to.y)
		_settle(n, true)
	else:   # seen coming in
		n.position = Vector3(plan.door, 0.05, plan.size.y * 0.5 - 0.5)
		_send(n, to)

## Out through the door; someone who only sat here is simply gone with the evening.
func _see_out(id: String) -> void:
	var n: NpcPrototype = bodies[id]
	bodies.erase(id)
	_said.erase(id)
	n.remove_from_group(Villagers.INSIDE)
	if not _place(id).has("spot"):
		n.queue_free()
		return
	(n.get_node("NpcInteractable") as Node).queue_free()
	_send(n, Vector2(plan.door, plan.size.y * 0.5 - 0.5))

func _id_of(n: NpcPrototype) -> String:
	return n.dialogue_id if bodies.get(n.dialogue_id) == n else ""

func _send(n: NpcPrototype, to: Vector2) -> void:
	_ways[n] = way(Vector2(n.position.x, n.position.z), to)
	_stuck[n] = [n.position, -n.life.rise_time() if n.life != null else 0.0]
	n.clear_look()
	if n.life != null:
		n.life.does = ""
	n.take_pose(NpcLife.Pose.STAND)
	n.halt()

func _on_arrived(n: NpcPrototype) -> void:
	var left: Array = _ways.get(n, [])
	if not left.is_empty():
		left.pop_front()
	if left.is_empty():
		_ways.erase(n)
		if _id_of(n) == "":
			n.queue_free()
		else:
			_settle(n)

## There: face what it is about, sit down, begin.
func _settle(n: NpcPrototype, now: bool = false) -> void:
	var id := _id_of(n)
	if id == "" or _ways.has(n):
		return
	var p := _place(id)
	var look := NpcSchedule.point(p["look"]) if p.has("look") else Vector2(n.position.x, n.position.z + 2.0)
	n.look_at_player(global_position + Vector3(look.x, 0.0, look.y))
	if now:
		n.face_now(Vector2(global_position.x + look.x, global_position.z + look.y))
	n.perch = global_position + Vector3(p["seat"][0], 0.0, p["seat"][1]) if p.has("seat") else Vector3.INF
	var pose := String(p.get("pose", "" if p.has("spot") else "ground"))
	n.take_pose({"": NpcLife.Pose.STAND, "sit": NpcLife.Pose.SIT}.get(pose, NpcLife.Pose.GROUND), now)
	if n.life != null:
		n.life.does = String(p.get("does", ""))

func _physics_process(delta: float) -> void:
	if _glow.visible:
		var t := Time.get_ticks_msec() * 0.001
		_glow.light_energy = 0.9 + 0.15 * sin(t * 7.3) + 0.12 * sin(t * 12.1 + 1.0)
	for n: NpcPrototype in _ways.keys():
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			_ways.erase(n)
			continue
		if n.is_busy_talking():
			continue
		var s: Array = _stuck[n]
		s[1] += delta
		if s[1] < 0.0:
			continue   # getting up
		var next: Vector2 = _ways[n][0]
		if n.state() != NpcPrototype.State.ROAMING:
			n.go_straight(global_position + Vector3(next.x, 0.0, next.y))
		if n.position.distance_to(s[0]) > 0.15:
			_stuck[n] = [n.position, 0.0]
		elif s[1] > 2.0:   # caught on a corner, or the player is in the way
			n.position = Vector3(next.x, 0.05, next.y)
			_stuck[n] = [n.position, 0.0]
	for id: String in bodies:
		_live(id, bodies[id], delta)

## The sounds of what they do, and a word when the player first comes near.
func _live(id: String, n: NpcPrototype, delta: float) -> void:
	if _ways.has(n) or n.is_busy_talking():
		return
	var p := _place(id)
	_noise[id] = float(_noise.get(id, 1.0)) - delta
	if _noise[id] <= 0.0:
		match String(p.get("does", "")):
			"cook": n.sound("sizzle" if randf() < 0.6 else "step_wood", -6.0); _noise[id] = randf_range(2.5, 6.0)
			"plane": n.sound("shave", -2.0); _noise[id] = NpcLife.PLANE_TIME
			"read": n.sound("page", -4.0); _noise[id] = randf_range(9.0, 18.0)
			"weave": n.sound("step_wood", -8.0); _noise[id] = NpcLife.WEAVE_TIME * 0.5
			"sweep": n.sound("sweep", -2.0); _noise[id] = NpcLife.SWEEP_TIME
			"play": _noise[id] = 5.0   # NpcPrototype plays the tune
			"count": n.sound("tap", -8.0); _noise[id] = randf_range(0.5, 2.2)
			"write": n.sound("page", -9.0); _noise[id] = randf_range(12.0, 20.0)
			"eat", "drink": n.sound("tap", -6.0); _noise[id] = randf_range(5.0, 9.0)
			_: _noise[id] = 5.0
	var who := get_tree().get_first_node_in_group(&"player") as Node3D
	if who == null or _said.get(id, "") == _at[id] or not p.has("say") or not p.has("spot") or not Villagers.met(id) \
			or GameInput.is_panel_open() or who.global_position.distance_to(n.global_position) > 4.0:
		return
	_said[id] = _at[id]
	var line := String((p["say"] as Array).pick_random())
	n.speak(line)
	WorldEvents.notice_posted.emit("%s: %s" % [n.display_name, line])

## A free seat for a visitor: a cushion before the bare floor.
func _seat() -> Vector2:
	var spots: Array[Vector2] = []
	for r in plan.rooms:
		var inner := (r["inner"] as Rect2).grow(-0.4)
		for i in 9:
			spots.append(inner.position + inner.size * Vector2(i % 3, i / 3) * 0.5)
	spots = spots.filter(func(s): return plan.is_free(s, 0.35) and not plan.ways.any(func(w): return w.has_point(s)))
	for e: Dictionary in pieces.entries().values():
		if e["id"] == "cushion":
			spots.push_front(Vector2(e["x"], e["z"]))
	for s: Vector2 in spots:
		var free := bodies.values().all(func(g): return Vector2(g.position.x, g.position.z).distance_to(s) > 0.8)
		for e: Dictionary in pieces.entries().values():
			var p := Village.piece(e["id"])
			if p.has("wall") or p.has("flat") or e["id"] == "cushion":
				continue
			free = free and not PlacedPieces.inside(PlacedPieces.area(p, e["x"], e["z"], e["yaw"], e["size"], 0.15), s)
		if free:
			return s
	return spots[-1]

# --- the way through the house ------------------------------------------------

## Points from one place to another around walls and furniture. The ends may stand close
## to something (a cook at the stove): the first and last step go straight.
func way(from: Vector2, to: Vector2) -> Array[Vector2]:
	var grid := AStarGrid2D.new()
	var n := Vector2i((plan.size / CELL).floor())
	grid.region = Rect2i(Vector2i.ZERO, n)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = -plan.size * 0.5 + Vector2(CELL, CELL) * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in n.x:
		for y in n.y:
			if not plan.is_free(grid.offset + Vector2(x, y) * CELL, BODY):
				grid.set_point_solid(Vector2i(x, y))
	for e: Dictionary in pieces.entries().values():
		var p := Village.piece(e["id"])
		if String(p.get("collide", "")) == "" and e["id"] != "futon":
			continue
		var a := PlacedPieces.area(p, e["x"], e["z"], e["yaw"], e["size"], BODY - 0.08)
		var reach := (a["half"] as Vector2).length()
		var lo := Vector2i(((Vector2(e["x"], e["z"]) - Vector2(reach, reach) - grid.offset) / CELL).floor()).clamp(Vector2i.ZERO, n - Vector2i.ONE)
		var hi := Vector2i(((Vector2(e["x"], e["z"]) + Vector2(reach, reach) - grid.offset) / CELL).ceil()).clamp(Vector2i.ZERO, n - Vector2i.ONE)
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				if PlacedPieces.inside(a, grid.offset + Vector2(x, y) * CELL):
					grid.set_point_solid(Vector2i(x, y))
	var a := _near(grid, from, {})
	var b := _near(grid, to, _reachable(grid, a))
	var out: Array[Vector2] = []
	var raw := grid.get_point_path(a, b)
	for i in raw.size():   # only the corners
		if i == 0 or i == raw.size() - 1 or not (raw[i] - raw[i - 1]).is_equal_approx(raw[i + 1] - raw[i]):
			out.append(raw[i])
	out.append(to)
	return out

func _reachable(grid: AStarGrid2D, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var open: Array[Vector2i] = [from]
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := c + d
			if not seen.has(q) and grid.is_in_boundsv(q) and not grid.is_point_solid(q):
				seen[q] = true
				open.append(q)
	return seen

## The free cell nearest `at`, one of `among` when given.
func _near(grid: AStarGrid2D, at: Vector2, among: Dictionary) -> Vector2i:
	var best := Vector2i(((at - grid.offset) / CELL).round()).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)
	var best_d := INF
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var q := Vector2i(x, y)
			if grid.is_point_solid(q) or not (among.is_empty() or among.has(q)):
				continue
			var d := (grid.offset + Vector2(q) * CELL).distance_to(at)
			if d < best_d:
				best_d = d
				best = q
	return best
