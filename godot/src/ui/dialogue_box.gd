class_name DialogueBox
extends ModalPanel
## The conversation panel: speaker, one line of text, and large choice buttons.
## Tapping anywhere finishes the line, then goes on; E / Space and 1-9 do the same on a
## keyboard. Pure view of DialogueManager (which owns the gameplay lock).

const LETTERS_PER_SECOND := 48.0

var _name: Label
var _text: WrapLabel
var _choices: GridContainer
var _hint: Label
var _ask: BoxContainer
var _line: LineEdit
var _shown: float = 0.0

func _ready() -> void:
	build_frame()
	_name = UiKit.heading(_col, "", UiKit.HEAD, UiKit.PINK)
	_text = UiKit.label(_col, "", 27, UiKit.THREAD, true)
	_text.custom_minimum_size = Vector2(0, 80)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING   # Thai marks stay put
	_choices = make_grid(_col)
	_ask = UiKit.stack(_col, 12, true)
	_line = LineEdit.new()
	_line.max_length = StoryState.NAME_LIMIT
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line.custom_minimum_size.y = BUTTON_HEIGHT
	_line.text_submitted.connect(func(_t): _answer())
	# While typing on a phone the box goes to the top, clear of the keyboard.
	_line.focus_entered.connect(func(): _sit(GameInput.touch_ui_enabled))
	_line.focus_exited.connect(func(): _sit(false))
	_ask.add_child(_line)
	var ok := make_button(_ask, "ชื่อนี้แหละ", _answer, "Primary")
	ok.size_flags_horizontal = Control.SIZE_FILL
	ok.custom_minimum_size.x = 170
	_hint = make_label(_col, UiKit.SMALL, UiKit.MIST)
	_hint.text = "แตะเพื่อไปต่อ"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	DialogueManager.changed.connect(_refresh)

func _sit(at_top: bool) -> void:
	_margin.set_anchors_preset(Control.PRESET_TOP_WIDE if at_top else Control.PRESET_BOTTOM_WIDE)
	_margin.grow_vertical = Control.GROW_DIRECTION_END if at_top else Control.GROW_DIRECTION_BEGIN
	_margin.offset_top = 0.0
	_margin.offset_bottom = 0.0

func _answer() -> void:
	_line.release_focus()
	DialogueManager.answer(_line.text)

func is_writing() -> bool:
	return visible and _text.visible_ratio < 1.0

func _process(delta: float) -> void:
	if is_writing():
		_shown += delta * LETTERS_PER_SECOND
		_text.visible_ratio = minf(_shown / maxf(_text.words.length(), 1.0), 1.0)
		if not is_writing():
			_finish_line()

func _finish_line() -> void:
	_text.visible_ratio = 1.0
	_choices.modulate.a = 1.0
	_hint.modulate.a = 1.0

func _on_tap() -> void:
	if is_writing():
		_finish_line()
	else:
		DialogueManager.advance()

func _refresh() -> void:
	if visible and DialogueManager.live:   # TalkPanel takes over, the lock stays
		visible = false
		return
	set_open(DialogueManager.is_open() and not DialogueManager.live)
	clear(_choices)
	if not visible:
		return
	_name.text = DialogueManager.speaker
	_name.visible = _name.text != ""
	_text.words = DialogueManager.text
	_text.visible_ratio = 0.0
	_shown = 0.0
	var list := DialogueManager.choices
	var asking := DialogueManager.asking
	_ask.visible = not asking.is_empty()
	if _ask.visible:
		_line.text = ""
		_line.placeholder_text = String(asking["hint"])
	_hint.visible = list.is_empty() and asking.is_empty()
	_choices.visible = not list.is_empty()
	_choices.modulate.a = 0.35   # there to be read, and to be tapped, from the start
	_hint.modulate.a = 0.0
	for i in list.size():
		make_button(_choices, String(list[i]["text"]), DialogueManager.choose.bind(i))

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not visible or _line.has_focus() or k == null or not k.pressed or k.echo:
		return
	if k.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		_on_tap()
	elif k.physical_keycode >= KEY_1 and k.physical_keycode <= KEY_9:
		DialogueManager.choose(k.physical_keycode - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()
