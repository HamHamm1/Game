extends Node
## Cooking — recipes (data/recipes/*.json) and the rules that turn ingredients and
## the player's timing into a dish of some quality (GAME_SYSTEMS.md §7). The panel
## only asks and shows; it never decides. Adding a recipe = one JSON file.

const RECIPES_DIR := "res://data/recipes"
## Quality tiers, worst to best. A dish stores 1..5.
const QUALITY_NAMES: Array[String] = ["", "พอกินได้", "ธรรมดา", "ดี", "เยี่ยม", "สมบูรณ์แบบ"]

var _recipes: Dictionary = {}    # id -> definition
var _cooked: Dictionary = {}     # id -> times cooked (familiarity)

func _ready() -> void:
	for file_name in DirAccess.get_files_at(RECIPES_DIR):
		if file_name.get_extension() != "json":
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(RECIPES_DIR.path_join(file_name)))
		if d is Dictionary and d.has("id") and d.has("ingredients") and d.has("steps"):
			_recipes[String(d["id"])] = d
		else:
			push_error("Cooking: %s is not a valid recipe." % file_name)
	SaveManager.register_savable("cooking", self)

func recipes() -> Array:
	var list := _recipes.values()
	list.sort_custom(func(a, b): return int(a.get("order", 0)) < int(b.get("order", 0)))
	return list

func recipe(id: String) -> Dictionary:
	return _recipes.get(id, {})

func is_known(id: String) -> bool:
	return StoryState.matches(recipe(id).get("when", {}))

func can_cook(id: String, inv: PlayerInventory) -> bool:
	if not _recipes.has(id) or not is_known(id):
		return false
	for n: Dictionary in recipe(id)["ingredients"]:
		if inv.total_of(StringName(n["item"])) < int(n["qty"]):
			return false
	return true

## Use up the ingredients. False (and nothing used) if something is missing.
func begin(id: String, inv: PlayerInventory) -> bool:
	if not can_cook(id, inv):
		return false
	for n: Dictionary in recipe(id)["ingredients"]:
		inv.remove_item(StringName(n["item"]), int(n["qty"]))
	return true

## Finish: `timing` 0..1 is how well the steps were timed. Always yields a dish;
## practice with the same recipe helps a little. Returns the quality 1..5.
func finish(id: String, timing: float, inv: PlayerInventory) -> int:
	var score := clampf(timing, 0.0, 1.0) + minf(0.03 * times_cooked(id), 0.15)
	var quality := 1
	for limit: float in [0.25, 0.5, 0.75, 0.92]:
		if score >= limit:
			quality += 1
	_cooked[id] = times_cooked(id) + 1
	inv.add_item(StringName(id), 1, quality)
	AutosaveManager.request_autosave("cooked", true)
	return quality

func times_cooked(id: String) -> int:
	return int(_cooked.get(id, 0))

func get_save_data() -> Dictionary:
	return {"cooked": _cooked.duplicate()}

func load_save_data(data: Dictionary) -> void:
	_cooked = (data.get("cooked", {}) as Dictionary).duplicate()
