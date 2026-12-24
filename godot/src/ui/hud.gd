class_name Hud
extends CanvasLayer
## Minimal placeholder HUD (ART_DIRECTION.md §8 — stays quiet, real UI
## treatment is a later pass). Listens to WorldEvents; never polls
## (AI_RULES.md Rule 5, the gdquest-tps-demo signal-driven-UI pattern).
## `player` is set by the world root before this enters the tree.

var player: Player

var _crosshair: Label
var _prompt: Label
var _info: Label
var _toast: Label
var _quest: Label
var _toast_time: float = 0.0

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_crosshair = _make_label(root, "+", Control.PRESET_CENTER)
	_crosshair.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_crosshair.grow_vertical = Control.GROW_DIRECTION_BOTH

	_prompt = _make_label(root, "", Control.PRESET_CENTER)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BOTH
	_prompt.position.y += 42.0

	_info = _make_label(root, "", Control.PRESET_TOP_LEFT)
	_info.position = Vector2(14.0, 10.0)

	# Top centre: the conversation panel covers the bottom.
	_toast = _make_label(root, "", Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y += 56.0
	_toast.add_theme_font_size_override("font_size", 26)

	# Active quest, under the clock.
	_quest = _make_label(root, "", Control.PRESET_TOP_LEFT)
	_quest.position = Vector2(14.0, 96.0)
	_quest.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest.add_theme_font_size_override("font_size", 22)

	WorldEvents.interaction_target_changed.connect(_on_target_changed)
	WorldEvents.inventory_changed.connect(_refresh_info)
	WorldEvents.minute_passed.connect(_on_minute)
	WorldEvents.story_changed.connect(_refresh_info)
	WorldEvents.time_skipped.connect(_on_time_skipped)
	WorldEvents.notice_posted.connect(_show_toast)
	GameInput.gameplay_lock_changed.connect(_on_lock_changed)
	WorldEvents.game_saved.connect(_on_saved)
	WorldEvents.game_loaded.connect(_on_loaded)

	_refresh_info()

func _make_label(parent: Control, text: String, preset: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	parent.add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	return label

func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast.text = ""

func _on_target_changed(interactable: Node) -> void:
	# On touch, the mobile interact button shows the action instead of this
	# text prompt (MOBILE_FIRST.md §2).
	if GameInput.touch_ui_enabled:
		_prompt.text = ""
		return
	if interactable is Interactable:
		_prompt.text = "[E]  " + (interactable as Interactable).get_interaction_prompt(player)
	else:
		_prompt.text = ""

func _on_minute(_day: int, _minute: int) -> void:
	_refresh_info()

func _on_saved() -> void:
	# Autosaves are silent on a phone and never replace a message in progress.
	if not GameInput.touch_ui_enabled and _toast_time <= 0.0:
		_show_toast("Saved  [F5]")

func _on_loaded() -> void:
	_show_toast("Loaded  [F9]")
	_refresh_info()

func _refresh_info() -> void:
	var clock := TimeManager.clock_string()
	var block := TimeManager.block_name(TimeManager.current_block())
	var items := 0
	if player != null and player.inventory != null:
		for inst in player.inventory.slots():
			items += inst.quantity
	var hint := "" if GameInput.touch_ui_enabled else "\n[F5] save   [F9] load"
	_info.text = "Day %d   %s  (%s)\nItems: %d%s" % [
		TimeManager.day_index, clock, block, items, hint]
	_quest.text = StoryState.tracker_text()

## Eyes closed, then slowly open: hides the jump in the light.
func _on_time_skipped() -> void:
	var dark := ColorRect.new()
	dark.color = Color.BLACK
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	var tw := dark.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(dark, "color:a", 0.0, 1.4)
	tw.tween_callback(dark.queue_free)

func _on_lock_changed(locked: bool) -> void:
	_crosshair.visible = not locked
	_prompt.visible = _crosshair.visible

func _show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = 2.5
