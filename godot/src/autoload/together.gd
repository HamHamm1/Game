extends Node
## Together — what a villager can be asked to do, or ask for (data/activities/<npc>.json),
## and the plan the two have made. The live talk may only name an activity; whether it can
## be done now, and what it is worth, is decided here (DIALOGUE_DESIGN.md §5).
##
## An activity: `when` (StoryState conditions), `text` (for the model), `button`, and the
## authored `node` that follows a yes. With a `plan` {place, minutes, goal, need, title,
## goal_text, done} the villager goes there and waits; doing it together counts.

const DIR := "res://data/activities"
## Time to walk there, on top of a plan's own minutes.
const WALK := 40
## Nobody is kept from their bed.
const LATEST := 1350
const NEAR := 8.0

var _all: Dictionary = {}      # id -> activity, with its "npc"
var _plan: Dictionary = {}     # {id, day, from, until, have, base}, the last one made
var _done: Dictionary = {}     # id -> the last day it was done together
var _credit_day: int = -1      # closeness grows once a day at most

func _ready() -> void:
	for file_name in DirAccess.get_files_at(DIR):
		if file_name.get_extension() != "json":
			continue
		for a: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(file_name))):
			a["npc"] = file_name.get_basename()
			_all[String(a["id"])] = a
	SaveManager.register_savable("together", self)
	WorldEvents.minute_passed.connect(func(_d, _m): _tick())

func activity(id: String) -> Dictionary:
	return _all.get(id, {})

func ids(npc: String) -> Array:
	return _all.keys().filter(func(id): return _all[id]["npc"] == npc)

## Whether `id` is possible right now; "plan:<villager>" asks for any plan with them.
func can(id: String) -> bool:
	if id.begins_with("plan:"):
		return ids(id.trim_prefix("plan:")).any(func(i): return _all[i].has("plan") and can(i))
	var a := activity(id)
	if a.is_empty() or not StoryState.matches(a["when"]):
		return false
	if not a.has("plan"):
		return true
	var s := NpcSchedule.load_for(a["npc"])
	return not _is_busy() and int(_done.get(id, -1)) != TimeManager.day_index \
		and TimeManager.minutes_into_day + WALK + 30 < LATEST \
		and (s == null or not s.is_wanted(TimeManager.minutes_into_day))

## One plan at a time, whoever it is with.
func _is_busy() -> bool:
	return not _plan.is_empty() and not current(activity(_plan["id"])["npc"]).is_empty()

func begin(id: String) -> bool:
	if not activity(id).has("plan") or not can(id):
		return false
	var now := TimeManager.minutes_into_day
	_plan = {"id": id, "day": TimeManager.day_index, "from": now,
		"until": mini(now + WALK + int(activity(id)["plan"]["minutes"]), LATEST), "have": 0, "base": 0}
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("plan", true)
	return true

## The plan in force with this villager, or {}.
func current(npc: String) -> Dictionary:
	if _plan.is_empty() or activity(_plan["id"])["npc"] != npc or int(_plan["day"]) != TimeManager.day_index:
		return {}
	var m := TimeManager.minutes_into_day
	return _plan if m >= int(_plan["from"]) and m < int(_plan["until"]) else {}

## Where the plan wants them, "" without one.
func place_for(npc: String) -> String:
	var p := current(npc)
	return "" if p.is_empty() else String(activity(p["id"])["plan"]["place"])

## Both there, and at it.
func is_on(id: String) -> bool:
	return String(current(activity(id).get("npc", "")).get("id", "")) == id and _both_there()

func _both_there() -> bool:
	var who := get_tree().get_first_node_in_group(&"player") as Node3D
	var npc := String(activity(_plan["id"])["npc"])
	var at := StoryState.place_of(npc)
	var s := NpcSchedule.load_for(npc)
	if who == null or at == "" or s == null:
		return false
	if s.place(at).has("inside"):
		return Homes.here == String(s.place(at)["inside"])
	var there := s.path_to(at)[-1]
	return there.distance_to(Vector2(who.global_position.x, who.global_position.z)) \
		< NEAR + float(s.place(at).get("wander", 0.0))

