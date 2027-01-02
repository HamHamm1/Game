extends Node
## Hall — shared meals in the big hall (data/village/hall.json). Once Ren has had it swept
## the player can call everybody together for an evening: today if it is early enough, else
## tomorrow. Whoever lives here comes to the long tables; the player lays dishes, the meal
## begins, a story goes round, and then there is music. Only the rules are here:
## HallPanel shows them, schedules ask `hall` (StoryState) whether to come.

const FILE := "res://data/village/hall.json"
const FROM := 1060          # everybody sets out
const TO := 1320            # and goes home
const TODAY_UNTIL := 990    # later than this, tomorrow
const GAP := 2              # days from one meal to the next
const LEAST := 2            # dishes on the table
const MOST := 5
const WAIT := 1120          # from here on nobody waits for the last one
const LOG := 12
const PLACE := "in_hall"

var _data: Dictionary = {}
var _night: int = -1        # the evening called for
var _eaten: int = -1        # the day of the last meal
var _talk: String = ""      # the story of the last meal
var _told: Dictionary = {}  # story -> the day it was last told
var _log: Array = []        # [{day, title, dishes}], newest first
var _beats: int = 0         # of the drum tonight (not saved)

func _ready() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	SaveManager.register_savable("hall", self)
	WorldEvents.minute_passed.connect(_on_minute)

func data() -> Dictionary:
	return _data

func is_open() -> bool:
	return StoryState.has_flag("hall_open")

## "can_call", "soon" (called), "on" (they are coming, or there), "eaten" (the rest of
## that evening), or "".
func state() -> String:
	var day := TimeManager.day_index
	var m := TimeManager.minutes_into_day
	if _eaten == day:
		return "eaten" if m < TO else ""
	if _night > day or _night == day and m < FROM:
		return "soon"
	if _night == day:
		return "on" if m < TO else ""
	return "can_call" if why_not() == "" else ""

# --- calling people ---------------------------------------------------------

## The evening a call made now would be for.
func next_night() -> int:
	return TimeManager.day_index + (0 if TimeManager.minutes_into_day < TODAY_UNTIL else 1)

## Why nobody can be called now, "" if they can.
func why_not() -> String:
	if not is_open():
		return "ศาลายังไม่เปิด"
	if _night >= TimeManager.day_index:
		return "นัดไว้แล้ว"
	if _eaten >= 0 and next_night() - _eaten < GAP:
		return "เพิ่งกินด้วยกันไป พักท้องสักวันก่อน"
	if Seasons.is_festival(next_night()):
		return "คืนนั้นมีงานเทศกาล"
	if _data["busy"].any(func(w): return StoryState.matches(w)):
		return "มีนัดสำคัญค้างอยู่ จัดการเรื่องนั้นก่อน"
	return ""

func call_everyone() -> bool:
	if why_not() != "":
		return false
	_night = next_night()
	WorldEvents.notice_posted.emit("นัดแล้ว: %s %s หกโมงเย็นที่ศาลาใหญ่" % [night()["title"], when_text()])
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("hall", true)
	return true

func when_text() -> String:
	return "คืนนี้" if _night == TimeManager.day_index else "พรุ่งนี้"

## What this evening is called and about.
func night() -> Dictionary:
	var fit: Array = _data["nights"].filter(func(n): return not n.has("season") or Seasons.season(_night)["id"] in n["season"])
	return fit[posmod(_night, fit.size())]

## Somebody's favourite that can be cooked now: {"who", "dish"}, or {}.
func wish() -> Dictionary:
	var fit := Villagers.all().filter(func(v): return Villagers.met(v["id"]) and Cooking.is_known(v["favourite"]) \
		and Cooking.recipe(v["favourite"])["ingredients"].all(func(n): return Seasons.find(n.get("item", "")) == n.get("item", "")))
	if fit.is_empty():
		return {}
	var v: Dictionary = fit[posmod(_night, fit.size())]
	return {"who": v["id"], "dish": v["favourite"]}

# --- the meal ---------------------------------------------------------------

func _seated(id: String) -> bool:
	return StoryState.place_of(id) == PLACE

## Names of those still on their way.
func missing() -> Array:
	return Villagers.all().filter(func(v): return Villagers.met(v["id"]) and not _seated(v["id"])).map(func(v): return v["name"])

## Why the meal cannot begin with these dishes, "" if it can.
func not_yet(tray: Array) -> String:
	if state() != "on":
		return "ยังไม่ถึงเวลา"
	if tray.size() < LEAST:
		return "ขออย่างน้อย %d จาน" % LEAST
	if not missing().is_empty() and TimeManager.minutes_into_day < WAIT:
		return "รอ %s ก่อน" % ", ".join(missing())
	return ""

