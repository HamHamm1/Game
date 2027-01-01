class_name HouseSpot
extends Interactable
## What a villager's house is for: the counter of the shop, the shelves of the book house.

## Floor plan -> [the piece, who runs it].
const IN := {"storehouse": ["counter", "tetsu"], "library": ["bookcase", "kaede"]}

var _who: String

func _init(who: String = "") -> void:
	_who = who

func can_interact(_player: Player) -> bool:
	return Villagers.met(_who)

func get_interaction_verb(_player: Player) -> String:
	return "ซื้อขาย" if _who == Shop.KEEPER else "ดูหนังสือ"

func get_interaction_prompt(player: Player) -> String:
	return get_interaction_verb(player)

func interact(_player: Player) -> void:
	if _who != Shop.KEEPER:
		WorldEvents.library_requested.emit()
	elif Shop.is_open():
		WorldEvents.shop_requested.emit()
	else:
		var at := StoryState.where_is(_who)
		WorldEvents.notice_posted.emit("Tetsu ไม่ได้อยู่ที่เคาน์เตอร์" + (" (%s)" % at if at != "" else ""))
