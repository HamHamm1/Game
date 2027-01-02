class_name RegionLightingController
extends Node
## Drives the single WorldEnvironment + Sun (owned by world_root) from the
## game clock and the current location context (M2.2_LIGHTING_DESIGN.md).
##
## One controller for the whole game (the world has one global environment,
## not one per region). It re-reads the active scene's `lighting_category`
## tag on region/location changes, resolves a LightingProfile for the current
## minute, and writes ONLY the mood properties — never the GraphicsManager-
## owned cost knobs (shadows / fog-density / glow / ssao / scale / msaa), so
## LOW stays LOW (design §7).
##
## Event-driven: applies on minute_passed (~1 Hz), on context changes, and on
## game_loaded. No _process, no per-frame cost. Lighting keeps no saved state
## — it is a pure function of TimeManager (already saved) + context (design §9).

var _sun: DirectionalLight3D
var _environment: Environment
var _region_loader: RegionLoader
var _location_loader: LocationLoader

var _interior: bool = false
var _category: StringName = &""
var _mystery: float = 0.0

# Weather (M2.3): a crossfade between the previous and current weather look.
const SKY_FILL := 0.5
const GOLDEN_SKY_FILL := 0.85   # under a low sun nearly all of the fill comes from the sky
const WEATHER_FADE_SECONDS := 3.0
var _wmod_from: WeatherTypes.LightMod = WeatherTypes.LightMod.new()
var _wmod_to: WeatherTypes.LightMod = WeatherTypes.LightMod.new()
var _wt: float = 1.0
var _wtween: Tween
var _sky := SkyDome.new()
## Cloud cover per WeatherTypes.State (clear, overcast, light rain, mist).
const CLOUD_COVER: Array[float] = [0.35, 0.95, 1.0, 0.65]
## How thick each makes the air.
const HAZE: Array[float] = [0.0, 0.3, 0.5, 1.0]
var _haze := 0.0
var _haze_from := 0.0
var _haze_to := 0.0
var _cover: float = CLOUD_COVER[0]
var _cover_from: float = CLOUD_COVER[0]
var _cover_to: float = CLOUD_COVER[0]

## Called by world_root before add_child, so refs exist when _ready runs.
func setup(sun: DirectionalLight3D, env: Environment,
		region_loader: RegionLoader, location_loader: LocationLoader) -> void:
	_sun = sun
	_environment = env
	_region_loader = region_loader
	_location_loader = location_loader
	_sky.attach(env)

func _ready() -> void:
	WorldEvents.minute_passed.connect(_on_minute_passed)
	WorldEvents.region_loaded.connect(_on_region_loaded)
	WorldEvents.location_entered.connect(_on_location_entered)
	WorldEvents.location_exited.connect(_on_location_exited)
	WorldEvents.game_loaded.connect(_on_game_loaded)
	WorldEvents.weather_changed.connect(_on_weather_changed)
	_snap_weather()
	_refresh()

func _on_minute_passed(_day: int, _minutes: int) -> void:
	_apply_current()

func _on_region_loaded(_path: String) -> void:
	_interior = false
	_read_context_from(_region_loader.active() if _region_loader != null else null)
	_apply_current()

func _on_location_entered(_path: String) -> void:
	_interior = true
	_read_context_from(_location_loader.active() if _location_loader != null else null)
	_apply_current()

func _on_location_exited() -> void:
	_interior = false
	_read_context_from(_region_loader.active() if _region_loader != null else null)
	_apply_current()

func _on_game_loaded() -> void:
	_snap_weather()  # restored weather state applies immediately (no fade)
	_refresh()

## Crossfade the weather look when the state changes.
func _on_weather_changed(_old: int, new_state: int) -> void:
	_wmod_from = _current_wmod()
	_wmod_to = WeatherTypes.light_mod(new_state)
	_cover_from = _cover
	_cover_to = CLOUD_COVER[new_state]
	_haze_from = _haze
	_haze_to = HAZE[new_state]
	_wt = 0.0
	if _wtween != null and _wtween.is_valid():
		_wtween.kill()
	_wtween = create_tween()
	_wtween.tween_method(_set_wt, 0.0, 1.0, WEATHER_FADE_SECONDS)

func _set_wt(v: float) -> void:
	_wt = v
	_cover = lerpf(_cover_from, _cover_to, v)
	_haze = lerpf(_haze_from, _haze_to, v)
	_apply_current()

## Snap the weather look to the current WeatherManager state (no fade).
func _snap_weather() -> void:
	var mod: WeatherTypes.LightMod = WeatherManager.light_mod() if WeatherManager != null else WeatherTypes.LightMod.new()
	_wmod_from = mod
	_wmod_to = mod
	_cover = CLOUD_COVER[WeatherManager.current_state()]
	_haze = HAZE[WeatherManager.current_state()]
	_wt = 1.0

## The season's air, as subtle as the weather's.
func _season_mod() -> WeatherTypes.LightMod:
	var look: Dictionary = Seasons.season()["look"]
	var m := WeatherTypes.LightMod.new()
	m.tint = Color(look["tint"][0], look["tint"][1], look["tint"][2])
	m.fog_tint = m.tint
	m.tint_strength = look["tint_strength"]
	m.fog_tint_strength = look["tint_strength"]
	m.desaturation = look["desaturation"]
	return m

