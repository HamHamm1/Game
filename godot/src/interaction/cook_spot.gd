class_name CookSpot
extends Interactable
## The clay hearth: opens the cooking panel.

func get_interaction_prompt(_player: Player) -> String:
	return "ทำอาหาร"

func get_interaction_verb(_player: Player) -> String:
	return "ทำอาหาร"

func interact(_player: Player) -> void:
	WorldEvents.cooking_requested.emit()
