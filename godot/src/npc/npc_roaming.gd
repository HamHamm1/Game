class_name NpcRoaming
extends Node
## The NPC's autonomous "brain". It follows the villager's day (NpcSchedule): walks to
## the place that belongs to this hour, then strolls around it, stands there looking at
## something, or goes indoors. Without a schedule it roams the whole village. It never
## moves the NPC directly (the body + NavigationAgent do that). Talking always wins:
## while the NPC is in a conversation the brain waits and picks up afterwards.

@export var idle_min: float = 3.0
@export var idle_max: float = 10.0
@export var rest_min: float = 15.0
@export var rest_max: float = 40.0
@export var rest_chance: float = 0.28

var _npc: NpcPrototype
var _nav: NpcNavigation
var _schedule: NpcSchedule
var _rng := RandomNumberGenerator.new()
var _wait: float = 1.5           # short settle before the first walk (nav map sync)
var _rest_turn: float = 0.0
var _last_dest: Vector3 = Vector3.INF
var _check_in: float = 2.0
var _seen_at: Vector3 = Vector3.INF

var _place: String = ""          # where this hour belongs
var _greeted: bool = true         # nothing until the player has been away once
var _waved: bool = true          # likewise
var _settled: bool = false       # standing where the place says
var _route: Array[Dictionary] = []   # legs still to walk: {to, direct, at}
var _greet_in: float = 0.5
var _at: Array[Vector2] = []     # points of the walk in already passed (the way back out)

func setup(nav: NpcNavigation, seed: int = 0) -> void:
	_nav = nav
	_rng.seed = seed if seed != 0 else randi()

func _ready() -> void:
	_npc = get_parent() as NpcPrototype
	if _npc == null:
		return
	_schedule = NpcSchedule.load_for(_npc.dialogue_id)
	_npc.reached_destination.connect(_on_arrived)
	_npc.talk_ended.connect(_on_talk_ended)
	# After sleeping on a bench or loading a save the villager is already there.
	WorldEvents.time_skipped.connect(func(): _snap.call_deferred())
	WorldEvents.game_loaded.connect(func():
		_place = ""   # a loaded place is a fresh start, not an arrival
		_snap.call_deferred())
	WorldEvents.scene_moved.connect(_on_scene_moved)

func _physics_process(delta: float) -> void:
	if _npc == null or _nav == null or _npc.is_busy_talking():
		return
	if _schedule != null and _place_now() != _place:
		_head_for(_place_now())
	if _npc.is_away():
		return
	_greet_in -= delta
	if _greet_in <= 0.0:
		_greet_in = 0.5
		_greet_passer_by()
	if _npc.state() == NpcPrototype.State.ROAMING:
		_watch_progress(delta)
		return   # the body is walking the path; wait for reached_destination
	# Standing: count down, and gently glance around while resting.
	if _npc.state() == NpcPrototype.State.RESTING:
		_rest_turn -= delta
		if _rest_turn <= 0.0:
			_glance()
			_rest_turn = _rng.randf_range(4.0, 8.0)
	_wait -= delta
	if _wait <= 0.0:
		_go_next()

func _place_now() -> String:
	return _schedule.place_id(TimeManager.minutes_into_day,
		WeatherManager.current_state() == WeatherTypes.State.LIGHT_RAIN)

func _spot() -> Dictionary:
	return _schedule.place(_place) if _schedule != null else {}

