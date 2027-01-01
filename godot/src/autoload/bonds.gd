extends Node
## Bonds — how well the villagers know each other (data/bonds.json). Every two of them have
## points and a level. It grows by itself when two or three spend an hour in one place, by
## talk the player overhears, by evenings everybody shares, and most of all by things the
## player carries from one to the other (favours, one a day). Schedules, overheard talk and
## conversations ask for a level with the condition `bond` {"gen+mio": 2} (StoryState).

const FILE := "res://data/bonds.json"
const FRIENDS := 2          # the level at which they visit each other
const FAVOUR := 3
const HEARD := 1
const SHARED := 1
const HOUR := 60            # minutes in one place that count for a day
const STEP := 20
const NEAR := 6.0
const CROWD := 3            # with more people around it is not about the two

var _levels: Array = []
var _pairs: Dictionary = {}     # key -> {who, start, tie, texts}
var _favours: Dictionary = {}   # id -> favour
var _points: Dictionary = {}    # key -> points gained on top of `start`
var _ahead: Array = []          # keys of those who spend time together today
var _carried: String = ""       # the favour in the player's hands
var _given: Dictionary = {}     # favour -> the day it was handed over
var _last: String = ""          # the favour being talked about (not saved)

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_levels = d["levels"]
	for p: Dictionary in d["pairs"]:
		_pairs[key(p["who"][0], p["who"][1])] = p
	for f: Dictionary in d["favours"]:
		_favours[String(f["id"])] = f
	SaveManager.register_savable("bonds", self)
	WorldEvents.day_started.connect(_on_day)

static func key(a: String, b: String) -> String:
	return a + "+" + b if a < b else b + "+" + a

func pairs() -> Dictionary:
	return _pairs

func favours() -> Dictionary:
	return _favours

# --- how close they are -----------------------------------------------------

func points(k: String) -> int:
	return int(_pairs.get(k, {}).get("start", 0)) + int(_points.get(k, 0))

func level(k: String) -> int:
	var out := 0
	for i in _levels.size():
		if points(k) >= int(_levels[i]["at"]):
			out = i
	return out

func level_name(k: String) -> String:
	return String(_levels[level(k)]["label"])

func level_names() -> Array:
	return _levels.map(func(l): return l["label"])

## How far towards the next level, 1 at the top.
func progress(k: String) -> float:
	var l := level(k)
	if l + 1 >= _levels.size():
		return 1.0
	var from := int(_levels[l]["at"])
	return float(points(k) - from) / (int(_levels[l + 1]["at"]) - from)

## What there is to say about the two now.
func text(k: String) -> String:
	var out := ""
	for t: Dictionary in _pairs[k]["texts"]:
		if level(k) >= int(t["level"]):
			out = String(t["text"])
	return out

## Everyone the player has met, as pairs with this villager, closest first.
func of(npc: String) -> Array:
	var out: Array = []
	for v: Dictionary in Villagers.all():
		if v["id"] != npc and Villagers.met(v["id"]):
			out.append({"id": v["id"], "key": key(npc, v["id"])})
	out.sort_custom(func(a, b): return points(a["key"]) > points(b["key"]))
	return out

func _known(k: String) -> bool:
	return _pairs[k]["who"].all(func(id): return Villagers.met(id))

## Pairs the player knows who are friends or more, without those who always were.
func friends() -> int:
	return _pairs.keys().filter(func(k): return _known(k) and level(k) >= FRIENDS and int(_pairs[k]["start"]) < int(_levels[FRIENDS]["at"])).size()

func grow(k: String, by: int) -> void:
	if not _pairs.has(k) or by <= 0:
		return
	var was := level(k)
	_points[k] = mini(int(_points.get(k, 0)) + by, int(_levels[-1]["at"]) - int(_pairs[k]["start"]))
	if level(k) > was and _known(k):
		var who: Array = _pairs[k]["who"].map(Villagers.name_of)
		WorldEvents.notice_posted.emit("%s กับ %s: ตอนนี้%s" % [who[0], who[1], level_name(k)])
		WorldEvents.story_changed.emit()

## Something all of these shared: an exchange, a supper, a festival.
func grow_all(ids: Array, by: int) -> void:
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			grow(key(ids[i], ids[j]), by)

# --- days together ----------------------------------------------------------

func _on_day(_day: int) -> void:
	for k: String in _ahead:
		grow(k, 1)
	_ahead = together_today()

