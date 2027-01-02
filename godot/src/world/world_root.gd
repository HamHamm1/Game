extends Node3D
## The persistent root of the game (ARCHITECTURE.md §3). Never unloaded.
## Owns the player, the region/location loaders, the HUD, and the single
## lighting environment; fulfils location transition requests that
## interactables emit on WorldEvents (keeping interactables decoupled from
## the loading machinery). This is the script attached to main.tscn.

# M2.4 hero test area — the staged Japanese-house scene for on-device visual
# review. The full grey-box town (blockout_town.tscn) is preserved and can be
# restored by switching this constant back.
const START_REGION := "res://src/world/regions/hero_village.tscn"

var player: Player
var region_loader: RegionLoader
var location_loader: LocationLoader
var hud: Hud
var mobile_hud: MobileHud
var pause_menu: PauseMenu

var _sun: DirectionalLight3D
var _environment: Environment
var _lighting: RegionLightingController
var _weather_fx: WeatherFX
var _in_location: bool = false
var _return_position: Vector3 = Vector3.ZERO
var _return_yaw: float = 0.0

func _ready() -> void:
	# Input actions are registered by the GameInput autoload, so they exist
	# for every scene (not just this one).
	_setup_environment()

	region_loader = RegionLoader.new()
	region_loader.name = "RegionLoader"
	add_child(region_loader)

	location_loader = LocationLoader.new()
	location_loader.name = "LocationLoader"
	add_child(location_loader)

	player = Player.new()
	player.name = "Player"
	add_child(player)

	hud = Hud.new()
	hud.name = "HUD"
	hud.player = player
	add_child(hud)

	mobile_hud = MobileHud.new()
	mobile_hud.name = "MobileHUD"
	mobile_hud.player = player
	add_child(mobile_hud)

	var dialogue_box := DialogueBox.new()
	dialogue_box.name = "DialogueBox"
	add_child(dialogue_box)

	var cooking := CookingPanel.new()
	cooking.name = "CookingPanel"
	cooking.player = player
	add_child(cooking)

	var fishing := FishingPanel.new()
	fishing.name = "FishingPanel"
	fishing.player = player
	add_child(fishing)

	var bag := BagPanel.new()
	bag.name = "BagPanel"
	bag.player = player
	add_child(bag)

	var shop := ShopPanel.new()
	shop.name = "ShopPanel"
	shop.player = player
	add_child(shop)

	var library := LibraryPanel.new()
	library.name = "LibraryPanel"
	add_child(library)

	var hall := HallPanel.new()
	hall.name = "HallPanel"
	hall.player = player
	add_child(hall)

	var builder := Builder.new()
	builder.name = "Builder"
	builder.player = player
	add_child(builder)
	mobile_hud.follow(builder)
	hud.builder = builder

	var build := BuildPanel.new()
	build.name = "BuildPanel"
	build.builder = builder
	add_child(build)

	var sign_panel := SignPanel.new()
	sign_panel.name = "SignPanel"
	add_child(sign_panel)

	var ending := EndingPanel.new()
	ending.name = "EndingPanel"
	add_child(ending)

	var talk := TalkPanel.new()
	talk.name = "TalkPanel"
	add_child(talk)

	var ai := AiPanel.new()
	ai.name = "AiPanel"
	add_child(ai)

	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)

	# Apply the current graphics preset now, and whenever it changes.
	_apply_graphics()
	GraphicsManager.changed.connect(_apply_graphics)

	WorldEvents.location_transition_requested.connect(_on_enter_location)
	WorldEvents.location_exit_requested.connect(_on_exit_location)

	# Time-of-day + location lighting (M2.2). Drives the single sun/environment
	# from the game clock; writes only mood props (GraphicsManager still owns
	# the cost knobs via _apply_graphics). Created before the region loads so it
	# catches the first region_loaded signal.
	_lighting = RegionLightingController.new()
	_lighting.name = "RegionLightingController"
	_lighting.setup(_sun, _environment, region_loader, location_loader)
	add_child(_lighting)

	var reach := SunReach.new()
	reach.name = "SunReach"
	reach.setup(_sun, Vector2(-42.0, -54.0), Vector2(44.0, 26.0))
	add_child(reach)

	# Weather FX (M2.3): exterior rain/mist visuals. Reads WeatherManager +
	# GraphicsManager; writes no environment/lights. Rain follows the player.
	_weather_fx = WeatherFX.new()
	_weather_fx.name = "WeatherFX"
	_weather_fx.setup(player)
	add_child(_weather_fx)

	var mirror := Mirror.new()
	mirror.name = "Mirror"
	mirror.setup(player, _environment)
	add_child(mirror)

	var lamps := NightLamps.new()
	lamps.name = "NightLamps"
	lamps.setup(player)
	add_child(lamps)

	var foliage := Foliage.new()
	foliage.name = "Foliage"
	foliage.setup(player)
	add_child(foliage)

	var season := SeasonFx.new()
	season.name = "SeasonFx"
	season.setup(player)
	add_child(season)

	var petals := Petals.new()
	petals.name = "Petals"
	petals.setup(player)
	add_child(petals)

	var ambience := Ambience.new()
	ambience.name = "Ambience"
	ambience.setup(player, region_loader)
	add_child(ambience)

	var region := region_loader.load_region(START_REGION)
	_place_player_at_spawn(region, "PlayerSpawn")
	season.snap()
	_resume_save()

