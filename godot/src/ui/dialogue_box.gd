class_name DialogueBox
extends ModalPanel
## The conversation panel: speaker, one line of text, and large choice buttons.
## Tapping anywhere goes on; E / Space and 1-6 do the same on a keyboard. Pure view
## of DialogueManager (which owns the gameplay lock).

var _name: Label
var _text: Label
var _choices: GridContainer
var _hint: Label

func _ready() -> void:
	build_frame()
	_name = make_label(_col, 24, Color(0.95, 0.76, 0.62))
	_text = make_label(_col, 28)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, 84)
	_choices = make_grid(_col)
	_hint = make_label(_col, 20, Color(1, 1, 1, 0.55))
	_hint.text = "แตะเพื่อไปต่อ"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	DialogueManager.changed.connect(_refresh)

func _on_tap() -> void:
	DialogueManager.advance()

func _refresh() -> void:
	set_open(DialogueManager.is_open())
	clear(_choices)
	if not visible:
		return
	_name.text = DialogueManager.speaker
	_text.text = DialogueManager.text
	var list := DialogueManager.choices
	_hint.visible = list.is_empty()
	_choices.visible = not list.is_empty()
	for i in list.size():
		make_button(_choices, String(list[i]["text"]), DialogueManager.choose.bind(i))

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not visible or k == null or not k.pressed or k.echo:
		return
	if k.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		DialogueManager.advance()
	elif k.physical_keycode >= KEY_1 and k.physical_keycode <= KEY_6:
		DialogueManager.choose(k.physical_keycode - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()
