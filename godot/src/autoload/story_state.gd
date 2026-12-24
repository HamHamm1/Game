extends Node
## StoryState — what the player has done: story flags, per-NPC affinity and quest
## progress. Loads quest definitions from data/quests/*.json (same pattern as
## ItemRegistry). Owns the ONLY code that evaluates authored conditions
## (`matches`) and applies authored effects (`apply`), so dialogue data can never
## change game state in any way that is not listed here.

const QUESTS_DIR := "res://data/quests"

const CONDITIONS: Array[String] = ["quest", "quest_ready", "daily_is", "flag", "not_flag",
	"affinity", "affinity_below", "talked_today", "block", "not_block", "weather"]
const EFFECTS: Array[String] = ["set_flag", "start_quest", "complete_quest", "rest_until"]
## Stands for the errand of the day wherever a quest id is expected.
const DAILY := "daily"
## When resting, the minute each block is entered at.
const REST_MINUTE := {"MORNING": 420, "AFTERNOON": 780, "EVENING": 1095, "NIGHT_LATE": 1320}

## Set by Player when it enters the world.
var inventory: PlayerInventory

var _quests: Dictionary = {}       # id -> definition Dictionary
var _quest_state: Dictionary = {}  # id -> "active" | "done"  (absent = "none")
var _flags: Dictionary = {}        # flag -> true
var _affinity: Dictionary = {}     # npc id -> int
var _last_talk: Dictionary = {}    # npc id -> day index
var _daily_done_day: int = -1      # the last day an errand was finished

func _ready() -> void:
	for file_name in DirAccess.get_files_at(QUESTS_DIR):
		if file_name.get_extension() != "json":
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(QUESTS_DIR.path_join(file_name)))
		if d is Dictionary and d.has("id") and d.has("needs"):
			_quests[String(d["id"])] = d
		else:
			push_error("StoryState: %s is not a valid quest." % file_name)
	SaveManager.register_savable("story", self)

# --- quests -----------------------------------------------------------------

func quest(id: String) -> Dictionary:
	return _quests.get(_resolve(id), {})

## "none" | "active" | "done". An errand is "done" for the rest of its day.
func quest_state(id: String) -> String:
	id = _resolve(id)
	if _is_daily(id) and not _quest_state.has(id):
		return "done" if _daily_done_day == TimeManager.day_index else "none"
	return _quest_state.get(id, "none")

## Today's errand: the one in progress (it never expires), else by the day.
func daily_id() -> String:
	var ids: Array = _quests.keys().filter(_is_daily)
	if ids.is_empty():
		return ""
	ids.sort()
	for id: String in ids:
		if _quest_state.has(id):
			return id
	return ids[posmod(TimeManager.day_index, ids.size())]

func _is_daily(id: String) -> bool:
	return bool((_quests.get(id, {}) as Dictionary).get("daily", false))

func _resolve(id: String) -> String:
	return daily_id() if id == DAILY else id

func start_quest(id: String) -> bool:
	id = _resolve(id)
	if not _quests.has(id) or quest_state(id) != "none":
		return false
	_quest_state[id] = "active"
	_changed("quest_started")
	return true

## How many more of `item` an active quest still wants (0 = none).
func still_needed(item: StringName) -> int:
	if not is_instance_valid(inventory):
		return 0
	for id in _quest_state:
		if _quest_state[id] != "active":
			continue
		for n: Dictionary in quest(id).get("needs", []):
			if StringName(n["item"]) == item:
				return maxi(int(n["qty"]) - inventory.total_of(item), 0)
	return 0

func label_of(item: StringName) -> String:
	for id in _quests:
		for n: Dictionary in _quests[id]["needs"]:
			if StringName(n["item"]) == item:
				return String(n["label"])
	return String(item)

func quest_ready(id: String) -> bool:
	if quest_state(id) != "active" or not is_instance_valid(inventory):
		return false
	for n: Dictionary in quest(id)["needs"]:
		if inventory.total_of(StringName(n["item"])) < int(n["qty"]):
			return false
	return true

