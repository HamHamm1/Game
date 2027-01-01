extends Node
## Chatter — villagers talk to each other (data/village_talk.json). When everyone an
## exchange needs has settled at the place it belongs to and the player is near enough to
## overhear, it is spoken line by line. It changes no story, only brings them a little closer (Bonds); any conversation of the
## player's own ends it.
##
## An exchange: `at` {villager: place}, optional `when` (StoryState), `lines` [{who, text}].

const FILE := "res://data/village_talk.json"
const HEAR := 9.0
const LOSE := 14.0
const SETTLE := 2.5      # a moment together before anybody speaks

var _all: Array = []
var _heard: Dictionary = {}    # exchange id -> the last day it was heard
var _now: Dictionary = {}
var _line: int = 0
var _wait: float = 1.0
var _found: String = ""

func _ready() -> void:
	_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	SaveManager.register_savable("chatter", self)
	WorldEvents.game_loaded.connect(stop)

func all() -> Array:
	return _all

func is_talking() -> bool:
	return not _now.is_empty()

func _process(delta: float) -> void:
	_wait -= delta
	if is_talking() and not _together(_now, LOSE):
		stop()
	if _wait > 0.0:
		return
	if is_talking():
		_say()
		return
	_wait = 1.0
	var t := pick()
	if t.is_empty():
		_found = ""
	elif _found != t["id"]:
		_found = t["id"]
		_wait = SETTLE
	else:
		_now = t
		_line = 0
		_heard[t["id"]] = TimeManager.day_index
		_say()

## What could be overheard now: never heard first, then the longest ago. The same
## people say one thing a day at one place.
func pick() -> Dictionary:
	var best: Dictionary = {}
	var today := {}
	for t: Dictionary in _all:
		if _day(t) == TimeManager.day_index:
			today[str(t["at"])] = true
	for t: Dictionary in _all:
		if today.has(str(t["at"])) or (not best.is_empty() and _day(t) >= _day(best)):
			continue
		if StoryState.matches(t.get("when", {})) and _together(t, HEAR):
			best = t
	return best

func _day(t: Dictionary) -> int:
	return int(_heard.get(t["id"], -1))

func _together(t: Dictionary, near: float) -> bool:
	var who := get_tree().get_first_node_in_group(&"player") as Node3D
	if who == null or not who.is_inside_tree() or GameInput.is_panel_open():
		return false
	for id: String in t["at"]:
		var b := Villagers.body(id)
		if b == null or b.is_away() or b.is_busy_talking() or StoryState.place_of(id) != t["at"][id] \
				or b.global_position.distance_to(who.global_position) > near:
			return false
	return true

func _say() -> void:
	var lines: Array = _now["lines"]
	if _line >= lines.size():   # heard to the end
		Bonds.grow_all(_now["at"].keys(), Bonds.HEARD)
		stop()
		return
	var l: Dictionary = lines[_line]
	_line += 1
	var text := StoryState.fill(l["text"])
	var speaker := Villagers.body(l["who"])
	speaker.speak(text)
	for id: String in _now["at"]:   # the others look at who speaks, who speaks at the next
		var b := Villagers.body(id)
		var to := speaker if b != speaker else Villagers.body(_other(l["who"]))
		b.attention = to.head_point()
	WorldEvents.notice_posted.emit("%s: %s" % [speaker.display_name, text])
	_wait = clampf(text.length() * 0.09, 2.4, 5.0)

## Who a line is said to: the next to speak, else whoever spoke before.
func _other(who: String) -> String:
	var lines: Array = _now["lines"]
	for i in range(_line, lines.size()) + range(_line - 1, -1, -1):
		if lines[i]["who"] != who:
			return lines[i]["who"]
	return who

func stop() -> void:
	for id: String in _now.get("at", {}):
		var b := Villagers.body(id)
		if b != null:
			b.attention = Vector3.INF
	_now = {}
	_found = ""
	_wait = 2.0

func get_save_data() -> Dictionary:
	return {"heard": _heard.duplicate()}

func load_save_data(data: Dictionary) -> void:
	_heard = (data.get("heard", {}) as Dictionary).duplicate()
