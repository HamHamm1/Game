extends Node
## StoryState — what the player has done: story flags, per-NPC affinity and quest
## progress. Loads quest definitions from data/quests/*.json (same pattern as
## ItemRegistry). Owns the ONLY code that evaluates authored conditions
## (`matches`) and applies authored effects (`apply`), so dialogue data can never
## change game state in any way that is not listed here.

const QUESTS_DIR := "res://data/quests"

const CONDITIONS: Array[String] = ["quest", "quest_ready", "daily_is", "flag", "not_flag",
	"affinity", "affinity_below", "talked_today", "block", "not_block", "weather",
	"can_gift", "not_can_gift", "gift_is", "gift_quality", "doing", "minute_between", "placed", "trip", "can_do",
	"season", "festival", "festival_open", "festival_ready", "comfort", "can_learn", "hall", "hall_talk",
	"bond", "every", "favour_from", "favour_to"]
const EFFECTS: Array[String] = ["set_flag", "start_quest", "complete_quest", "rest_until", "linger_until", "gift_dish",
	"trip", "give_piece", "move_to", "koi_rises", "ending", "plan", "celebrate", "sleep_home",
	"open_shop", "open_books", "teach", "call_hall",
	"carry", "hand_over"]
## What {word} stands for in any text until the player gives it a name.
const UNNAMED := {"koi": "ปลาคาร์ป"}
const NAME_LIMIT := 14
## A day out ends at this minute.
const TRIP_BACK := 1010
## Shared supplies the player may take each day.
const RATION := {"fish": 2, "rice": 2, "firewood": 3}
const RATION_PERK := {"fish": "fish", "rice": "rice", "firewood": "wood"}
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
var _doing: Dictionary = {}        # npc id -> {"place", "where"} right now (not saved)
var _ration_day: Dictionary = {}   # item -> day its ration was taken
var _gift_day: Dictionary = {}     # npc id -> day of the last gift
var _good_talk_day: Dictionary = {}   # npc id -> day of the last live talk that counted
var _trip: Dictionary = {}           # npc id -> the day they spend outside the village
var _names: Dictionary = {}          # word -> the name the player gave
var _koi_day: int = -1
var _gift := {"id": "", "quality": 0}   # the gift being talked about (not saved)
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
			if StringName(n.get("item", "")) == item:
				return maxi(int(n["qty"]) - inventory.total_of(item), 0)
	return 0

## What the player may take from a rack or storehouse now: today's shared ration, or
## more if a quest needs more.
func available(item: StringName) -> int:
	var left := ration(item) \
		if int(_ration_day.get(String(item), -1)) != TimeManager.day_index else 0
	return maxi(left, still_needed(item))

## A day's share of `item`, more for a practised gatherer.
func ration(item: StringName) -> int:
	var n := int(RATION.get(String(item), 0))
	if n > 0 and Skills.has_perk("extra_" + String(RATION_PERK[String(item)])):
		n += 2 if item == &"firewood" else 1
	return n + (1 if n > 0 and Meals.is_active("share") else 0)

func take_ration(item: StringName) -> void:
	if int(_ration_day.get(String(item), -1)) != TimeManager.day_index:
		Skills.gain("gathering", 8)
	_ration_day[String(item)] = TimeManager.day_index

func quest_ready(id: String) -> bool:
	return quest_state(id) == "active" and has_all(quest(id)["needs"])

func has_all(needs: Array) -> bool:
	if not is_instance_valid(inventory):
		return false
	for n: Dictionary in needs:
		if _have(n) < int(n["qty"]):
			return false
	return true

## How much of a quest's need is carried: an item, or any dish the player cooked.
func _have(need: Dictionary) -> int:
	if not is_instance_valid(inventory):
		return 0
	if not bool(need.get("dish", false)):
		return inventory.total_of(StringName(need["item"]))
	var n := 0
	for inst in inventory.slots():
		n += inst.quantity if inst.quality > 0 else 0
	return n

func complete_quest(id: String) -> bool:
	id = _resolve(id)
	if not quest_ready(id):
		return false
	# State first: the inventory changes below may trigger an autosave.
	if _is_daily(id):
		_quest_state.erase(id)
		_daily_done_day = TimeManager.day_index
		Goals.count("errands")
	else:
		_quest_state[id] = "done"
	var q := quest(id)
	hand_over(q["needs"])
	for r: Dictionary in q.get("reward", []):
		inventory.add_item(StringName(r["item"]), int(r["qty"]))
		WorldEvents.notice_posted.emit("ได้รับ %s x%d" % [r["label"], int(r["qty"])])
	for npc: String in q.get("affinity", {}):
		_affinity[npc] = affinity(npc) + int(q["affinity"][npc])
	_changed("quest_done")
	return true

## Needs as the screens show them.
func needs_now(needs: Array) -> Array:
	return needs.map(func(n): return {"label": n["label"], "where": n["where"],
		"have": mini(_have(n), int(n["qty"])), "qty": int(n["qty"])})

