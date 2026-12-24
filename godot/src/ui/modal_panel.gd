class_name ModalPanel
extends CanvasLayer
## Shared frame for full-attention panels (conversation, cooking, bag): a tap
## catcher over the whole screen, a dark panel along the bottom inside the safe
## area, and the matching labels and large touch buttons. Thai text uses the
## phone's own font (engine fallback).

const BUTTON_HEIGHT := 68.0

var _root: Button
var _margin: MarginContainer
var _col: VBoxContainer

func build_frame() -> void:
	layer = 5   # above the touch controls, below the pause menu
	_root = Button.new()
	_root.flat = true
	_root.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed"]:
		_root.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	# On touch-down, so timing in the cooking panel is exact.
	_root.button_down.connect(_on_tap)
	add_child(_root)

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_margin)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", make_box(Color(0.07, 0.06, 0.06, 0.86), 14, 24, 18))
	_margin.add_child(panel)
	_col = VBoxContainer.new()
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_theme_constant_override("separation", 10)
	panel.add_child(_col)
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

func make_label(parent: Control, font_size: int, color: Color = Color(0.96, 0.94, 0.90)) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func make_grid(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	parent.add_child(g)
	return g

func make_button(parent: Control, text: String, on_pressed: Callable, font_size: int = 25) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", make_box(Color(0.24, 0.20, 0.18, 0.95), 10, 16, 8))
	b.add_theme_stylebox_override("hover", make_box(Color(0.32, 0.26, 0.23, 0.95), 10, 16, 8))
	b.add_theme_stylebox_override("pressed", make_box(Color(0.52, 0.36, 0.30, 0.95), 10, 16, 8))
	b.add_theme_stylebox_override("disabled", make_box(Color(0.15, 0.14, 0.14, 0.7), 10, 16, 8))
	b.pressed.connect(Sound.play.bind("tap"))
	b.pressed.connect(on_pressed)
	parent.add_child(b)
	return b

func clear(parent: Control) -> void:
	for c in parent.get_children():
		parent.remove_child(c)
		c.queue_free()

func make_box(color: Color, radius: int, mx: float, my: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s

## Keep clear of notches and the gesture bar (MOBILE_FIRST.md §4).
func _apply_safe_area() -> void:
	var vp := get_viewport().get_visible_rect().size
	var win := Vector2(DisplayServer.window_get_size())
	var k := Vector2(vp.x / maxf(win.x, 1.0), vp.y / maxf(win.y, 1.0))
	var safe := DisplayServer.get_display_safe_area()
	# At most 1000 units wide, so lines stay readable on wide phones.
	var side := maxf(24.0, (vp.x - 1000.0) * 0.5)
	_margin.add_theme_constant_override("margin_left", int(maxf(side, safe.position.x * k.x)))
	_margin.add_theme_constant_override("margin_right", int(maxf(side, (win.x - safe.end.x) * k.x)))
	_margin.add_theme_constant_override("margin_bottom", int(maxf(20.0, (win.y - safe.end.y) * k.y)))