func _current_wmod() -> WeatherTypes.LightMod:
	return WeatherTypes.blend_mod(_wmod_from, _wmod_to, _wt)

## Re-derive context from whichever scene is currently active, then apply.
func _refresh() -> void:
	if _location_loader != null and _location_loader.active() != null:
		_interior = true
		_read_context_from(_location_loader.active())
	else:
		_interior = false
		_read_context_from(_region_loader.active() if _region_loader != null else null)
	_apply_current()

## How far the eye opens: wider indoors and at night, less over sunlit snow.
static func exposure(interior: bool, minute: int, snow: float) -> float:
	if interior:
		return 1.12
	var night := NightLamps.strength(minute)
	return lerpf(lerpf(1.04, 0.80, snow), 1.12, night)

## What can shine through leaves and cloth (through.gdshaderinc): nothing indoors or from the moon.
static func through_light(p: LightingProfile, interior: bool, minute: int) -> Vector4:
	if interior:
		return Vector4.ZERO
	var c := p.sun_color.srgb_to_linear() * p.sun_energy * (1.0 - NightLamps.strength(minute))
	return Vector4(c.r, c.g, c.b, 0.0)

## Read the optional per-scene data tags (no error if absent).
func _read_context_from(node: Node) -> void:
	_category = _tag_string(node, "lighting_category")
	_mystery = _tag_float(node, "lighting_mystery")

static func _tag_string(node: Node, prop: String) -> StringName:
	if node == null:
		return &""
	var v: Variant = node.get(prop)
	if v is StringName:
		return v
	if v is String and not (v as String).is_empty():
		return StringName(v)
	return &""

static func _tag_float(node: Node, prop: String) -> float:
	if node == null:
		return 0.0
	var v: Variant = node.get(prop)
	if v is float or v is int:
		return float(v)
	return 0.0

func _apply_current() -> void:
	var minute := TimeManager.minutes_into_day if TimeManager != null else 480
	apply_for_minute(minute)

## Public for tests: resolve + apply for an explicit minute using the current
## context (_interior / _category / _mystery).
func apply_for_minute(minute: int) -> void:
	if _sun == null or _environment == null:
		return
	var p := LightingProfile.resolve(minute, _interior, _category, _mystery,
		_current_wmod(), 1.0)
	if not _interior:
		p = LightingProfile.clamp_readability(LightingProfile.apply_weather(p, _season_mod(), 1.0), false)
		# Clouds hide most of a low sun: what is left is the grey of the sky.
		var hidden := p.golden() * smoothstep(0.7, 0.95, _cover)
		p.sun_energy *= 1.0 - 0.55 * hidden
		p.sun_color = p.sun_color.lerp(Color(0.95, 0.88, 0.82), 0.5 * hidden)
	# Mood-only writes. GraphicsManager owns shadows/fog-density/glow/ssao/etc.
	_sun.rotation_degrees = Vector3(p.sun_pitch_deg, p.sun_yaw_deg, 0.0)
	_sun.light_energy = p.sun_energy
	_sun.light_color = p.sun_color
	var way := Basis.from_euler(Vector3(deg_to_rad(p.sun_pitch_deg), deg_to_rad(p.sun_yaw_deg), 0.0)).z
	RenderingServer.global_shader_parameter_set(&"sun_way", Vector4(way.x, way.y, way.z,
		0.30 if _interior else lerpf(0.34, 0.13, NightLamps.strength(minute))))
	RenderingServer.global_shader_parameter_set(&"sun_tint", through_light(p, _interior, minute))
	_environment.ambient_light_color = p.ambient_color
	_environment.ambient_light_energy = p.ambient_energy
	# Outdoors half the fill comes from the sky itself: blue from above, warm from the ground.
	_environment.ambient_light_sky_contribution = 0.0 if _interior else lerpf(SKY_FILL, GOLDEN_SKY_FILL, p.golden())
	# Indoors there is no sky: it would sparkle through the hairlines between floor boards.
	_environment.background_mode = Environment.BG_COLOR if _interior else Environment.BG_SKY
	_environment.background_color = p.bg_color.darkened(0.75) if _interior else p.bg_color
	_environment.fog_light_color = p.fog_color
	_environment.tonemap_exposure = exposure(_interior, minute, float(Seasons.season()["look"]["snow"]))
	# Misty hours and weather bring the haze nearer, and a low sun lights it up.
	var thick := maxf(MistBanks.of_hour(minute), _haze) if not _interior else 0.0
	_environment.fog_depth_end = lerpf(130.0, 48.0, thick)
	_environment.fog_depth_curve = lerpf(1.3, 0.85, thick)
	_environment.fog_sun_scatter = lerpf(0.10, 0.22, p.golden()) * (1.0 - smoothstep(0.5, 0.95, _cover)) * (1.0 - NightLamps.strength(minute))
	_sky.apply(p, _cover)
	Backdrop.thicken(thick)
	_sky.set_moon(float(Seasons.season()["festival"].get("moon", 1.0)) if Seasons.is_festival() else 1.0)