func _count(goal: String) -> int:
	match goal:
		"fish": return Fishing.total()
		"cook": return Cooking.total()
	return TimeManager.minutes_into_day   # "near": the minutes themselves

func _tick() -> void:
	if _plan.is_empty() or current(activity(_plan["id"])["npc"]).is_empty() or was_done():
		return
	var p: Dictionary = activity(_plan["id"])["plan"]
	var total := _count(p["goal"])
	# Only what happens while both are there counts; a skipped hour is one minute.
	if _both_there() and int(_plan["base"]) > 0:
		var more := total - int(_plan["base"]) + (1 if p["goal"] != "near" else 0)
		_plan["have"] = int(_plan["have"]) + (clampi(more, 0, 1) if p["goal"] == "near" else maxi(more, 0))
	_plan["base"] = total + (1 if p["goal"] != "near" else 0)   # never 0 once seen
	if int(_plan["have"]) >= int(p["need"]):
		_finish(p)

func _finish(p: Dictionary) -> void:
	_done[_plan["id"]] = TimeManager.day_index
	Goals.count("together")
	if _credit_day != TimeManager.day_index:
		_credit_day = TimeManager.day_index
		StoryState.grow_closer(activity(_plan["id"])["npc"])
	WorldEvents.notice_posted.emit(String(p["done"]))
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("together", true)

func was_done() -> bool:
	return not _plan.is_empty() and int(_done.get(_plan["id"], -1)) == int(_plan["day"])

## The plan as a task for the HUD (same shape as StoryState.active_quests()).
func as_tasks() -> Array:
	if _plan.is_empty() or was_done() or current(activity(_plan["id"])["npc"]).is_empty():
		return []
	var p: Dictionary = activity(_plan["id"])["plan"]
	return [{"title": p["title"], "ready": false, "where": "", "needs": [{"label": p["goal_text"],
		"have": mini(int(_plan["have"]), int(p["need"])), "qty": int(p["need"]),
		"where": "%s ถึง %02d:%02d" % [p["where"], int(_plan["until"]) / 60, int(_plan["until"]) % 60]}]}]

## What the villager knows of all this, for the live talk.
func lines(npc: String) -> Array[String]:
	var out: Array[String] = []
	if not _plan.is_empty() and activity(_plan["id"])["npc"] == npc:
		var what := String(activity(_plan["id"])["plan"]["title"])
		var ago := TimeManager.day_index - int(_plan["day"])
		var day := "วันนี้" if ago == 0 else "เมื่อวาน" if ago == 1 else "%d วันก่อน" % ago
		if was_done():
			out.append("%sได้ทำด้วยกันจริง ๆ: %s" % [day, what])
		elif not current(npc).is_empty():
			out.append("เพิ่งนัดกันและยังอยู่ในเวลานัด: " + what)
		elif ago <= 1:
			out.append("%sนัดกันไว้ว่า %s แต่ยังไม่ได้ทำจนหมดเวลา เธอไม่โกรธ" % [day, what])
	var open := ids(npc).filter(can)
	out.append("ตอนนี้ไม่มีเรื่องที่ชวนได้ ช่อง proposal ต้องเป็น none" if open.is_empty() else
		"เรื่องที่ชวนได้ตอนนี้ (รหัสสำหรับช่อง proposal): " + ", ".join(open.map(func(id): return "%s = %s" % [id, _all[id]["text"]])))
	return out

# --- save -------------------------------------------------------------------

func get_save_data() -> Dictionary:
	return {"plan": _plan.duplicate(), "done": _done.duplicate(), "credit_day": _credit_day}

func load_save_data(data: Dictionary) -> void:
	_plan = (data.get("plan", {}) as Dictionary).duplicate()
	if not activity(String(_plan.get("id", ""))).has("plan"):
		_plan = {}
	_done = (data.get("done", {}) as Dictionary).duplicate()
	_credit_day = int(data.get("credit_day", -1))
