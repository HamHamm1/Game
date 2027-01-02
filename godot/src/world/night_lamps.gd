class_name NightLamps
extends Node3D
## Warm light from the village lanterns after dark. The mobile renderer allows few
## lights per mesh and the ground is one mesh, so a small pool follows the lanterns
## nearest the player instead of lighting them all. No shadows.

const GROUP := &"night_lamp"
const POOL := 4

var _lights: Array[OmniLight3D] = []
var _player: Node3D
var _tick: float = 0.0
var _time: float = 0.0
var _power: float = 0.0

func setup(player: Node3D) -> void:
	_player = player

func _ready() -> void:
	for i in POOL:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.70, 0.40)
		l.omni_range = 7.0
		l.omni_attenuation = 1.3
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append(l)

## 0 by day, 1 at night, easing through dusk and dawn.
static func strength(minute: int) -> float:
	var m := float(wrapi(minute - 720, 0, 1440))   # minutes since noon
	return clampf((m - 390.0) / 60.0, 0.0, 1.0) * clampf((1080.0 - m) / 60.0, 0.0, 1.0)

func _process(delta: float) -> void:
	_tick -= delta
	_time += delta
	for i in POOL:   # a flame is never quite still
		if _lights[i].visible:
			_lights[i].light_energy = _power * (1.0 + 0.05 * sin(_time * 7.0 + i * 2.1) + 0.04 * sin(_time * 12.7 + i))
	if _tick > 0.0 or _player == null:
		return
	_tick = 0.4
	var k := strength(TimeManager.minutes_into_day)
	HouseGlow.update(TimeManager.minutes_into_day)
	var max_lights := 2 if GraphicsManager.preset_name() == "LOW" else POOL
	var spots: Array[Node] = []
	if k > 0.0:
		spots = get_tree().get_nodes_in_group(GROUP)
	var at := _player.global_position
	var nearer := func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at)
	spots.sort_custom(nearer)
	for i in POOL:
		var on := i < mini(spots.size(), max_lights)
		_lights[i].visible = on
		if on:
			_lights[i].global_position = (spots[i] as Node3D).global_position
			_power = 1.9 * k