## Give up what was asked for: the items, and the best dishes.
func hand_over(needs: Array) -> void:
	for n: Dictionary in needs:
		if not bool(n.get("dish", false)):
			inventory.remove_item(StringName(n["item"]), int(n["qty"]))
			continue
		for i in int(n["qty"]):   # the best dishes; the talk is about the first
			var dish := inventory.best_dish()
			if i == 0:
				_gift = {"id": String(dish.definition_id), "quality": dish.quality}
			inventory.take_one(dish)

## Everything the player has agreed to do: [{"title", "ready", "where", "needs":
## [{"label", "where", "have", "qty"}]}], oldest first.
func active_quests() -> Array:
	var out: Array = []
	for id: String in _quest_state:
		if _quest_state[id] != "active":
			continue
		var q := quest(id)
		var needs := needs_now(q["needs"])
		var where := String(_doing.get(String(q.get("giver", "")), {}).get("where", ""))
		out.append({"title": q["title"], "giver": q["giver"], "ready": quest_ready(id), "needs": needs,
			"where": String(q.get("return_text", "")) + (" (%s)" % where if where != "" else "")})
	return out

# --- flags / relationship ---------------------------------------------------

func has_flag(flag: String) -> bool:
	return _flags.has(flag)

## What a villager is up to: the place once there ("" on the way), and its name for
## the player.
func set_doing(npc: String, place: String, where: String) -> void:
	_doing[npc] = {"place": place, "where": where}

func is_doing(npc: String, places: Array) -> bool:
	return String(_doing.get(npc, {}).get("place", "")) in places

## Letters and digits only: it is shown everywhere, and told to the live talk.
static func tidy_name(from: String) -> String:
	var out := ""
	for c in from.strip_edges():
		var u := c.unicode_at(0)
		if (u >= 0x0E01 and u <= 0x0E5B) or (u >= 48 and u <= 57) or (u | 32) >= 97 and (u | 32) <= 122:
			out += c
	return out.left(NAME_LIMIT)

func give_name(word: String, value: String) -> void:
	var tidy := tidy_name(value)
	if tidy != "":
		_names[word] = tidy
		_changed("named")

func fill(text: String) -> String:
	for word: String in UNNAMED:
		text = text.replace("{%s}" % word, String(_names.get(word, UNNAMED[word])))
	if "{favour_" in text:
		text = text.replace("{favour_ask}", Bonds.words("ask")).replace("{favour_give}", Bonds.words("give"))
	return text

func koi_fed_today() -> bool:
	return _koi_day == TimeManager.day_index

func feed_koi(inv: PlayerInventory) -> bool:
	if koi_fed_today() or inv.total_of(&"rice") < 1:
		return false
	inv.remove_item(&"rice", 1)
	_koi_day = TimeManager.day_index
	Goals.count("koi")
	WorldEvents.notice_posted.emit(fill("{koi}โผล่ขึ้นมากิน วันนี้ปลาคึกคักเป็นพิเศษ"))
	_changed("koi_fed")
	return true

## A villager's day out: "none", "soon", "today" (gone) or "back".
func trip(npc: String) -> String:
	if not _trip.has(npc):
		return "none"
	var day := int(_trip[npc])
	if TimeManager.day_index < day:
		return "soon"
	return "today" if TimeManager.day_index == day and TimeManager.minutes_into_day < TRIP_BACK else "back"

## The place they have settled at, "" while on the way.
func place_of(npc: String) -> String:
	return String(_doing.get(npc, {}).get("place", ""))

## Something done together (Together).
func grow_closer(npc: String) -> void:
	_affinity[npc] = affinity(npc) + 1

func where_is(npc: String) -> String:
	return String(_doing.get(npc, {}).get("where", ""))

## A real talk, once a day at most. What it is worth is decided here, never by the model.
func good_talk(npc: String) -> bool:
	if int(_good_talk_day.get(npc, -1)) == TimeManager.day_index:
		return false
	_good_talk_day[npc] = TimeManager.day_index
	_affinity[npc] = affinity(npc) + 1
	_changed("good_talk")
	return true

func affinity(npc: String) -> int:
	return int(_affinity.get(npc, 0))

## One dish a day per person.
func can_gift(npc: String) -> bool:
	return is_instance_valid(inventory) and inventory.best_dish() != null \
		and int(_gift_day.get(npc, -1)) != TimeManager.day_index

