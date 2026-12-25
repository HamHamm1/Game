extends Node
## Fishing — which fish live in the stream (data/fish/*.json), when they bite, and what
## the player has caught. The panel only asks and shows. Adding a fish = one JSON file
## (plus an item of the same id, unless it is let go again).

const FISH_DIR := "res://data/fish"

var _fish: Dictionary = {}     # id -> definition
var _caught: Dictionary = {}   # id -> how many
var _best: Dictionary = {}     # id -> longest, cm

func _ready() -> void:
	for file_name in DirAccess.get_files_at(FISH_DIR):
		if file_name.get_extension() != "json":
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FISH_DIR.path_join(file_name)))
		if d is Dictionary and d.has("id") and d.has("bites") and d.has("size"):
			_fish[String(d["id"])] = d
		else:
			push_error("Fishing: %s is not a valid fish." % file_name)
	SaveManager.register_savable("fishing", self)

func all() -> Array:
	var list := _fish.values()
	list.sort_custom(func(a, b): return int(a.get("order", 0)) < int(b.get("order", 0)))
	return list

func fish(id: String) -> Dictionary:
	return _fish.get(id, {})

func has_rod() -> bool:
	return StoryState.has_flag("has_rod")

func caught(id: String) -> int:
	return int(_caught.get(id, 0))

func best(id: String) -> float:
	return float(_best.get(id, 0.0))

func total() -> int:
	var n := 0
	for id in _caught:
		n += int(_caught[id])
	return n

## How keen a fish is right now: the best of its `bites` whose `when` holds.
func weight(id: String) -> float:
	var d := fish(id)
	if total() < int(d.get("after", 0)):
		return 0.0
	var w := 0.0
	for b: Dictionary in d["bites"]:
		if StoryState.matches(b.get("when", {})):
			w = maxf(w, float(b["weight"]))
	return w * (2.0 if Meals.is_active("rare") and int(d["order"]) > 1 else 1.0)

## Seconds until something takes the bait.
func wait_time() -> float:
	return randf_range(3.0, 8.0) * (0.75 if Skills.has_perk("reads_water") else 1.0) \
		* (0.6 if Meals.is_active("eager") else 1.0) * (0.8 if StoryState.koi_fed_today() else 1.0) \
		* (0.8 if Together.is_on("fish") else 1.0)

## Seconds to strike once it bites.
func strike_time() -> float:
	return 1.1 + 0.05 * (Skills.level("fishing") - 1) + (0.4 if Meals.is_active("patient") else 0.0)

## Average timing needed to land it.
func land_score() -> float:
	return 0.2 if Skills.has_perk("strong_line") else 0.3

## The fish that takes the bait; `roll` 0..1.
func pick(roll: float) -> String:
	var sum := 0.0
	for id in _fish:
		sum += weight(id)
	var at := roll * sum
	var last := ""
	for id: String in _fish:
		var w := weight(id)
		if w <= 0.0:
			continue
		last = id
		at -= w
		if at < 0.0:
			break
	return last

## Landed: `skill` 0..1 is how well it was played, `luck` 0..1 the rest.
## Returns {"size": cm, "record": bool, "count": how many}.
func land(id: String, skill: float, luck: float, inv: PlayerInventory) -> Dictionary:
	var d := fish(id)
	if Meals.is_active("big_fish"):
		luck = lerpf(luck, 1.0, 0.35)
	var n := 2 if Skills.has_perk("double_catch") and not d.get("release", false) and randf() < 0.2 else 1
	var size := snappedf(lerpf(float(d["size"][0]), float(d["size"][1]), clampf(0.35 * skill + 0.65 * luck, 0.0, 1.0)), 0.1)
	var record := size > best(id)
	_caught[id] = caught(id) + n
	if record:
		_best[id] = size
	if not bool(d.get("release", false)):
		inv.add_item(StringName(id), n)
	StoryState.apply({"set_flag": "caught_" + id})
	Skills.gain("fishing", 6 * int(d["pulls"]) + (6 if record else 0))
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("fish", true)
	return {"size": size, "record": record, "count": n}

func get_save_data() -> Dictionary:
	return {"caught": _caught.duplicate(), "best": _best.duplicate()}

func load_save_data(data: Dictionary) -> void:
	_caught = (data.get("caught", {}) as Dictionary).duplicate()
	_best = (data.get("best", {}) as Dictionary).duplicate()
