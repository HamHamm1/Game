class_name UiKit
extends RefCounted
## The look of every screen: indigo-dyed cloth, white thread, one blossom pink for
## what matters now, moss for what is done. Colours, type, and the shared Theme.

const CLOTH := Color(0.075, 0.102, 0.170, 0.94)     # panels
const FOLD := Color(0.137, 0.184, 0.290)            # cards and buttons on a panel
const FOLD_LIT := Color(0.196, 0.255, 0.388)
const WELL := Color(0.047, 0.067, 0.118)            # sunk: bar tracks
const THREAD := Color(0.937, 0.949, 0.965)          # text, stitches
const MIST := Color(0.655, 0.722, 0.831)            # quiet text
const PINK := Color(0.965, 0.714, 0.773)
const PINK_DEEP := Color(0.800, 0.439, 0.541)
const PLUM := Color(0.365, 0.243, 0.373)
const MOSS := Color(0.682, 0.808, 0.553)

const TITLE := 32
const HEAD := 25
const BODY := 23
const SMALL := 20

static var _theme: Theme

static func heading_font() -> Font:
	return load("res://assets/fonts/trirong_semibold.ttf")

static func box(color: Color, radius: int = 10, mx: float = 0.0, my: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/anuphan_medium.ttf")
	t.default_font_size = BODY
	t.set_color("font_color", "Label", THREAD)
	_buttons(t, "Button", FOLD, FOLD_LIT, THREAD)
	_buttons(t, "OptionButton", FOLD, FOLD_LIT, THREAD)
	_buttons(t, "CheckButton", Color(FOLD, 0.0), Color(FOLD, 0.5), THREAD)
	# The one button that matters on a screen.
	t.set_type_variation("Primary", "Button")
	_buttons(t, "Primary", PINK, PINK.lightened(0.25), CLOTH)
	# The page that is open.
	t.set_type_variation("Tab", "Button")
	_buttons(t, "Tab", Color(FOLD, 0.0), FOLD, MIST)
	t.set_stylebox("disabled", "Tab", box(FOLD_LIT, 8, 16, 8))
	t.set_color("font_disabled_color", "Tab", THREAD)
	# A card that can be chosen.
	t.set_type_variation("Card", "Button")
	_buttons(t, "Card", FOLD, FOLD_LIT, THREAD)
	var chosen := box(FOLD_LIT, 10, 16, 10)
	chosen.set_border_width_all(2)
	chosen.border_color = PINK
	t.set_stylebox("pressed", "Card", chosen)
	t.set_type_variation("Inset", "Button")   # a button lying on a card
	_buttons(t, "Inset", CLOTH, FOLD_LIT, THREAD)
	t.set_stylebox("pressed", "Inset", chosen)
	t.set_stylebox("hover_pressed", "Inset", chosen)
	t.set_stylebox("hover_pressed", "Card", chosen)

	t.set_stylebox("normal", "LineEdit", box(WELL, 10, 16, 8))
	t.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	t.set_color("font_color", "LineEdit", THREAD)
	t.set_color("font_placeholder_color", "LineEdit", Color(MIST, 0.6))
	t.set_stylebox("background", "ProgressBar", box(WELL, 6))
	t.set_stylebox("fill", "ProgressBar", box(PINK, 6))
	t.set_stylebox("slider", "HSlider", box(WELL, 6, 0, 6))
	t.set_stylebox("grabber_area", "HSlider", box(PINK_DEEP, 6, 0, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(PINK, 6, 0, 6))
	for s in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(s, "HSlider", _knob())
	t.set_stylebox("scroll", "VScrollBar", box(Color(WELL, 0.6), 4, 4, 0))
	for s in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(s, "VScrollBar", box(FOLD_LIT, 4, 4, 0))
	t.set_stylebox("panel", "PopupMenu", box(FOLD, 10, 12, 10))
	t.set_stylebox("hover", "PopupMenu", box(FOLD_LIT, 6))
	t.set_color("font_color", "PopupMenu", THREAD)
	t.set_constant("v_separation", "PopupMenu", 18)
	_theme = t
	return t

## A slider knob big enough to see under a thumb.
static func _knob() -> Texture2D:
	var g := Gradient.new()
	g.offsets = [0.0, 0.88, 0.96]
	g.colors = [THREAD, THREAD, Color(THREAD, 0.0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 34
	t.height = 34
	return t

static func _buttons(t: Theme, type: String, rest: Color, lit: Color, ink: Color) -> void:
	t.set_stylebox("normal", type, box(rest, 10, 16, 8))
	t.set_stylebox("hover", type, box(rest, 10, 16, 8))    # a finger does not hover
	t.set_stylebox("pressed", type, box(lit, 10, 16, 8))
	t.set_stylebox("disabled", type, box(Color(WELL, 0.75), 10, 16, 8))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, type, ink)
	t.set_color("font_disabled_color", type, Color(MIST, 0.55))

static func label(parent: Node, text: String, font_size: int = BODY, color: Color = THREAD, wrap: bool = false) -> Label:
	var l := WrapLabel.new() if wrap else Label.new()
	if wrap:
		(l as WrapLabel).words = text
	else:
		l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

static func heading(parent: Node, text: String, font_size: int = HEAD, color: Color = THREAD) -> Label:
	var l := label(parent, text, font_size, color)
	l.add_theme_font_override("font", heading_font())
	return l

static func bar(parent: Node, part: float, color: Color = PINK) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.step = 0.001
	b.value = part
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 10)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if color != PINK:
		b.add_theme_stylebox_override("fill", box(color, 6))
	parent.add_child(b)
	return b

static func stack(parent: Node, gap: int = 6, sideways: bool = false) -> BoxContainer:
	var c: BoxContainer = HBoxContainer.new() if sideways else VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c

## A quiet panel to group text on; returns the column inside.
static func card(parent: Node, color: Color = FOLD) -> BoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", box(color, 10, 18, 12))
	parent.add_child(p)
	return stack(p, 6)

## Screen insets of a CanvasLayer's viewport that keep clear of notches and the
## gesture bar, never under `least` (MOBILE_FIRST.md §4): left, top, right, bottom.
static func safe_insets(vp: Viewport, least: float) -> Vector4:
	var size := vp.get_visible_rect().size
	var win := Vector2(DisplayServer.window_get_size())
	var k := Vector2(size.x / maxf(win.x, 1.0), size.y / maxf(win.y, 1.0))
	var safe := DisplayServer.get_display_safe_area()
	return Vector4(maxf(least, safe.position.x * k.x), maxf(least, safe.position.y * k.y),
		maxf(least, (win.x - safe.end.x) * k.x), maxf(least, (win.y - safe.end.y) * k.y))

static func block_name(block: int) -> String:
	return ["ก่อนรุ่งสาง", "เช้า", "บ่าย", "เย็น", "ดึก"][block]

static func weather_name(state: int) -> String:
	return ["ฟ้าโปร่ง", "ฟ้าครึ้ม", "ฝนปรอย", "หมอกลง"][state]

## "2 ชม. 10 นาที" of game time.
static func duration(minutes: int) -> String:
	var h := minutes / 60
	var m := minutes % 60
	if h == 0:
		return "%d นาที" % m
	return "%d ชม." % h if m == 0 else "%d ชม. %d นาที" % [h, m]
