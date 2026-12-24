class_name DialogueBox
extends CanvasLayer
## The conversation panel: speaker, one line of text, and up to four large choice
## buttons. Tapping anywhere goes on; E / Space and 1-4 do the same on a keyboard.
## Pure view of DialogueManager. Uses the phone's own Thai font (engine fallback).

const TEXT_SIZE := 28
const BUTTON_HEIGHT := 68.0

var _root: Control
var _margin: MarginContainer
var _name: Label
var _text: Label
var _choices: GridContainer
var _hint: Label

func _ready() -> void:
	layer = 5   # above the touch controls, below the pause menu
	_build()
	DialogueManager.changed.connect(_refresh)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_refresh()

func _build() -> void:
	# Full-screen catcher: tap anywhere to go on, and no touch reaches the game.
	var tap := Button.new()
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed"]:
		tap.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	tap.pressed.connect(DialogueManager.advance)
	add_child(tap)
	_root = tap

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_margin)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _box(Color(0.07, 0.06, 0.06, 0.86), 14, 24, 18))
	_margin.add_child(panel)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	_name = _label(col, 24, Color(0.95, 0.76, 0.62))
	_text = _label(col, TEXT_SIZE, Color(0.96, 0.94, 0.90))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, 84)

	_choices = GridContainer.new()
	_choices.columns = 2
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.add_theme_constant_override("h_separation", 12)
	_choices.add_theme_constant_override("v_separation", 10)
	col.add_child(_choices)

	_hint = _label(col, 20, Color(1, 1, 1, 0.55))
	_hint.text = "แตะเพื่อไปต่อ"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _refresh() -> void:
	var open := DialogueManager.is_open()
	if visible != open and not GameInput.touch_ui_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	visible = open
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()
	if not open:
		return
	_name.text = DialogueManager.speaker
	_text.text = DialogueManager.text
	var list := DialogueManager.choices
	_hint.visible = list.is_empty()
	_choices.visible = not list.is_empty()
	for i in list.size():
		var b := Button.new()
		b.text = String(list[i]["text"])
		b.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 25)
		b.add_theme_stylebox_override("normal", _box(Color(0.24, 0.20, 0.18, 0.95), 10, 16, 8))
		b.add_theme_stylebox_override("hover", _box(Color(0.32, 0.26, 0.23, 0.95), 10, 16, 8))
		b.add_theme_stylebox_override("pressed", _box(Color(0.52, 0.36, 0.30, 0.95), 10, 16, 8))
		b.pressed.connect(DialogueManager.choose.bind(i))
		_choices.add_child(b)

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not visible or k == null or not k.pressed or k.echo:
		return
	if k.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		DialogueManager.advance()
	elif k.physical_keycode >= KEY_1 and k.physical_keycode <= KEY_4:
		DialogueManager.choose(k.physical_keycode - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()

func _label(parent: Control, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _box(color: Color, radius: int, mx: float, my: float) -> StyleBoxFlat:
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