## Hand over the best dish. A good one, or a favourite, counts for more.
func gift_dish(npc: String) -> bool:
	if not can_gift(npc):
		return false
	var dish := inventory.best_dish()
	_gift = {"id": String(dish.definition_id), "quality": dish.quality}
	_gift_day[npc] = TimeManager.day_index
	inventory.take_one(dish)
	_affinity[npc] = affinity(npc) + 1 + (1 if int(_gift["quality"]) >= 4 else 0) \
		+ (1 if _gift["id"] == Villagers.get_one(npc).get("favourite", "") else 0) \
		+ (1 if Meals.is_active("warm") else 0)
	Goals.count("gifts")
	_changed("gift")
	return true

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
			"doing":
				ok = true
				for npc: String in v:
					ok = ok and String(_doing.get(npc, {}).get("place", "")) == String(v[npc])
			"minute_between": ok = TimeManager.minutes_into_day >= int(v[0]) and TimeManager.minutes_into_day < int(v[1])
			"can_gift": ok = can_gift(String(v))
			"not_can_gift": ok = not can_gift(String(v))
			"gift_is": ok = String(_gift["id"]) == String(v)
			"gift_quality": ok = int(_gift["quality"]) >= int(v)
			"trip":
				ok = true
				for npc: String in v:
					ok = ok and trip(npc) == String(v[npc])
			"can_do": ok = Together.can(String(v))
			"placed": ok = Village.count_placed() >= int(v)
			"bond":
				ok = true
				for k: String in v:
					ok = ok and Bonds.level(k) >= int(v[k])
			"every": ok = posmod(TimeManager.day_index, int(v[0])) == int(v[1])   # [of so many days, which]
			"favour_from": ok = not Bonds.offer(String(v)).is_empty()
			"favour_to": ok = String(Bonds.carried().get("to", "")) == String(v)
			"hall": ok = Hall.state() == String(v)
			"hall_talk": ok = Hall.talk() == String(v)
			"can_learn": ok = Library.can_learn() == bool(v)
			"comfort": ok = Village.comfort() >= int(v)
			"flag": ok = has_flag(String(v))
			"not_flag": ok = not has_flag(String(v))
			"talked_today": ok = int(_last_talk.get(String(v), -1)) == TimeManager.day_index
			"block": ok = TimeManager.TimeBlock.find_key(TimeManager.current_block()) in v
			"not_block": ok = TimeManager.TimeBlock.find_key(TimeManager.current_block()) not in v
			"weather": ok = Seasons.weather_key() in v
			"season": ok = Seasons.id() in v
			"festival": ok = Seasons.is_on(String(v))
			"festival_open": ok = Seasons.is_on(String(v), true)
			"festival_ready": ok = Seasons.is_ready(String(v))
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
			"gift_dish": ok = gift_dish(v) and ok
			"linger_until":   # a long talk; never runs into the next day
				if TimeManager.minutes_into_day < int(v):
					TimeManager.skip_to(int(v))
			"trip": _trip[v] = TimeManager.day_index + 1
			"give_piece": Village.give(v)
			"plan": ok = Together.begin(v) and ok
			"open_shop": WorldEvents.shop_requested.emit()
			"open_books": WorldEvents.library_requested.emit()
			"call_hall": ok = Hall.call_everyone() and ok
			"carry": ok = Bonds.carry(v) and ok
			"hand_over": ok = Bonds.hand_over(v) and ok
			"teach": ok = Library.teach(v) and ok
			"koi_rises": WorldEvents.koi_rose.emit()
			"celebrate": ok = Seasons.celebrate(v) and ok
			"ending": WorldEvents.ending_reached.emit()
			"move_to": WorldEvents.scene_moved.emit(v)
			"rest_until": TimeManager.skip_to(int(REST_MINUTE[v]))
			"sleep_home":
				TimeManager.skip_to(int(REST_MINUTE[v]))
				Village.woke_at_home()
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
		"daily_done_day": _daily_done_day, "ration_day": _ration_day.duplicate(),
		"gift_day": _gift_day.duplicate(), "good_talk_day": _good_talk_day.duplicate(),
		"trip": _trip.duplicate(), "names": _names.duplicate(), "koi_day": _koi_day}

func load_save_data(data: Dictionary) -> void:
	_quest_state.clear()
	var saved: Dictionary = data.get("quests", {})
	for id in saved:
		if _quests.has(id) and saved[id] in ["active", "done"]:
			_quest_state[id] = saved[id]
	_daily_done_day = int(data.get("daily_done_day", -1))
	_ration_day = (data.get("ration_day", {}) as Dictionary).duplicate()
	_gift_day = (data.get("gift_day", {}) as Dictionary).duplicate()
	_good_talk_day = (data.get("good_talk_day", {}) as Dictionary).duplicate()
	_koi_day = int(data.get("koi_day", -1))
	_names.clear()
	for word: String in data.get("names", {}):
		_names[word] = tidy_name(String(data["names"][word]))
	_trip = (data.get("trip", {}) as Dictionary).duplicate()
	_flags.clear()
	for f in data.get("flags", []):
		_flags[String(f)] = true
	_affinity = (data.get("affinity", {}) as Dictionary).duplicate()
	_last_talk = (data.get("last_talk", {}) as Dictionary).duplicate()
	WorldEvents.story_changed.emit()
