class_name Hud
extends CanvasLayer
## What the player needs at a glance: the hour, today's sky, the task in hand, the meal
## at work, and short messages. Listens to WorldEvents (AI_RULES.md Rule 5). `player`
## is set by the world root before this enters the tree.

const NOTICE_SECONDS := 3.2
const MAX_NOTICES := 3

var player: Player
var builder: Builder

var _safe: MarginContainer
var _dot: Panel
var _prompt: Label
var _clock: Label
var _day: Label
var _meal: Label
var _task: PanelContainer
var _task_col: VBoxContainer
var _task_state: Array = []
var _notices: VBoxContainer

func _ready() -> void:
	var root := Control.new()
	root.theme = UiKit.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Aim: a small dot.
	_dot = Panel.new()
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := UiKit.box(Color(UiKit.THREAD, 0.9), 5)
	ring.set_border_width_all(2)
	ring.border_color = Color(UiKit.WELL, 0.55)
	_dot.add_theme_stylebox_override("panel", ring)
	root.add_child(_dot)
	_dot.set_anchors_preset(Control.PRESET_CENTER)
	_dot.offset_left = -5; _dot.offset_top = -5; _dot.offset_right = 5; _dot.offset_bottom = 5

	_prompt = UiKit.label(root, "")
	_outline(_prompt)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.position.y += 36.0

	_safe = MarginContainer.new()
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_safe)

	var left := UiKit.stack(_safe, 10)
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var line := UiKit.stack(_plate(left), 14, true)
	_clock = UiKit.heading(line, "", 30)
	var sky := UiKit.stack(line, 0)
	sky.alignment = BoxContainer.ALIGNMENT_CENTER
	_day = UiKit.label(sky, "", 19, UiKit.MIST)
	_meal = UiKit.label(sky, "", 18, UiKit.MOSS)

	_task = _plate(left)
	_task_col = UiKit.stack(_task, 2)

	# Messages also show over an open panel.
	var above := CanvasLayer.new()
	above.layer = 6
	add_child(above)
	_notices = VBoxContainer.new()
	_notices.theme = UiKit.theme()
	_notices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notices.add_theme_constant_override("separation", 8)
	above.add_child(_notices)
	_notices.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)   # each one centres itself

	WorldEvents.interaction_target_changed.connect(_on_target_changed)
	WorldEvents.building_changed.connect(_on_building)
	WorldEvents.inventory_changed.connect(_refresh)
	WorldEvents.minute_passed.connect(func(_d, _m): _refresh())
	WorldEvents.story_changed.connect(_refresh)
	WorldEvents.time_skipped.connect(_on_time_skipped)
	WorldEvents.scene_moved.connect(func(_place): _on_time_skipped())
	WorldEvents.notice_posted.connect(notice)
	WorldEvents.game_loaded.connect(_refresh)
	WorldEvents.game_saved.connect(_on_saved)
	GameInput.gameplay_lock_changed.connect(_on_lock_changed)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_refresh()

func _outline(l: Label) -> void:
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(UiKit.WELL, 0.75))

func _plate(parent: Node) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.CLOTH, 0.66), 12, 16, 7))
	parent.add_child(p)
	return p

func _on_target_changed(interactable: Node) -> void:
	# On touch, the mobile interact button shows the action instead (MOBILE_FIRST.md §2).
	_prompt.text = "[E]  " + (interactable as Interactable).get_interaction_prompt(player) \
		if interactable is Interactable and not GameInput.touch_ui_enabled else ""

## What is in hand, under the aim.
func _on_building() -> void:
	_prompt.text = ""
	if not builder.active:
		return
	var keys := not GameInput.touch_ui_enabled
	if builder.piece_id != "":
		_prompt.text = builder.problem if builder.problem != "" else String(Village.piece(builder.piece_id)["label"])
		if keys:
			_prompt.text += "\n[E] วาง  [R] หมุน  [+/-] ขนาด  [B] เลือกใหม่  [Q] เลิก"
	elif builder.target != "":
		_prompt.text = String(Village.piece(Village.placed()[builder.target]["id"])["label"])
		if keys:
			_prompt.text += "\n[E] ย้าย  [X] เก็บคืน  [Q] เลิก"
	else:
		_prompt.text = "มองไปที่ของที่วางไว้"

func _on_saved() -> void:
	# Autosaves are silent on a phone.
	if not GameInput.touch_ui_enabled and _notices.get_child_count() == 0:
		notice("บันทึกแล้ว")

func _refresh() -> void:
	_clock.text = TimeManager.clock_string()
	_day.text = "วันที่ %d  %s  %s" % [TimeManager.day_index + 1,
		UiKit.block_name(TimeManager.current_block()), UiKit.weather_name(WeatherManager.current_state())]
	_meal.visible = Meals.minutes_left() > 0
	if _meal.visible:
		_meal.text = "%s  อีก %s" % [Meals.active_text(), UiKit.duration(Meals.minutes_left())]
	_refresh_task()

## The oldest task still open, one line per thing to find.
func _refresh_task() -> void:
	var tasks := Together.as_tasks() + StoryState.active_quests()
	_task.visible = not tasks.is_empty()
	if tasks == _task_state:
		return
	_task_state = tasks
	for c in _task_col.get_children():
		c.queue_free()
	if tasks.is_empty():
		return
	var t: Dictionary = tasks[0]
	UiKit.heading(_task_col, String(t["title"]), 21, UiKit.PINK)
	if t["ready"]:
		UiKit.label(_task_col, String(t["where"]), 19)
	else:
		for n: Dictionary in t["needs"]:
			var done: bool = n["have"] >= n["qty"]
			UiKit.label(_task_col, "%s  %d/%d%s" % [n["label"], n["have"], n["qty"],
				"" if done else "  (%s)" % n["where"]], 19, UiKit.MOSS if done else UiKit.THREAD)
	if tasks.size() > 1:
		UiKit.label(_task_col, "และอีก %d งานในสมุด" % (tasks.size() - 1), 18, UiKit.MIST)
	_task.reset_size()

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
	_dot.visible = not locked
	_prompt.visible = not locked
	_safe.get_child(0).visible = not locked
	_place_notices()

## Under the clock and the task while walking about, at the very top when a panel hides it.
func _place_notices() -> void:
	var top := UiKit.safe_insets(get_viewport(), 20.0).y
	if not GameInput.is_panel_open():
		top += 84.0
		if _task.visible:   # long lines would run into the task
			top = maxf(top, _task.position.y + _task.get_parent().global_position.y + _task.size.y + 8.0)
	_notices.offset_top = top

func notice(text: String) -> void:
	_place_notices()
	if _notices.get_child_count() >= MAX_NOTICES:
		var old := _notices.get_child(0)
		_notices.remove_child(old)
		old.queue_free()
	var p := _plate(_notices)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(p.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a = 0.9
	UiKit.label(p, text, 24)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.15)
	tw.tween_interval(NOTICE_SECONDS)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)

func _apply_safe_area() -> void:
	var m := UiKit.safe_insets(get_viewport(), 20.0)
	for i in 4:
		_safe.add_theme_constant_override(["margin_left", "margin_top", "margin_right", "margin_bottom"][i], int(m[i]))
	_place_notices()
