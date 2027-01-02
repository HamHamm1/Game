class_name HouseSigns
extends Node3D
## What shows outside that somebody is in: smoke through the roof while they cook, and
## lamplight through the door after dark until they go to bed.

var home: String = ""
var door := Vector3.ZERO
var roof := Vector3.ZERO

var _smoke: Smoke
var _lamp: OmniLight3D
var _tick: float = 0.0

func _ready() -> void:
	_smoke = Smoke.new(0.9, 40, 0.75, 6.0)
	_smoke.color = Color(0.27, 0.28, 0.32, 1.0)
	_smoke.position = roof
	_smoke.gravity = Vector3(0.10, 0.03, 0.05)
	add_child(_smoke)
	# Its own light, not one of the shared lantern lights (NightLamps): those go to the
	# nearest lanterns, and a house with people in must not go dark for a lantern post.
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.66, 0.34)
	_lamp.omni_range = 4.5
	_lamp.shadow_enabled = false
	_lamp.visible = false
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 35.0
	_lamp.distance_fade_length = 10.0
	_lamp.position = door
	add_child(_lamp)

func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	_smoke.emitting = Homes.here == "" and Homes.cooking(home)
	_lamp.light_energy = 2.2 * NightLamps.strength(TimeManager.minutes_into_day)
	_lamp.visible = _lamp.light_energy > 0.0 and Homes.has_fire(home)
