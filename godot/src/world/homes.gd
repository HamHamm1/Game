class_name Homes
extends RefCounted
## The houses that can be entered (data/village/homes.json, in the order of the region's
## HOUSE_LAYOUT): who lives there, which room is inside, and how it is furnished. The one
## marked `mine` is the player's, furnished from Village instead.

const FILE := "res://data/village/homes.json"
## Inside measures of the room models (tools/furniture/room.py): width, depth, and the
## length of the side windows.
const ROOMS := {
	"home": {"model": "res://assets/meshes/home/room_home.glb", "size": Vector2(5.4, 6.2), "window": 1.6},
	"hall": {"model": "res://assets/meshes/home/room_hall.glb", "size": Vector2(8.4, 8.2), "window": 1.6},
}
const DOMA := 1.0      # the stone strip inside the door, always kept free

## The house the player is in, "" outdoors.
static var here: String = ""
static var _all: Array = []

static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all

static func get_one(id: String) -> Dictionary:
	for h: Dictionary in all():
		if h["id"] == id:
			return h
	return {}

static func room(id: String) -> Dictionary:
	return ROOMS[String(get_one(id).get("room", "home"))]

static func is_mine(id: String) -> bool:
	return bool(get_one(id).get("mine", false))

## Someone who lives there has gone in for the night, or "".
static func asleep(id: String) -> String:
	for who: String in get_one(id).get("who", []):
		if StoryState.place_of(who) == "home":
			return who
	return ""

## Villagers whose place right now is inside this house.
static func guests(id: String) -> Array:
	return Villagers.all().filter(func(v):
		var s := NpcSchedule.load_for(v["id"])
		return id != "" and s != null and String(s.place(StoryState.place_of(v["id"])).get("inside", "")) == id)