## Who will spend an hour in one place today with hardly anyone else there.
func together_today() -> Array:
	var minutes := {}
	for m in range(300, 1400, STEP):
		var at := {}
		for v: Dictionary in Villagers.all():
			var s := NpcSchedule.load_for(v["id"])
			var p := s.place(s.place_id(m, false))
			if p.has("inside") and p["inside"] != "mine" or not bool(p.get("indoors", false)):
				at[v["id"]] = [String(p.get("inside", "")), s.path_to(s.place_id(m, false))[-1]]
		for a: String in at:
			var here: Array = at.keys().filter(func(b): return at[b][0] == at[a][0] and (at[a][0] != "" or at[a][1].distance_to(at[b][1]) < NEAR))
			if here.size() > CROWD:
				continue
			for b: String in here:
				if a < b:
					minutes[key(a, b)] = int(minutes.get(key(a, b), 0)) + STEP
	return minutes.keys().filter(func(k): return minutes[k] >= HOUR)

# --- favours ----------------------------------------------------------------

func carried() -> Dictionary:
	return _favours.get(_carried, {})

## What this villager would like taken to someone: the one sent longest ago. {} if none.
func offer(npc: String) -> Dictionary:
	if _carried != "" or _given.values().has(TimeManager.day_index):
		return {}
	var best := {}
	for f: Dictionary in _favours.values():
		if f["from"] != npc or not Villagers.met(npc) or not Villagers.met(f["to"]) or not StoryState.matches(f.get("when", {})):
			continue
		if best.is_empty() or int(_given.get(f["id"], -1)) < int(_given.get(best["id"], -1)):
			best = f
	return best

func carry(npc: String) -> bool:
	var f := offer(npc)
	if f.is_empty():
		return false
	_carried = f["id"]
	WorldEvents.notice_posted.emit("รับฝาก: %s ถึง %s" % [f["what"], Villagers.name_of(f["to"])])
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("favour", true)
	return true

func hand_over(npc: String) -> bool:
	var f := carried()
	if f.is_empty() or f["to"] != npc:
		return false
	_last = _carried
	_carried = ""
	_given[_last] = TimeManager.day_index
	StoryState.grow_closer(npc)
	Goals.count("favours")
	grow(key(f["from"], npc), FAVOUR)
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("favour", true)
	return true

## The words of a favour inside a conversation ({favour_ask}, {favour_give}).
func words(which: String) -> String:
	if which == "ask":
		return String(offer(DialogueManager.npc_id).get("ask", "…"))
	return String(_favours.get(_last, {}).get("give", "…"))

## As a task (same shape as StoryState.active_quests()).
func as_tasks() -> Array:
	var f := carried()
	if f.is_empty():
		return []
	var to := Villagers.name_of(f["to"])
	var where := StoryState.where_is(f["to"])
	return [{"title": "ของฝากจาก " + Villagers.name_of(f["from"]), "giver": f["from"], "ready": true,
		"needs": [{"label": f["what"], "where": "", "have": 1, "qty": 1}],
		"where": "เอาไปให้ %s%s" % [to, " (%s)" % where if where != "" else ""]}]

# --- for the live talk ------------------------------------------------------

func lines(npc: String) -> Array[String]:
	var out: Array[String] = []
	for o: Dictionary in of(npc):
		out.append("เธอกับ %s (%s) %s: %s" % [Villagers.name_of(o["id"]), _pairs[o["key"]]["tie"], level_name(o["key"]), text(o["key"])])
	if carried().get("to", "") == npc:
		out.append("เขาถือของฝากจาก %s มาให้เธอ แต่ยังไม่ได้ส่งให้" % Villagers.name_of(carried()["from"]))
	return out

# --- save -------------------------------------------------------------------

func get_save_data() -> Dictionary:
	return {"points": _points.duplicate(), "ahead": _ahead.duplicate(), "carried": _carried, "given": _given.duplicate()}

func load_save_data(data: Dictionary) -> void:
	_points.clear()
	for k: String in data.get("points", {}):
		if _pairs.has(k):
			_points[k] = int(data["points"][k])
	_ahead = (data.get("ahead", []) as Array).duplicate()
	_carried = String(data.get("carried", ""))
	if not _favours.has(_carried):
		_carried = ""
	_given.clear()
	for id: String in data.get("given", {}):
		_given[id] = int(data["given"][id])
	_last = ""
