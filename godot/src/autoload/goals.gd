extends Node
## Goals — long-term aims (data/goals/goals.json) with a reward to collect once. How far
## along a goal is comes from the systems that own the facts (`value`); only what nobody
## else counts is kept here.

const FILE := "res://data/goals/goals.json"
const STATS: Array[String] = ["cooked", "recipes", "best_dish", "fish", "species", "longest",
	"skill", "affinity", "flag", "quest", "count",
	"placed", "earned", "found", "festivals", "comfort", "books", "bonds"]

var _goals: Array = []
var _claimed: Dictionary = {}   # id -> true
var _counts: Dictionary = {}    # things only counted here: eaten, gifts, errands

func _ready() -> void:
	_goals = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	SaveManager.register_savable("goals", self)

func all() -> Array:
	return _goals

func count(what: String) -> void:
	_counts[what] = int(_counts.get(what, 0)) + 1

func value(g: Dictionary) -> int:
	var of := String(g.get("of", ""))
	match String(g["stat"]):
		"cooked": return Cooking.total()
		"recipes": return Cooking.recipes().filter(func(r): return Cooking.times_cooked(r["id"]) > 0).size()
		"best_dish":
			var top := 0
			for r: Dictionary in Cooking.recipes():
				top = maxi(top, Cooking.best(r["id"]))
			return top
		"fish": return Fishing.total()
		"species": return Fishing.all().filter(func(f): return Fishing.caught(f["id"]) > 0).size()
		"longest": return int(Fishing.best(of))
		"skill": return Skills.level(of)
		"affinity": return StoryState.affinity(of)
		"flag": return int(StoryState.has_flag(of))
		"quest": return int(StoryState.quest_state(of) == "done")
		"placed": return Village.count_placed(of)
		"comfort": return Village.comfort()
		"earned": return Village.earned
		"bonds": return Bonds.friends()
		"books": return Library.read_count()
		"festivals": return Seasons.kinds_kept()
		"found": return Cooking.found()
		"count": return int(_counts.get(of, 0))
	push_error("Goals: unknown stat '%s'" % g["stat"])
	return 0

func is_claimed(g: Dictionary) -> bool:
	return _claimed.has(g["id"])

func can_claim(g: Dictionary) -> bool:
	return not is_claimed(g) and value(g) >= int(g["target"])

func waiting() -> int:
	return _goals.filter(can_claim).size()

func claim(g: Dictionary, inv: PlayerInventory) -> bool:
	if not can_claim(g) or inv == null:
		return false
	_claimed[g["id"]] = true
	for r: Dictionary in g.get("reward", []):
		inv.add_item(StringName(r["item"]), int(r["qty"]), int(r.get("quality", 0)))
	if g.has("coins"):
		Village.add_coins(int(g["coins"]))
	for id: String in g.get("points", {}):
		Skills.gain(id, int(g["points"][id]))
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("goal", true)
	return true

static func reward_text(g: Dictionary) -> String:
	var parts: Array[String] = []
	if g.has("coins"):
		parts.append("%d เหรียญ" % int(g["coins"]))
	for r: Dictionary in g.get("reward", []):
		parts.append("%s x%d" % [ItemRegistry.label_of(StringName(r["item"])), int(r["qty"])])
	for id: String in g.get("points", {}):
		parts.append("ประสบการณ์%s +%d" % [Skills.label_of(id), int(g["points"][id])])
	return ", ".join(parts)

func get_save_data() -> Dictionary:
	return {"claimed": _claimed.keys(), "counts": _counts.duplicate()}

func load_save_data(data: Dictionary) -> void:
	_claimed.clear()
	for id in data.get("claimed", []):
		_claimed[String(id)] = true
	_counts = (data.get("counts", {}) as Dictionary).duplicate()
