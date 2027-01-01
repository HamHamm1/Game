class_name NpcSchedule
extends RefCounted
## Where a villager spends the day (data/schedules/<id>.json): places, and which one
## each part of the day belongs to. Pure data and lookups; NpcRoaming walks it.
##
## A place: `at` [x, z] on the navmesh, optional `via` points walked in a straight
## line after it (up some steps, to a door), `look`, `wander` radius, `indoors`; `like`
## another place: whatever is not given is the same there; `does` (NpcLife.DOES); `seat`
## [x, z] where the feet go once seated, when the seat itself is solid. In a house the
## player can enter: `inside` (Homes), and there `spot`, `look`, `pose` and what it `does` (HousePeople).

const DIR := "res://data/schedules"

static var _cache: Dictionary = {}

var _id: String = ""
var _places: Dictionary = {}
var _day: Array = []          # {from, place}, and `when` for a part of it that comes later in the story
var _rain_place: String = ""
var _events: Array = []      # the story wants them somewhere: {when, from, to, place}

static func load_for(id: String) -> NpcSchedule:
	if _cache.has(id):
		return _cache[id]
	var path := DIR.path_join(id + ".json")
	if not FileAccess.file_exists(path):
		return null
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or not d.has("places") or not d.has("day"):
		push_error("NpcSchedule: %s is not valid." % path)
		return null
	var s := NpcSchedule.new()
	s._id = id
	s._places = d["places"]
	for p: Dictionary in s._places.values():   # the way to one place may be that to another
		if p.has("like"):
			p.merge(s._places[p["like"]])
	s._day = d["day"]
	s._rain_place = String(d.get("rain_place", ""))
	s._events = d.get("events", [])
	_cache[id] = s
	return s

## The place for a minute of the day. Rain sends everyone awake under a roof.
func place_id(minute: int, raining: bool) -> String:
	var id := ""
	for slot: Dictionary in _day:
		if minute >= int(slot["from"]) and StoryState.matches(slot.get("when", {})):
			id = String(slot["place"])
	var plan := Together.place_for(_id) if minute == TimeManager.minutes_into_day else ""
	if plan != "":
		id = plan
	for e: Dictionary in _events:
		if minute >= int(e["from"]) and minute < int(e["to"]) and StoryState.matches(e["when"]):
			id = String(e["place"])
	if raining and _rain_place != "" and not bool(place(id).get("indoors", false)):
		return _rain_place
	return id

## The story needs them somewhere at this minute, or they are in bed: no plans then.
func is_wanted(minute: int) -> bool:
	var p := place(place_id(minute, false))
	return bool(p.get("indoors", false)) and not p.has("spot") \
		or _events.any(func(e): return minute >= int(e["from"]) and minute < int(e["to"]) and StoryState.matches(e["when"]))

func place(id: String) -> Dictionary:
	return _places.get(id, {})

func place_ids() -> Array:
	return _places.keys()

## Every point of the walk in: the navmesh point, then the `via` points.
func path_to(id: String) -> Array[Vector2]:
	var out: Array[Vector2] = [point(place(id)["at"])]
	for p: Array in place(id).get("via", []):
		out.append(point(p))
	return out

static func point(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))
