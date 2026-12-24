class_name DialogueBox
extends CanvasLayer
## M3.0 — a simple pixel dialogue box. Opens with a speaker name + a list of lines,
## advances one line per interact, and emits `finished` when the last line closes.
## Screen-space (unaffected by the camera zoom).

signal finished

var _panel: PanelContainer
var _name_label: Label
var _text_label: Label
var _hint: Label
var _lines: Array = []
var _i: int = 0
var _open: bool = false

func _ready() -> void:
	layer = 10
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -300.0
	_panel.offset_right = 300.0
	_panel.offset_top = -150.0
	_panel.offset_bottom = -24.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1420ee")
	sb.border_color = Color("e7d9b0ff")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_panel.add_child(vb)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 22)
	_name_label.add_theme_color_override("font_color", Color("f4c8dcff"))
	vb.add_child(_name_label)
	_text_label = Label.new()
	_text_label.add_theme_font_size_override("font_size", 20)
	_text_label.add_theme_color_override("font_color", Color("f2ecd8ff"))
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.custom_minimum_size = Vector2(0, 54)
	vb.add_child(_text_label)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color("b0a48cff"))
	_hint.text = "[ Enter / Space / แตะ เพื่อไปต่อ ]"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_hint)
	_panel.visible = false

func open(speaker: String, lines: Array) -> void:
	_lines = lines.duplicate()
	if _lines.is_empty():
		_lines = ["..."]
	_i = 0
	_open = true
	_name_label.text = speaker
	_text_label.text = str(_lines[0])
	_panel.visible = true

func advance() -> void:
	if not _open:
		return
	_i += 1
	if _i >= _lines.size():
		close()
	else:
		_text_label.text = str(_lines[_i])

func close() -> void:
	_open = false
	_panel.visible = false
	finished.emit()

func is_open() -> bool:
	return _open