## Everybody eats what is on the tray ([ItemInstance], one entry a dish).
func begin(tray: Array, inv: PlayerInventory) -> bool:
	if tray.size() > MOST or not_yet(tray) != "":
		return false
	var title := String(night()["title"])
	_eaten = TimeManager.day_index
	_beats = 0
	var best: ItemInstance = tray[0]
	var dishes := {}
	for inst: ItemInstance in tray:
		dishes[String(inst.definition_id)] = true
		if inst.quality > best.quality:
			best = inst
	var dish := String(best.definition_id)
	var quality := best.quality
	for inst: ItemInstance in tray:
		inv.take_one(inst)
	var glad: Array = []
	for v: Dictionary in Villagers.all():
		if not Villagers.met(v["id"]) or not _seated(v["id"]):
			continue
		StoryState.grow_closer(v["id"])
		if dishes.has(v["favourite"]):
			StoryState.grow_closer(v["id"])
			glad.append(v["name"])
	Bonds.grow_all(Villagers.all().map(func(v): return v["id"]).filter(func(id): return Villagers.met(id) and _seated(id)), Bonds.SHARED)
	_log.push_front({"day": _eaten, "title": title, "dishes": dishes.keys()})
	_log.resize(mini(_log.size(), LOG))
	_talk = _next_talk()
	_told[_talk] = _eaten
	Goals.count("hall_nights")
	StoryState.apply({"set_flag": "hall_first"})
	if not glad.is_empty():
		WorldEvents.notice_posted.emit("%s ได้กินของโปรด" % ", ".join(glad))
	Meals.share(dish, quality)
	return true

## The story that fits and was told longest ago; one told `once` never comes back.
func _next_talk() -> String:
	var best := ""
	for t: Dictionary in _data["talks"]:
		if not StoryState.matches(t.get("when", {})) or _told.has(t["id"]) and t.get("once", false):
			continue
		if best == "" or int(_told.get(t["id"], -1)) < int(_told.get(best, -1)):
			best = t["id"]
	return best

func talk() -> String:
	return _talk

func past() -> Array:
	return _log

func nights_held() -> int:
	return Goals.value({"stat": "count", "of": "hall_nights"})

# --- the drum ---------------------------------------------------------------

func beat() -> void:
	Sound.play("taiko")
	if state() != "eaten":
		return
	_beats += 1
	if _beats % 5 != 0:
		return
	var here := Villagers.all().filter(func(v): return _seated(v["id"]))
	if here.is_empty():
		return
	for v: Dictionary in here:
		var b := Villagers.body(v["id"])
		if b != null:
			b.wave()
	var who: String = here.pick_random()["id"]
	WorldEvents.notice_posted.emit("%s: %s" % [Villagers.name_of(who), _data["cheers"][who]])

# --- the evening itself -----------------------------------------------------

func _on_minute(day: int, minute: int) -> void:
	if _night != day or _eaten == day:
		return
	if minute == FROM:
		WorldEvents.notice_posted.emit("ทุกคนเริ่มเดินไปศาลาใหญ่แล้ว")
	elif minute == TO:
		WorldEvents.notice_posted.emit("ดึกแล้ว ทุกคนกินข้าวกับผักดองของยาย Fumi แล้วแยกกันกลับ ไว้นัดใหม่ได้")
		WorldEvents.story_changed.emit()

## The evening as a task (same shape as StoryState.active_quests()).
func as_tasks() -> Array:
	var s := state()
	if s != "soon" and s != "on":
		return []
	var needs := [{"dish": true, "qty": LEAST, "label": "อาหารที่ทำเอง", "where": "ทำที่เตาดิน"}]
	return [{"title": night()["title"], "giver": "ren", "ready": StoryState.has_all(needs), "needs": StoryState.needs_now(needs),
		"where": "วางบนโต๊ะยาวในศาลาใหญ่ ก่อน 22:00" if s == "on" else when_text() + " 18:00 ที่ศาลาใหญ่"}]

## For the live talk.
func lines() -> Array[String]:
	match state():
		"soon": return ["%sทุกคนนัดกินข้าวด้วยกันที่ศาลาใหญ่ตอนหกโมงเย็น" % when_text()]
		"on": return ["ตอนนี้ทุกคนกำลังมากินข้าวด้วยกันที่ศาลาใหญ่"]
		"eaten": return ["คืนนี้ทุกคนเพิ่งกินข้าวด้วยกันที่ศาลาใหญ่ Ren กำลังเล่นดนตรี"]
	if nights_held() > 0:
		return ["ทุกคนเคยกินข้าวด้วยกันที่ศาลาใหญ่มาแล้ว %d คืน" % nights_held()]
	return []

func get_save_data() -> Dictionary:
	return {"night": _night, "eaten": _eaten, "talk": _talk, "told": _told.duplicate(), "log": _log.duplicate(true)}

func load_save_data(data: Dictionary) -> void:
	_night = int(data.get("night", -1))
	_eaten = int(data.get("eaten", -1))
	_talk = String(data.get("talk", ""))
	_told = (data.get("told", {}) as Dictionary).duplicate()
	_log = (data.get("log", []) as Array).duplicate(true)
	_beats = 0
