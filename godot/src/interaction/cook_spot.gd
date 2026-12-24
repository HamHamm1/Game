class_name CookSpot
extends Interactable
## The clay hearth: opens the cooking panel.

var _glow: OmniLight3D

func _ready() -> void:
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.52, 0.22)
	_glow.omni_range = 4.0
	_glow.shadow_enabled = false
	_glow.position = Vector3(0.0, 0.75, 0.0)
	# This node has no place of its own; the pot does.
	get_parent().add_child.call_deferred(_glow)

## Embers: from the hour supper is cooked until bedtime.
func _process(_delta: float) -> void:
	var m := TimeManager.minutes_into_day
	_glow.visible = m >= 1000 and m < 1380
	if _glow.visible:
		var t := Time.get_ticks_msec() * 0.001
		_glow.light_energy = 1.1 + 0.18 * sin(t * 7.3) + 0.14 * sin(t * 12.1 + 1.0) + 0.1 * sin(t * 3.1)

func get_interaction_prompt(_player: Player) -> String:
	return "ทำอาหาร"

func get_interaction_verb(_player: Player) -> String:
	return "ทำอาหาร"

func interact(_player: Player) -> void:
	WorldEvents.cooking_requested.emit()
