class_name SearchSpot
extends Interactable
## Lets the player take a quest item from a prop that already stands in the world
## (dried fish from a drying rack, rice from a storehouse). Shows nothing and adds
## no visible object; it is only offered while an active quest still needs the item.

@export var item_id: StringName

func can_interact(_player: Player) -> bool:
	return StoryState.still_needed(item_id) > 0

func get_interaction_prompt(_player: Player) -> String:
	return "หยิบ%s" % StoryState.label_of(item_id)

func get_interaction_verb(_player: Player) -> String:
	return "หยิบ"

func interact(player: Player) -> void:
	var n := StoryState.still_needed(item_id)
	if n <= 0 or player == null:
		return
	player.inventory.add_item(item_id, n)
	WorldEvents.notice_posted.emit("ได้ %s x%d" % [StoryState.label_of(item_id), n])
	WorldEvents.interacted.emit(self)
	AutosaveManager.request_autosave("quest_item", true)
