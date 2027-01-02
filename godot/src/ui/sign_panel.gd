class_name SignPanel
extends ModalPanel
## Write a few words on a placed sign. Sits at the top, clear of a phone's keyboard.

var _line: LineEdit
var _uid: String = ""

func _ready() -> void:
	build_frame(true)
	_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	UiKit.heading(_col, "เขียนป้าย", UiKit.HEAD, UiKit.PINK)
	var row := UiKit.stack(_col, 12, true)
	_line = LineEdit.new()
	_line.max_length = 28
	_line.placeholder_text = "เขียนอะไรก็ได้"
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line.custom_minimum_size.y = BUTTON_HEIGHT
	_line.text_submitted.connect(func(_t): _done())
	row.add_child(_line)
	var ok := make_button(row, "เสร็จแล้ว", _done, "Primary")
	ok.size_flags_horizontal = Control.SIZE_FILL
	ok.custom_minimum_size.x = 170
	WorldEvents.sign_requested.connect(_open)
	WorldEvents.game_loaded.connect(func(): set_open(false))

func _open(uid: String) -> void:
	if GameInput.is_gameplay_locked():
		return
	_uid = uid
	_line.text = String(Village.placed()[uid].get("text", ""))
	set_open(true)
	_line.grab_focus()

func _done() -> void:
	Village.set_text(_uid, _line.text)
	_line.release_focus()
	set_open(false)

func _on_tap() -> void:
	_done()
