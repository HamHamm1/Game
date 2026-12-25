class_name FeedSpot
extends Interactable
## The middle of the bridge: a handful of rice for the old koi, once a day. There from
## the day it has a name. The other fish come too, so they bite sooner that day.

func can_interact(_player: Player) -> bool:
	return StoryState.has_flag("koi_named") and not StoryState.koi_fed_today()

func get_interaction_prompt(_player: Player) -> String:
	return StoryState.fill("โปรยข้าวให้{koi}")

func get_interaction_verb(_player: Player) -> String:
	return "ให้อาหาร"

func interact(player: Player) -> void:
	if not StoryState.feed_koi(player.inventory):
		WorldEvents.notice_posted.emit("ไม่มีข้าวสารในกระเป๋า")
		return
	var at := get_parent() as Node3D
	if at != null:
		rings(get_tree(), at.global_position)
	WorldEvents.interacted.emit(self)

## Something comes up: the sound of it, and rings that spread and calm down.
static func rings(tree: SceneTree, at: Vector3) -> void:
	Sound.play("plop")
	for m: MeshInstance3D in tree.get_nodes_in_group(&"stream_water"):
		var mat := m.material_override as ShaderMaterial
		m.create_tween().tween_method(func(k: float): mat.set_shader_parameter("ripple", Vector3(at.x, at.z, k)), 1.0, 0.0, 4.0)
