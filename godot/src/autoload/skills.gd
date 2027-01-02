extends Node
## Skills — what the player gets better at by doing it (data/skills/*.json). Each has
## levels 1..10 and three perks. Other systems ask `level`, `has_perk`; nothing else
## stores progress. Every rule a level changes is a query here, in one place.

const DIR := "res://data/skills"
const MAX_LEVEL := 10

var _skills: Dictionary = {}   # id -> definition
var _xp: Dictionary = {}       # id -> total points

func _ready() -> void:
	for file_name in DirAccess.get_files_at(DIR):
		if file_name.get_extension() != "json":
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(file_name)))
		if d is Dictionary and d.has("id") and d.has("perks"):
			_skills[String(d["id"])] = d
		else:
			push_error("Skills: %s is not a valid skill." % file_name)
	SaveManager.register_savable("skills", self)

func all() -> Array:
	var list := _skills.values()
	list.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
	return list

## Total points needed to reach a level: 0, 30, 75, 135, 210 ...
static func points_for(level_wanted: int) -> int:
	var n := level_wanted - 1
	return 30 * n + 15 * n * (n - 1) / 2

func ids() -> Array:
	return _skills.keys()

func level(id: String) -> int:
	var out := 1
	while out < MAX_LEVEL and points(id) >= points_for(out + 1):
		out += 1
	return out

func points(id: String) -> int:
	return int(_xp.get(id, 0))

## 0..1 of the way to the next level (1 when there is none).
func progress(id: String) -> float:
	var l := level(id)
	if l >= MAX_LEVEL:
		return 1.0
	return inverse_lerp(points_for(l), points_for(l + 1), points(id))

func label_of(id: String) -> String:
	return String(_skills[id]["label"])

func has_perk(perk: String) -> bool:
	for id: String in _skills:
		for p: Dictionary in _skills[id]["perks"]:
			if p["id"] == perk:
				return level(id) >= int(p["level"])
	return false

func gain(id: String, amount: int) -> void:
	var before := level(id)
	_xp[id] = points(id) + roundi(amount * (1.5 if Meals.is_active("bright") else 1.0))
	var now := level(id)
	if now == before:
		return
	WorldEvents.notice_posted.emit("%s ขึ้นเป็นระดับ %d" % [_skills[id]["label"], now])
	for p: Dictionary in _skills[id]["perks"]:
		if int(p["level"]) > before and int(p["level"]) <= now:
			WorldEvents.notice_posted.emit("ความสามารถใหม่: %s" % p["label"])
	WorldEvents.story_changed.emit()

# --- what the levels change --------------------------------------------------

## How forgiving the timing bar is (1 = as at level 1).
func steadiness(id: String) -> float:
	return 1.0 + 0.05 * (level(id) - 1)

## How fast the timing bar sweeps.
func tempo(id: String) -> float:
	return (0.88 if has_perk("steady_hands") and id == "cooking" else 1.0) \
		* (0.8 if Meals.is_active("calm") else 1.0)

func get_save_data() -> Dictionary:
	return {"xp": _xp.duplicate()}

func load_save_data(data: Dictionary) -> void:
	_xp = (data.get("xp", {}) as Dictionary).duplicate()
