class_name ModalPanel
extends CanvasLayer
## Shared frame for full-attention panels: a tap catcher over the whole screen and a
## stitched cloth inside the safe area, either along the bottom (conversation, timing
## games) or as a whole page (notebook, hearth). Looks come from UiKit.

const BUTTON_HEIGHT := 64.0

var _root: Button
var _margin: MarginContainer
var _panel: StitchedPanel
var _col: VBoxContainer
var _dim: ColorRect
var _page: bool = false
var _fade: Tween

func build_frame(page: bool = false) -> void:
	layer = 5   # above the touch controls, below the pause menu
	_page = page
	_root = Button.new()
	_root.flat = true
	_root.theme = UiKit.theme()
	_root.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed"]:
		_root.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	# On touch-down, so timing in the cooking panel is exact.
	_root.button_down.connect(_on_tap)
	add_child(_root)

	if page:
		_dim = ColorRect.new()
		_dim.color = Color(0.02, 0.03, 0.06, 0.45)
		_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		_root.add_child(_dim)

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT if page else Control.PRESET_BOTTOM_WIDE)
	_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_margin)

	_panel = StitchedPanel.new()
	if page:
		_panel.mouse_filter = Control.MOUSE_FILTER_STOP   # only a tap beside it closes
	_margin.add_child(_panel)
	_col = VBoxContainer.new()
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_theme_constant_override("separation", 10)
	_panel.add_child(_col)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	visible = false

## A tap anywhere outside a button.
func _on_tap() -> void:
	pass

func set_open(open: bool) -> void:
	if visible == open:
		return
	visible = open
	GameInput.set_gameplay_locked(open)
	if not GameInput.touch_ui_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		if _fade != null:
			_fade.kill()
		_margin.modulate.a = 0.0
		_fade = create_tween()
		_fade.tween_property(_margin, "modulate:a", 1.0, 0.14)

func make_label(parent: Control, font_size: int, color: Color = UiKit.THREAD) -> Label:
	return UiKit.label(parent, "", font_size, color)

func make_grid(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	parent.add_child(g)
	return g

## `kind`: "" for an ordinary button, else a UiKit variation (Primary, Tab, Card).
func make_button(parent: Control, text: String, on_pressed: Callable, kind: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = kind
	b.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(Sound.play.bind("tap"))
	b.pressed.connect(on_pressed)
	parent.add_child(b)
	return b

## A scrolling column that takes the rest of the height; drags work over its cards.
func make_scroll(parent: Control) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.scroll_deadzone = 12
	parent.add_child(s)
	var gap := MarginContainer.new()   # room for the scroll bar
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.add_theme_constant_override("margin_right", 14)
	s.add_child(gap)
	return UiKit.stack(gap, 10) as VBoxContainer

func clear(parent: Control) -> void:
	for c in parent.get_children():
		parent.remove_child(c)
		c.queue_free()

func _apply_safe_area() -> void:
	var m := UiKit.safe_insets(get_viewport(), 22.0)
	var wide := get_viewport().get_visible_rect().size.x
	# Lines stay readable on wide phones.
	var side := (wide - (1240.0 if _page else 1000.0)) * 0.5
	_margin.add_theme_constant_override("margin_left", int(maxf(side, m.x)))
	_margin.add_theme_constant_override("margin_top", int(m.y))
	_margin.add_theme_constant_override("margin_right", int(maxf(side, m.z)))
	_margin.add_theme_constant_override("margin_bottom", int(m.w))
