class_name Villagers
extends RefCounted
## Who lives here (data/villagers.json): id, name, body, where the region first puts them,
## walking speed, favourite dish, `size` beside a grown-up and `stoop` of the back. Everything else about a villager is found by the id:
## data/dialogue, schedules, npc_profiles and activities.

const FILE := "res://data/villagers.json"
const GROUP := &"villagers"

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

## The villager standing in the world, or null.
static func body(id: String) -> NpcPrototype:
	for n in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GROUP):
		if (n as NpcPrototype).dialogue_id == id and not n.is_queued_for_deletion():
			return n
	return null
