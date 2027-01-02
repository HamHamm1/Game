class_name Ambience
extends Node3D
## The sound of the village: wind, rain, crickets at night, birds by day, and the
## stream, which is heard from its nearest point. Follows the clock and the weather;
## indoors everything is muffled down.

const SILENT := -60.0
const FADE := 14.0   # dB per second

var _player: Node3D
var _regions: RegionLoader
var _beds: Dictionary = {}    # name -> AudioStreamPlayer
var _water: AudioStreamPlayer3D
var _indoors: bool = false
var _bird_in: float = 3.0
var _tick: float = 0.0

func setup(player: Node3D, regions: RegionLoader) -> void:
	_player = player
	_regions = regions

func _ready() -> void:
	for id: String in ["wind", "rain", "crickets"]:
		var p := AudioStreamPlayer.new()
		p.stream = Sound.loop(id)
		p.volume_db = SILENT
		add_child(p)
		_beds[id] = p
	_water = AudioStreamPlayer3D.new()
	_water.stream = Sound.loop("stream")
	_water.unit_size = 5.0
	_water.max_distance = 32.0
	_water.volume_db = -11.0
	_water.panning_strength = 0.6
	add_child(_water)
	_water.play()
	WorldEvents.location_entered.connect(func(_p: String): _set_indoors(true))
	WorldEvents.location_exited.connect(func(): _set_indoors(false))

func _set_indoors(value: bool) -> void:
	_indoors = value
	Sound.play("door")

## The level each bed should have now.
static func level(id: String, minute: int, weather: int, wind: float, indoors: bool) -> float:
	var db := SILENT
	var raining := weather == WeatherTypes.State.LIGHT_RAIN
	match id:
		"wind": db = lerpf(-24.0, -14.0, clampf(wind, 0.0, 1.0))
		"rain": db = -8.0 if raining and not Seasons.is_snowing() else SILENT
		"crickets":
			var night := NightLamps.strength(minute)
			db = lerpf(-46.0, -25.0, night) if night > 0.0 and not raining and Seasons.id() != "winter" else SILENT
	return maxf(db - (14.0 if indoors else 0.0), SILENT)

## Birds sing from dawn to dusk, most in the morning, not in the rain.
static func bird_gap(minute: int, weather: int) -> float:
	if minute < 320 or minute > 1110 or weather == WeatherTypes.State.LIGHT_RAIN:
		return 0.0
	return 5.0 if minute < 600 else 11.0

func _process(delta: float) -> void:
	var now := TimeManager.minutes_into_day
	var weather := WeatherManager.current_state()
	for id: String in _beds:
		var bed: AudioStreamPlayer = _beds[id]
		var want := level(id, now, weather, WeatherManager.wind, _indoors)
		bed.volume_db = move_toward(bed.volume_db, want, FADE * delta)
		var heard := bed.volume_db > SILENT + 0.5
		if heard != bed.playing:   # silent beds cost nothing
			bed.playing = heard
	_bird_in -= delta
	if _bird_in <= 0.0:
		var gap := bird_gap(now, weather)
		if gap > 0.0:
			Sound.play("bird", randf_range(-8.0, 0.0) - (14.0 if _indoors else 0.0))
		_bird_in = maxf(gap, 4.0) * randf_range(0.5, 1.6)
	_tick -= delta
	if _tick <= 0.0 and _player != null and not _indoors:
		_tick = 0.2
		var region := _regions.active() if _regions != null else null
		if region != null and region.has_method("nearest_stream"):
			_water.global_position = region.nearest_stream(_player.global_position)
