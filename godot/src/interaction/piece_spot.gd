class_name PieceSpot
extends Interactable
## Something the player put down that does something: a drying rack, a plant or a
## woodpile to take from, a sign to write on, a bed, tea, books. The rules are in Village.

var _uid: String
var _use: String

func _init(uid: String = "", use: String = "") -> void:
	_uid = uid
	_use = use

func can_interact(player: Player) -> bool:
	match _use:
		"crop": return not Village.crop(_uid).is_empty()
		"dry": return Village.drying_left(_uid) >= 0 \
			or Village.RAW_FISH.any(func(f): return player.inventory.total_of(f) > 0)
	return true

func get_interaction_verb(_player: Player) -> String:
	match _use:
		"crop": return "เก็บ"
		"sign": return "เขียน"
		"sleep": return "นอน"
		"tea": return "ชงชา"
		"read": return "อ่าน"
	var left := Village.drying_left(_uid)
	return "ตากปลา" if left < 0 else ("เก็บปลา" if left == 0 else "ดูปลา")

func get_interaction_prompt(player: Player) -> String:
	return get_interaction_verb(player)

func interact(player: Player) -> void:
	match _use:
		"crop":
			if Village.take_crop(_uid, player.inventory):
				Sound.play("pickup")
		"sign": WorldEvents.sign_requested.emit(_uid)
		"sleep": DialogueManager.start("bed", null)
		"tea", "read":
			Sound.play("pickup")
			WorldEvents.notice_posted.emit(Village.use(_uid))
		"dry":
			var left := Village.drying_left(_uid)
			if left > 0:
				WorldEvents.notice_posted.emit("อีก %s ถึงจะแห้ง" % UiKit.duration(left))
			elif left == 0:
				Sound.play("pickup")
				WorldEvents.notice_posted.emit("ได้ปลาตากแห้ง x%d" % Village.take_fish(_uid, player.inventory))
			else:
				Sound.play("pickup")
				WorldEvents.notice_posted.emit("ตากปลาไว้ %d ตัว" % Village.hang_fish(_uid, player.inventory))
