class_name SearchSpot
extends Interactable
## Lets the player take supplies from a prop that already stands in the world (dried
## fish from a drying rack, rice from a storehouse, wood from a rack). The village
## shares a small ration a day; an active quest can always take what it needs. Adds no
## visible object, and is not offered when there is nothing to take.

@export var item_id: StringName

func can_interact(_player: Player) -> bool:
	return StoryState.available(item_id) > 0

func get_interaction_prompt(_player: Player) -> String:
	return "หยิบ%s" % ItemRegistry.label_of(item_id)

func get_interaction_verb(_player: Player) -> String:
	return "หยิบ"

func interact(player: Player) -> void:
	var n := StoryState.available(item_id)
	if n <= 0 or player == null:
		return
	StoryState.take_ration(item_id)
	player.inventory.add_item(item_id, n)
	Sound.play("pickup")
	WorldEvents.notice_posted.emit("ได้ %s x%d" % [ItemRegistry.label_of(item_id), n])
	WorldEvents.interacted.emit(self)
	AutosaveManager.request_autosave("quest_item", true)
