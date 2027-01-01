class_name Homes
extends RefCounted
## The houses that can be entered (data/village/homes.json, in the order of the region's
## HOUSE_LAYOUT): who lives there, which floor plan (HousePlan) is inside, and how it is furnished. The one
## marked `mine` is the player's, furnished from Village instead; a `shared` one is everybody's.

const FILE := "res://data/village/homes.json"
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

## What it says at the door; a house may be called something else `later` in the story.
static func label(id: String) -> String:
	var h := get_one(id)
	var later: Dictionary = h.get("later", {})
	return String(later["label"] if not later.is_empty() and StoryState.matches(later["when"]) else h["label"])

## The floor plan inside.
static func plan(id: String) -> HousePlan:
	return HousePlan.of(String(get_one(id).get("room", "home")))

static func is_mine(id: String) -> bool:
	return bool(get_one(id).get("mine", false))

## Someone who lives there has gone in for the night, or "".
static func asleep(id: String) -> String:
	for who: String in get_one(id).get("who", []):
		if StoryState.place_of(who) == "home":
			return who
	return ""

## Someone who lives there (or anyone, where it is `shared`) is in and awake: the stove is lit, and after dark the house shows
## a light. `cooking`: there is smoke from the roof.
static func has_fire(id: String) -> bool:
	var h := get_one(id)
	return guests(id).any(func(v): return h.get("shared", false) or v["id"] in h.get("who", []))

static func cooking(id: String) -> bool:
	return guests(id).any(func(v): return NpcSchedule.load_for(v["id"]).place(StoryState.place_of(v["id"])).get("does", "") == "cook")

## Villagers whose place right now is inside this house.
static func guests(id: String) -> Array:
	return Villagers.all().filter(func(v):
		var s := NpcSchedule.load_for(v["id"])
		return id != "" and s != null and String(s.place(StoryState.place_of(v["id"])).get("inside", "")) == id)