func complete_quest(id: String) -> bool:
	id = _resolve(id)
	if not quest_ready(id):
		return false
	# State first: the inventory changes below may trigger an autosave.
	if _is_daily(id):
		_quest_state.erase(id)
		_daily_done_day = TimeManager.day_index
	else:
		_quest_state[id] = "done"
	var q := quest(id)
	for n: Dictionary in q["needs"]:
		inventory.remove_item(StringName(n["item"]), int(n["qty"]))
	for r: Dictionary in q.get("reward", []):
		inventory.add_item(StringName(r["item"]), int(r["qty"]))
		WorldEvents.notice_posted.emit("ได้รับ %s x%d" % [r["label"], int(r["qty"])])
	for npc in q.get("affinity", {}):
		_affinity[npc] = affinity(npc) + int(q["affinity"][npc])
	_changed("quest_done")
	return true

## Short HUD lines for the active quest ("" when there is none).
func tracker_text() -> String:
	for id in _quest_state:
		if _quest_state[id] != "active":
			continue
		var out := String(quest(id)["title"])
		if quest_ready(id):
			return out + "\n" + String(quest(id).get("return_text", ""))
		for n: Dictionary in quest(id)["needs"]:
			var have := inventory.total_of(StringName(n["item"])) if is_instance_valid(inventory) else 0
			out += "\n%s %d/%d (%s)" % [n["label"], mini(have, int(n["qty"])), int(n["qty"]), n["where"]]
		return out
	return ""

# --- flags / relationship ---------------------------------------------------

func has_flag(flag: String) -> bool:
	return _flags.has(flag)

func affinity(npc: String) -> int:
	return int(_affinity.get(npc, 0))

func mark_talked(npc: String) -> void:
	_last_talk[npc] = TimeManager.day_index

# --- authored conditions + effects ------------------------------------------

## True when every condition in `when` holds. An unknown key never matches.
func matches(when: Dictionary) -> bool:
	for key: String in when:
		var v: Variant = when[key]
		var ok := false
		match key:
			"quest":
				ok = true
				for id: String in v:
					ok = ok and quest_state(id) == String(v[id])
			"quest_ready": ok = quest_ready(String(v))
			"daily_is": ok = daily_id() == String(v)
			"affinity":
				ok = true
				for npc: String in v:
					ok = ok and affinity(npc) >= int(v[npc])
			"affinity_below":
				ok = true
				for npc: String in v:
					ok = ok and affinity(npc) < int(v[npc])
			"flag": ok = has_flag(String(v))
			"not_flag": ok = not has_flag(String(v))
			"talked_today": ok = int(_last_talk.get(String(v), -1)) == TimeManager.day_index
			"block": ok = TimeManager.TimeBlock.find_key(TimeManager.current_block()) in v
			"not_block": ok = TimeManager.TimeBlock.find_key(TimeManager.current_block()) not in v
			"weather": ok = WeatherTypes.State.find_key(WeatherManager.current_state()) in v
			_: push_error("StoryState: unknown condition '%s'" % key)
		if not ok:
			return false
	return true

## Apply authored effects; false if one of them was refused.
func apply(effects: Dictionary) -> bool:
	var ok := true
	for key: String in effects:
		var v := String(effects[key])
		match key:
			"set_flag": _flags[v] = true
			"start_quest": ok = start_quest(v) and ok
			"complete_quest": ok = complete_quest(v) and ok
			"rest_until": TimeManager.skip_to(int(REST_MINUTE[v]))
			_:
				push_error("StoryState: unknown effect '%s'" % key)
				ok = false
	return ok

func _changed(reason: String) -> void:
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave(reason, true)

# --- save contract ----------------------------------------------------------

func get_save_data() -> Dictionary:
	return {"quests": _quest_state.duplicate(), "flags": _flags.keys(),
		"affinity": _affinity.duplicate(), "last_talk": _last_talk.duplicate(),
		"daily_done_day": _daily_done_day}

func load_save_data(data: Dictionary) -> void:
	_quest_state.clear()
	var saved: Dictionary = data.get("quests", {})
	for id in saved:
		if _quests.has(id) and saved[id] in ["active", "done"]:
			_quest_state[id] = saved[id]
	_daily_done_day = int(data.get("daily_done_day", -1))
	_flags.clear()
	for f in data.get("flags", []):
		_flags[String(f)] = true
	_affinity = (data.get("affinity", {}) as Dictionary).duplicate()
	_last_talk = (data.get("last_talk", {}) as Dictionary).duplicate()
	WorldEvents.story_changed.emit()
