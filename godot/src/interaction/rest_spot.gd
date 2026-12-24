class_name RestSpot
extends Interactable
## A bench the player can sit on to let time pass (data/dialogue/bench.json).

func get_interaction_prompt(_player: Player) -> String:
	return "นั่งพัก"

func get_interaction_verb(_player: Player) -> String:
	return "นั่งพัก"

func interact(_player: Player) -> void:
	DialogueManager.start("bench", null)
