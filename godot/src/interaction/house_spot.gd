class_name HouseSpot
extends Interactable
## What a villager's house is for: the counter of the shop, the shelves of the book house,
## the tables and the drum of the big hall.

## Floor plan -> {piece: who runs it, or "table" / "drum"}.
const IN := {"storehouse": {"counter": "tetsu"}, "library": {"bookcase": "kaede"},
	"hall": {"long_table": "table", "taiko": "drum"}}

var _what: String

func _init(what: String = "") -> void:
	_what = what

func can_interact(_player: Player) -> bool:
	match _what:
		"drum": return true
		"table": return Hall.is_open()
	return Villagers.met(_what)

func get_interaction_verb(_player: Player) -> String:
	match _what:
		"drum": return "ตีกลอง"
		"table": return "จัดโต๊ะ" if Hall.state() == "on" else "มื้อรวม"
	return "ซื้อขาย" if _what == Shop.KEEPER else "ดูหนังสือ"

func get_interaction_prompt(player: Player) -> String:
	return get_interaction_verb(player)

func interact(_player: Player) -> void:
	match _what:
		"drum": Hall.beat()
		"table": WorldEvents.hall_requested.emit()
		Shop.KEEPER:
			if Shop.is_open():
				WorldEvents.shop_requested.emit()
			else:
				var at := StoryState.where_is(_what)
				WorldEvents.notice_posted.emit("Tetsu ไม่ได้อยู่ที่เคาน์เตอร์" + (" (%s)" % at if at != "" else ""))
		_: WorldEvents.library_requested.emit()
