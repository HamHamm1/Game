class_name BondWeb
extends Control
## Everyone the player knows in a ring, with threads between them: a dotted one while they
## hardly know each other, a thicker and warmer one the closer they are (Bonds). The
## threads of the one chosen stand out; a tap on a name chooses it.

signal chosen(id: String)

const COLOURS: Array[Color] = [UiKit.MIST, UiKit.THREAD, UiKit.MOSS, UiKit.PINK]
const WIDTHS: Array[float] = [2.0, 2.5, 4.0, 6.0]
const NAME := Vector2(112, 50)
const LEGEND := 34.0

var _ids: Array = []
var _who: String = ""
var _names: Dictionary = {}   # id -> Button

func _init(ids: Array = [], who: String = "") -> void:
	_ids = ids
	_who = who
	custom_minimum_size = Vector2(500, 380)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	for id: String in _ids:
		var b := Button.new()
		b.theme_type_variation = "Inset"
		b.toggle_mode = true
		b.button_pressed = id == _who
		b.text = Villagers.name_of(id)
		b.size = NAME
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): chosen.emit(id))
		add_child(b)
		_names[id] = b
	resized.connect(_lay_out)
	_lay_out()

func _lay_out() -> void:
	for i in _ids.size():
		(_names[_ids[i]] as Button).position = _at(i) - NAME * 0.5
	queue_redraw()

func _at(i: int) -> Vector2:
	var room := Vector2(size.x, size.y - LEGEND)
	if _ids.size() == 1:
		return room * 0.5
	return room * 0.5 + Vector2.from_angle(TAU * (i + 0.5) / _ids.size() - PI * 0.5) * (room - NAME - Vector2(8, 8)) * 0.5

func _draw() -> void:
	for front: bool in [false, true]:
		for i in _ids.size():
			for j in range(i + 1, _ids.size()):
				if (_who in [_ids[i], _ids[j]]) == front:
					_thread(_at(i), _at(j), Bonds.level(Bonds.key(_ids[i], _ids[j])), 1.0 if front else 0.22)
	var font := get_theme_default_font()
	var x := 0.0
	var names: Array = Bonds.level_names()
	for l in names.size():
		var y := size.y - LEGEND * 0.4
		_thread(Vector2(x, y), Vector2(x + 26, y), l, 1.0)
		draw_string(font, Vector2(x + 33, y + 6), names[l], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiKit.MIST)
		x += 33 + font.get_string_size(names[l], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 16

func _thread(a: Vector2, b: Vector2, level: int, strength: float) -> void:
	var c := Color(COLOURS[level], strength)
	if level == 0:
		draw_dashed_line(a, b, Color(c, strength * 0.7), WIDTHS[0], 7.0)
	else:
		draw_line(a, b, c, WIDTHS[level], true)