## Plan the walk to a place: back out of where we are (as far as the two ways in
## differ), across the navmesh, then along the new way in.
func _head_for(id: String) -> void:
	var first := _place == ""
	if not first and _npc.is_away() and _spot().has("back"):   # nobody was there until now
		WorldEvents.notice_posted.emit(String(_spot()["back"]))
	_place = id
	if first and bool(_spot().get("indoors", false)):
		_snap()   # not seen going in
		return
	if _npc.is_away() and bool(_spot().get("indoors", false)) and _schedule.path_to(id)[-1].is_equal_approx(_at[-1] if not _at.is_empty() else Vector2.INF):
		_settle()   # only from one room to another
		return
	_settled = false
	_npc.set_away(false)
	_npc.clear_look()
	if _npc.life != null:
		_npc.life.does = ""
	StoryState.set_doing(_npc.dialogue_id, "", String(_spot().get("label", "")))
	_route.clear()
	var path := _schedule.path_to(id)
	var same := 0
	while same < mini(path.size(), _at.size()) and path[same].is_equal_approx(_at[same]):
		same += 1
	for i in range(_at.size() - 1, maxi(same - 1, 0) - 1, -1):
		_route.append({"to": _at[i], "direct": true, "at": _at.slice(0, i + 1)})
	for i in range(same, path.size()):
		_route.append({"to": path[i], "direct": i > 0, "at": path.slice(0, i + 1)})
	# A stroll area needs no exact arrival; on a fresh start just begin strolling.
	if first and _spot().has("wander"):
		_route.clear()
		_settle()
		return
	_npc.halt(false)
	_wait = _npc.life.rise_time() + 0.3 if _npc.is_seated() else _rng.randf_range(0.3, 1.0)   # get up first
	_npc.take_pose(NpcLife.Pose.STAND)

## Be at the right place at once (nobody saw the time in between).
func _snap() -> void:
	if _schedule == null or not is_instance_valid(_npc) or _npc.is_busy_talking():
		return
	_place = _place_now()
	_npc.set_away(false)
	_npc.clear_look()
	_npc.halt(false)
	_npc.take_pose(NpcLife.Pose.STAND, true)
	_route.clear()
	_at = _schedule.path_to(_place)
	var p := _at[_at.size() - 1]
	_npc.global_position = Vector3(p.x, _floor(p)
		+ (0.45 if bool(_spot().get("indoors", false)) else 0.05), p.y)
	if _at.size() == 1:
		_at.clear()
	StoryState.set_doing(_npc.dialogue_id, "", String(_spot().get("label", "")))
	_settle()
	if _spot().has("look"):
		_npc.face_now(NpcSchedule.point(_spot()["look"]))
	_npc.take_pose(_pose(), true)

## What is stood on there: the ground, or the `floor` a place gives (the bridge).
func _floor(p: Vector2) -> float:
	return maxf(GroundSampler.height_at(p.x, p.y), float(_spot().get("floor", -INF)))

## The talk goes on at another place: stand there at once, the player two steps away
## with the villager in view. Afterwards the walk back starts from here.
func _on_scene_moved(id: String) -> void:
	if _schedule == null or not _npc.is_busy_talking() or not _schedule.place(id).has("player"):
		return
	_place = id
	_route.clear()
	_at = _schedule.path_to(id)
	var p := _at[_at.size() - 1]
	var q := NpcSchedule.point(_spot()["player"])
	_npc.global_position = Vector3(p.x, GroundSampler.height_at(p.x, p.y) + 0.05, p.y)
	var who := get_tree().get_first_node_in_group(&"player") as Player
	if who == null:
		return
	who.teleport_to(Vector3(q.x, GroundSampler.height_at(q.x, q.y) + 0.05, q.y))
	var view := NpcSchedule.point(_spot()["look"]) - q
	who.camera_rig.set_look(atan2(-view.x, -view.y), -0.12)
	_npc.look_at_player(who.global_position)

## Arrived for good: go in, stand and look, or start strolling.
func _settle() -> void:
	_settled = true
	if _npc.life != null:   # indoors the one seen there is another body (HousePeople)
		_npc.life.does = "" if bool(_spot().get("indoors", false)) else String(_spot().get("does", ""))
	_npc.perch = Vector3(_spot()["seat"][0], 0.0, _spot()["seat"][1]) if _spot().has("seat") else Vector3.INF
	StoryState.set_doing(_npc.dialogue_id, _place, String(_spot().get("label", "")))
	if bool(_spot().get("indoors", false)):
		_npc.set_away(true)
	elif _spot().has("look"):
		_npc.halt(true)
		_face_spot()
		_npc.take_pose(_pose())
		_wait = INF
		_rest_turn = _rng.randf_range(8.0, 14.0)
	else:
		_pause()

func _pose() -> NpcLife.Pose:
	match String(_spot().get("pose", "")):
		"sit": return NpcLife.Pose.SIT
		"ground": return NpcLife.Pose.GROUND
	return NpcLife.Pose.STAND

