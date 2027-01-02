extends Node
## Seasons — the turning of the village year (data/seasons/seasons.json). The cherries
## hold their blossom until Haruki's story has reached its end; two days later summer
## comes, and from then on each season lasts DAYS days with one small festival.
## Only answers questions and holds the festival; SeasonFx shows it.

const FILE := "res://data/seasons/seasons.json"
const DAYS := 5
const FESTIVAL_DAY := 3     # the fourth day, counted from 0
const LINGER := 2           # days between the end of the story and summer

var _all: Array = []
var _since: int = -1        # the day the first summer begins, -1 while the story waits
var _kept: int = -1         # the day of the last festival held

func _ready() -> void:
	_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	SaveManager.register_savable("seasons", self)
	WorldEvents.day_started.connect(_on_day)
	WorldEvents.game_loaded.connect(_begin)

func all() -> Array:
	return _all

# --- the calendar -----------------------------------------------------------

func _index(day: int) -> int:
	return 0 if _since < 0 or day < _since else (1 + (day - _since) / DAYS) % _all.size()

func season(day: int = TimeManager.day_index) -> Dictionary:
	return _all[_index(day)]

func id() -> String:
	return season()["id"]

## Day of the season from 1; 0 while the first spring is still waiting.
func day_of(day: int = TimeManager.day_index) -> int:
	return 0 if _since < 0 or day < _since else (day - _since) % DAYS + 1

func is_festival(day: int = TimeManager.day_index) -> bool:
	return day_of(day) == FESTIVAL_DAY + 1

## Days until the next festival, -1 while the year waits.
func festival_in() -> int:
	return -1 if day_of() == 0 else posmod(FESTIVAL_DAY + 1 - day_of(), DAYS)

func _begin() -> void:
	if _since < 0 and StoryState.has_flag("story_done"):
		_since = TimeManager.day_index + LINGER

func _on_day(day: int) -> void:
	_begin()
	if day_of(day) == 1:
		WorldEvents.notice_posted.emit(String(season()["arrives"]))
	elif is_festival(day):
		WorldEvents.notice_posted.emit("คืนนี้มีงาน: " + String(season()["festival"]["title"]))
	WorldEvents.story_changed.emit()

# --- what the season changes ------------------------------------------------

## What a place that gives `item` in spring gives now.
func find(item: String) -> String:
	return String(season()["finds"].get(item, item))

## The name of the weather for conditions and people: rain falls as snow in winter.
func is_snowing() -> bool:
	return id() == "winter" and WeatherManager.current_state() == WeatherTypes.State.LIGHT_RAIN

func weather_key() -> String:
	return "SNOW" if is_snowing() else String(WeatherTypes.State.find_key(WeatherManager.current_state()))

func weather_name() -> String:
	return "หิมะโปรย" if is_snowing() else UiKit.weather_name(WeatherManager.current_state())

## For the clock: where the year stands.
func date_text() -> String:
	return "วันที่ %d  %s" % [TimeManager.day_index + 1, season()["label"]]

# --- festivals --------------------------------------------------------------

func was_kept() -> bool:
	return _kept == TimeManager.day_index

## Today is this season's festival; `open` = and it has not been held yet.
func is_on(season_id: String, open: bool = false) -> bool:
	return id() == season_id and is_festival() and not (open and was_kept())

func is_ready(season_id: String) -> bool:
	return is_on(season_id, true) and StoryState.has_all(season()["festival"]["bring"])

## Hold it: what was brought goes in the middle, everyone comes a little closer.
func celebrate(season_id: String) -> bool:
	if not is_ready(season_id):
		return false
	_kept = TimeManager.day_index
	StoryState.hand_over(season()["festival"]["bring"])
	for v: Dictionary in Villagers.all():
		if Villagers.met(v["id"]):
			StoryState.grow_closer(v["id"])
	Bonds.grow_all(Villagers.all().map(func(v): return v["id"]).filter(Villagers.met), Bonds.SHARED)
	Goals.count("festivals")
	StoryState.apply({"set_flag": "fest_" + season_id})
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("festival", true)
	return true

## How many different festivals have been held.
func kinds_kept() -> int:
	return _all.filter(func(s): return StoryState.has_flag("fest_" + s["id"])).size()

## The night still glows: from the moment it is held until people go home.
func is_glowing() -> bool:
	return is_festival() and was_kept() and TimeManager.minutes_into_day < 1410

## Today's festival as a task (same shape as StoryState.active_quests()).
func as_tasks() -> Array:
	if not is_festival() or was_kept() or TimeManager.minutes_into_day >= int(season()["festival"]["to"]):
		return []
	var f: Dictionary = season()["festival"]
	return [{"title": f["title"], "giver": f["host"], "ready": StoryState.has_all(f["bring"]),
		"needs": StoryState.needs_now(f["bring"]), "where": f["meet"]}]

## For the live talk.
func lines() -> Array[String]:
	var s := season()
	var out: Array[String] = ["ช่วงนี้ของปี: %s (%s)" % [s["label"], s["text"]]]
	var n := festival_in()
	if n >= 0:
		var when := "คืนนี้" if n == 0 else "พรุ่งนี้" if n == 1 else "อีก %d วัน" % n
		if n == 0 and was_kept():
			out.append("คืนนี้ทุกคนฉลอง %s ด้วยกันแล้ว" % s["festival"]["title"])
		elif n <= FESTIVAL_DAY:
			out.append("%sมี%s ที่%s ทุกคนจะมา" % [when, s["festival"]["title"], s["festival"]["where"]])
	return out

func get_save_data() -> Dictionary:
	return {"since": _since, "kept": _kept}

func load_save_data(data: Dictionary) -> void:
	_since = int(data.get("since", -1))
	_kept = int(data.get("kept", -1))
