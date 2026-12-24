class_name FishSpot
extends Interactable
## The stream itself: aim at the water to fish. Adds nothing visible.

## Collision layer of the water, seen only by the player's interaction ray.
const LAYER := 2

var nearest_water: Callable   # Vector3 -> the nearest point of the stream

func get_interaction_prompt(_player: Player) -> String:
	return "ตกปลา"

func get_interaction_verb(_player: Player) -> String:
	return "ตกปลา"

func interact(player: Player) -> void:
	if not Fishing.has_rod():
		WorldEvents.notice_posted.emit("มีปลาว่ายอยู่ แต่ไม่มีเบ็ด ลองถาม Haruki ดู")
		return
	var ahead := -player.camera_rig.global_transform.basis.z
	WorldEvents.fishing_requested.emit(nearest_water.call(player.global_position + ahead * 2.5))
