class_name Villagers
extends RefCounted
## Who lives here (data/villagers.json): id, name, body, where the region first puts them,
## walking speed, favourite dish, `size` beside a grown-up and `stoop` of the back, `eyes` (colour; width, opening, rise of the corner,
## lashes; age). Everything else about a villager is found by the id:
## data/dialogue, schedules, npc_profiles and activities.

const FILE := "res://data/villagers.json"
const GROUP := &"villagers"
## The second bodies of those inside the house the player is in (HousePeople).
const INSIDE := &"villagers_inside"

static var _all: Array = []

static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all

static func get_one(id: String) -> Dictionary:
	for v: Dictionary in all():
		if v["id"] == id:
			return v
	return {}

static func name_of(id: String) -> String:
	return String(get_one(id).get("name", id))

static func met(id: String) -> bool:
	return StoryState.has_flag("met_" + id)

## The villager as the player can meet them: in the house with the player, else out in the
## world. Null if neither.
static func body(id: String) -> NpcPrototype:
	var tree := Engine.get_main_loop() as SceneTree
	for n in tree.get_nodes_in_group(INSIDE) + tree.get_nodes_in_group(GROUP):
		if (n as NpcPrototype).dialogue_id == id and not n.is_queued_for_deletion():
			return n
	return null
