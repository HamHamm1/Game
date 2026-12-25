class_name RestSpot
extends Interactable
## Somewhere the player can sit to let time pass (data/dialogue/<talk>.json).

var _talk: String

func _init(talk: String = "bench") -> void:
	_talk = talk

func get_interaction_prompt(_player: Player) -> String:
	return "นั่งพัก"

func get_interaction_verb(_player: Player) -> String:
	return "นั่งพัก"

func interact(_player: Player) -> void:
	DialogueManager.start(_talk, null)
