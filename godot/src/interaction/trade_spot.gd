class_name TradeSpot
extends Interactable
## Village baskets: leave anything, and the neighbours leave coins for it.

func get_interaction_prompt(_player: Player) -> String:
	return "ขายของ"

func get_interaction_verb(_player: Player) -> String:
	return "ขายของ"

func interact(_player: Player) -> void:
	WorldEvents.trade_requested.emit()