## Continue where the player left off (quests, items, time). The saved position is
## used only if it still stands on this region's ground: it may come from an older
## map or from inside a building.
func _resume_save() -> void:
	if not SaveManager.has_save():
		return
	var spawn := player.global_position
	SaveManager.load_game()
	var p := player.global_position
	if not Rect2(-40.0, -52.0, 82.0, 77.0).has_point(Vector2(p.x, p.z)) \
			or absf(p.y - GroundSampler.height_at(p.x, p.z)) > 1.5:
		player.teleport_to(spawn)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quicksave"):
		SaveManager.save_game()
	elif event.is_action_pressed("quickload"):
		SaveManager.load_game()

func _on_enter_location(scene_path: String, spawn_name: String) -> void:
	if _in_location:
		return
	_return_position = player.global_position
	_return_yaw = player.camera_rig.rotation.y
	_in_location = true
	var loc := location_loader.load_location(scene_path)
	_place_player_at_spawn(loc, spawn_name)
	player.camera_rig.set_look(0.0, -0.12)   # into the room, whichever way the door faced
	if Homes.is_mine(Homes.here) and Village.move_in():
		WorldEvents.notice_posted.emit("บ้านของเธอเอง กดปุ่มจัดวางเพื่อแต่งห้องได้เลย")

func _on_exit_location() -> void:
	if not _in_location:
		return
	Homes.here = ""
	location_loader.unload()
	_in_location = false
	player.teleport_to(_return_position)
	player.camera_rig.set_look(_return_yaw + PI, -0.05)   # back to the door

func _place_player_at_spawn(root: Node3D, spawn_name: String) -> void:
	if root == null:
		return
	var marker := root.find_child(spawn_name, true, false)
	if marker is Node3D:
		player.teleport_to((marker as Node3D).global_position)

## One lighting environment + sun for the whole game (avoids multiple
## WorldEnvironment conflicts). The static values set here are just the boot
## defaults; RegionLightingController (M2.2) then drives them from the game
## clock and location context (M2.2_LIGHTING_DESIGN.md). GraphicsManager still
## owns the cost knobs via _apply_graphics — the two write disjoint properties.
func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color(0.52, 0.62, 0.72)
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color(0.62, 0.62, 0.66)
	_environment.ambient_light_energy = 0.45
	_environment.fog_light_color = Color(0.62, 0.68, 0.74)
	# Colours stay near what the textures and the light make them; only a little depth is added.
	_environment.adjustment_enabled = true
	_environment.adjustment_saturation = 1.18
	_environment.adjustment_contrast = 1.0
	_environment.adjustment_color_correction = _grade()
	_environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_environment.tonemap_white = 2.0      # the phone's buffer holds no more
	# Nothing near the eye is veiled; from there the air thickens. Density = the most it hides.
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_begin = 7.0
	_environment.fog_aerial_perspective = 0.35
	# Only what is far brighter than white blooms: lit lanterns, flames, the sun and its glints.
	_environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	_environment.glow_intensity = 0.9
	_environment.glow_strength = 1.0
	_environment.glow_bloom = 0.0
	_environment.glow_hdr_threshold = 1.25    # lit blossom and snow stay below it
	_environment.glow_hdr_scale = 2.0
	for i in 7:       # a small bright ring and a wide faint one
		_environment.set_glow_level(i, [0.0, 0.7, 1.0, 1.0, 0.6, 0.0, 0.0][i])
	world_env.environment = _environment
	add_child(world_env)

	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	_sun.light_energy = 1.2
	add_child(_sun)

## The last touch, after the film curve: that curve sinks shadows, so they are opened again
## until dark wood shows its grain. Shadows lean a little blue, lights a little warm.
static func _grade() -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.04, 0.10, 0.22, 0.45, 0.75, 1.0])
	g.colors = PackedColorArray([Color(0.006, 0.009, 0.020), Color(0.064, 0.066, 0.078), Color(0.137, 0.139, 0.150),
		Color(0.262, 0.262, 0.268), Color(0.484, 0.476, 0.466), Color(0.775, 0.758, 0.730), Color(1.0, 0.988, 0.955)])
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	return t

## Apply the resolved graphics preset (GraphicsManager) to the scene's sun,
## environment, camera view distance, and 3D resolution scale (MOBILE_FIRST.md
## §5). Future systems (vegetation) read their intent from
## GraphicsManager when they exist — nothing expensive is created here just to
## have a toggle.
func _apply_graphics() -> void:
	if _sun == null or _environment == null:
		return
	var p := GraphicsManager.get_params()
	_sun.shadow_enabled = bool(p["shadows"])
	# Each extra split redraws the whole scene once more; phones get one.
	_sun.directional_shadow_mode = int(p["shadow_splits"]) as DirectionalLight3D.ShadowMode
	_sun.directional_shadow_max_distance = float(p["shadow_max_distance"])
	_sun.directional_shadow_fade_start = 0.75
	_sun.shadow_blur = float(p["shadow_blur"])
	_sun.shadow_normal_bias = 1.6
	# The engine gives phones hard, jagged edges unless told otherwise.
	RenderingServer.directional_soft_shadow_filter_set_quality(int(p["shadow_filter"]) as RenderingServer.ShadowQuality)
	RenderingServer.directional_shadow_atlas_set_size(int(p["shadow_map"]), true)
	_environment.fog_enabled = bool(p["fog"])
	_environment.fog_density = float(p["fog_density"])
	_environment.glow_enabled = bool(p["glow"])
	_environment.ssao_enabled = bool(p["ssao"])
	if player != null and player.camera_rig != null and player.camera_rig.camera != null:
		player.camera_rig.camera.far = float(p["view_distance"])
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = float(p["scale_3d"])
		vp.msaa_3d = int(p["msaa"])
		# The supplied GLBs are 100k-500k triangles each; let their import LODs take
		# over sooner (allowed on-screen error, px) or a phone cannot keep up.
		vp.mesh_lod_threshold = float(p["lod_px"])
