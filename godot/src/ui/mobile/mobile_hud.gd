class_name MobileHud
extends CanvasLayer
## Touch controls layer (MOBILE_FIRST.md §2/§4). Assembles the look-drag
## area, virtual joystick, contextual interact button, action buttons, and a
## menu button — inside the device safe area, with the screen center kept
## clear. Shown only when GameInput.touch_ui_enabled. `player` is set by the
## world root. The status HUD (clock/inventory/crosshair) stays in Hud.

var player: Player

var _safe: Control
var _look_area: TouchLookArea
var _joystick: VirtualJoystick
var _interact_button: Button
var _menu_button: Button
var _bag_button: Button
var _badge: Label
var _builder: Builder
var _walk_buttons: Array[Button] = []
var _put: Button
var _turn: Button
var _grow: Button
var _shrink: Button
var _lift: Button
var _done: Button

func _ready() -> void:
	layer = 1  # above the status HUD

	_safe = Control.new()
	_safe.theme = UiKit.theme()
	_safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe)

	# Look area first = behind everything else.
	_look_area = TouchLookArea.new()
	_look_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe.add_child(_look_area)

	# Movement joystick, bottom-left.
	_joystick = VirtualJoystick.new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.custom_minimum_size = Vector2(320, 320)
	_joystick.size = Vector2(320, 320)
	_joystick.position = Vector2(0, -320)
	_safe.add_child(_joystick)

	# Around the right thumb: act (only when there is something to do), run, jump, crouch.
	_interact_button = Button.new()
	_place(_interact_button, "", 148, Vector2(-300, -300), true)
	_interact_button.button_down.connect(func(): GameInput.latch_action("interact"))
	_interact_button.visible = false
	_add_action_button("วิ่ง", "sprint", true, 128, Vector2(-132, -136))
	_add_action_button("โดด", "jump", false, 104, Vector2(-112, -258))
	_add_action_button("ย่อ", "crouch", true, 104, Vector2(-256, -112))

	# Top right: the notebook, and the menu (latches pause; PauseMenu handles it).
	_menu_button = _corner_button("เมนู", "pause", -108)
	_bag_button = _corner_button("สมุด", "bag", -226)
	_corner_button("จัดวาง", "build", -344)
	_badge = Label.new()
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_theme_font_size_override("font_size", 18)
	_badge.add_theme_color_override("font_color", UiKit.CLOTH)
	_badge.add_theme_stylebox_override("normal", UiKit.box(UiKit.PINK, 14, 9, 2))
	_badge.position = Vector2(84, -8)
	_bag_button.add_child(_badge)
	# Build mode puts its own buttons under the same thumb.
	_put = _build_button("วาง", "interact", 148, Vector2(-300, -300), true)
	_turn = _build_button("หมุน", "turn", 128, Vector2(-132, -136))
	_grow = _build_button("ขยาย", "bigger", 104, Vector2(-112, -258))
	_shrink = _build_button("ย่อ", "smaller", 104, Vector2(-256, -112))
	_lift = _build_button("เก็บคืน", "lift", 128, Vector2(-132, -136))
	_done = _build_button("เลิก", "done", 104, Vector2(-112, -376))
	_show_building()

	_refresh_badge()
	WorldEvents.story_changed.connect(_refresh_badge)
	WorldEvents.inventory_changed.connect(_refresh_badge)
	WorldEvents.game_loaded.connect(_refresh_badge)

	_update_visible()
	GameInput.touch_ui_changed.connect(func(_on): _update_visible())
	GameInput.gameplay_lock_changed.connect(func(_on): _update_visible())
	WorldEvents.interaction_target_changed.connect(_on_target_changed)

	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

## Rewards waiting in the notebook.
func _refresh_badge() -> void:
	var n := Goals.waiting()
	_badge.visible = n > 0
	_badge.text = str(n)

func _update_visible() -> void:
	visible = GameInput.touch_ui_enabled and not GameInput.is_panel_open()

## A round button of `width` at `pos` from the bottom-right corner.
func _place(b: Button, text: String, width: float, pos: Vector2, bright: bool = false) -> void:
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(width, width)
	b.size = Vector2(width, width)
	b.add_theme_font_size_override("font_size", 25)
	_skin(b, int(width * 0.5) - 2, bright)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.position = pos
	_safe.add_child(b)

func _skin(b: Button, radius: int, bright: bool) -> void:
	var rest := UiKit.box(Color(UiKit.PINK, 0.92) if bright else Color(UiKit.CLOTH, 0.5), radius)
	rest.set_border_width_all(2)
	rest.border_color = Color(UiKit.THREAD, 0.35)
	var down := rest.duplicate() as StyleBoxFlat
	down.bg_color = UiKit.THREAD if bright else Color(UiKit.PINK_DEEP, 0.85)
	b.add_theme_stylebox_override("normal", rest)
	b.add_theme_stylebox_override("hover", rest)
	b.add_theme_stylebox_override("pressed", down)
	if bright:
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, UiKit.CLOTH)

func _corner_button(text: String, action: String, x: float) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(108, 72)
	_skin(b, 16, false)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.position = Vector2(x, 0)
	b.button_down.connect(func(): GameInput.latch_action(action))
	_safe.add_child(b)
	return b

func _add_action_button(text: String, action: String, hold: bool, width: float, pos: Vector2) -> void:
	var b := TouchActionButton.new()
	b.action = action
	b.hold = hold
	_walk_buttons.append(b)
	_place(b, text, width, pos)

func _build_button(text: String, action: String, width: float, pos: Vector2, bright: bool = false) -> Button:
	var b := Button.new()
	_place(b, text, width, pos, bright)
	b.button_down.connect(func(): GameInput.latch_action(action))
	return b

func follow(builder: Builder) -> void:
	_builder = builder
	WorldEvents.building_changed.connect(_show_building)

func _show_building() -> void:
	var on := _builder != null and _builder.active
	var holding := on and _builder.piece_id != ""
	var aiming := on and not holding and _builder.target != ""
	for b in _walk_buttons:
		b.visible = not on
	if on:
		_interact_button.visible = false
	_put.visible = holding or aiming
	_put.text = "วาง" if holding else "ย้าย"
	_put.modulate.a = 1.0 if aiming or (holding and _builder.problem == "") else 0.45
	for b in [_turn, _grow, _shrink]:
		b.visible = holding
	_lift.visible = aiming
	_done.visible = on

func _on_target_changed(interactable: Node) -> void:
	if interactable is Interactable:
		_interact_button.text = (interactable as Interactable).get_interaction_verb(player)
		_interact_button.visible = true
	else:
		_interact_button.visible = false

## Inset the whole control tree into the device safe area (notches, rounded
## corners, gesture bars — MOBILE_FIRST.md §4). Screen-pixel safe area is
## mapped into viewport units, with a comfortable minimum margin.
func _apply_safe_area() -> void:
	var m := UiKit.safe_insets(get_viewport(), 24.0)
	_safe.offset_left = m.x
	_safe.offset_top = m.y
	_safe.offset_right = -m.z
	_safe.offset_bottom = -m.w