## A few words when the player comes close, once per place and visit.
func _greet_passer_by() -> void:
	var who := get_tree().get_first_node_in_group(&"player") as Node3D
	if who == null or not StoryState.has_flag("met_" + _npc.dialogue_id) or GameInput.is_panel_open() or Chatter.is_talking():
		return
	var far := who.global_position.distance_to(_npc.global_position)
	if far > 9.0:
		_greeted = false
		_waved = false
	elif far < 7.0 and not _waved and _npc.state() != NpcPrototype.State.ROAMING:
		_waved = true
		_npc.wave()
		if not _npc.is_seated():   # face who is waved at, then back to what they were doing
			_npc.look_at_player(who.global_position)
			_rest_turn = 3.5
	if far < 4.5 and not _greeted and _settled and _spot().has("say"):
		_greeted = true
		var words: Array = _spot()["say"]
		var line := String(words[_rng.randi() % words.size()])
		_npc.speak(line)
		WorldEvents.notice_posted.emit("%s: %s" % [_npc.display_name, line])

func _face_spot() -> void:
	var l := NpcSchedule.point(_spot()["look"])
	_npc.look_at_player(Vector3(l.x, 0.0, l.y))

## Blocked by something the navmesh does not know, or by the player: stop, then try
## again (or stroll elsewhere).
func _watch_progress(delta: float) -> void:
	_check_in -= delta
	if _check_in > 0.0:
		return
	_check_in = 2.0
	var here := _npc.global_position
	if here.distance_to(_seen_at) < 0.2:
		_npc.halt(false)
		_wait = 0.5 if _route.is_empty() else 2.0
	_seen_at = here

func _go_next() -> void:
	_check_in = 2.0
	_seen_at = _npc.global_position
	if not _route.is_empty():
		_npc.clear_look()
		var p: Vector2 = _route[0]["to"]
		var to := Vector3(p.x, GroundSampler.height_at(p.x, p.y), p.y)
		if bool(_route[0]["direct"]):
			_npc.go_straight(to)
		else:
			_npc.go_to(to)
		return
	if _schedule != null and _spot().has("look"):
		_settle()   # after a conversation: back to what they were doing
		return
	_npc.clear_look()
	var dest := _nav.random_destination(_rng, _last_dest)
	if _spot().has("wander"):
		dest = _nav.destination_near(_rng, NpcSchedule.point(_spot()["at"]), float(_spot()["wander"]))
	_last_dest = dest
	_npc.go_to(dest)

func _on_arrived(_n: NpcPrototype) -> void:
	if _route.is_empty():
		_pause()
		return
	var leg: Dictionary = _route.pop_front()
	_at.assign(leg["at"])
	if not _route.is_empty():
		_go_next()
		return
	if _at.size() == 1:
		_at.clear()   # out in the open: nothing to back out of
	_settle()

## A stop while strolling: a short pause or a longer rest.
func _pause() -> void:
	_npc.clear_look()
	if _rng.randf() < rest_chance:
		_npc.halt(true)
		_wait = _rng.randf_range(rest_min, rest_max)
		_rest_turn = _rng.randf_range(3.0, 6.0)
	else:
		_npc.halt(false)
		_wait = _rng.randf_range(idle_min, idle_max)

func _on_talk_ended(_n: NpcPrototype) -> void:
	# Do NOT walk off immediately after a conversation: idle briefly, then resume.
	_wait = _rng.randf_range(2.5, 5.0)

## A subtle look toward a random nearby point, or back at what the place is for.
func _glance() -> void:
	if _spot().has("look") and (_npc.is_seated() or _rng.randf() < 0.6):
		_face_spot()
		return
	var a := _rng.randf() * TAU
	if _spot().has("look"):   # not away from it: up to 50 degrees to either side
		var l := NpcSchedule.point(_spot()["look"]) - Vector2(_npc.global_position.x, _npc.global_position.z)
		a = l.angle() + _rng.randf_range(-0.87, 0.87)
	_npc.look_at_player(_npc.global_position + Vector3(cos(a), 0.0, sin(a)) * 4.0)
