class_name AiPanel
extends ModalPanel
## Where the phone's owner gives the live talk its key and picks the model. Opened from
## the pause menu or the conversation, so it works while the game is paused.

var _key: LineEdit
var _model: OptionButton
var _note: WrapLabel
var _said: WrapLabel
var _test: AnthropicProvider
var _was_locked: bool = false

func _ready() -> void:
	build_frame(true)
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim.color.a = 0.8
	_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var top := UiKit.stack(_col, 12, true)
	UiKit.heading(top, "คุยสดกับ AI", UiKit.HEAD, UiKit.PINK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fixed(make_button(top, "เสร็จแล้ว", _close, "Primary"), 170)
	var row := UiKit.stack(_col, 12, true)
	_key = LineEdit.new()
	_key.secret = true
	_key.placeholder_text = "คีย์ API ของ Claude (sk-ant-...)"
	_key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_key.custom_minimum_size.y = BUTTON_HEIGHT
	_key.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	row.add_child(_key)
	_fixed(make_button(row, "วางคีย์", func(): _key.text = AiConfig.clean(DisplayServer.clipboard_get())), 140)
	_fixed(make_button(row, "ลบคีย์", _remove), 130)
	var second := UiKit.stack(_col, 12, true)
	_model = OptionButton.new()
	_model.focus_mode = Control.FOCUS_NONE
	_model.custom_minimum_size.y = BUTTON_HEIGHT
	_model.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m: Dictionary in LiveTalk.config.models():
		_model.add_item(String(m["label"]))
	_model.item_selected.connect(func(_i): _store())
	second.add_child(_model)
	_fixed(make_button(second, "ลองเชื่อมต่อ", _try), 200)
	_said = UiKit.label(_col, "", UiKit.SMALL, UiKit.MOSS, true)
	_note = UiKit.label(_col, "", UiKit.SMALL, UiKit.MIST, true)
	WorldEvents.ai_settings_requested.connect(_open)
	_test = AnthropicProvider.new()
	_test.key = func() -> String: return LiveTalk.config.key
	_test.done.connect(func(r):
		LiveTalk.config.add_usage(r["usage"])
		_tell("เชื่อมต่อได้แล้ว", true))
	_test.failed.connect(func(kind): _tell(String(LiveTalk.config.defaults["errors"][kind]), false))
	add_child(_test)

func _fixed(b: Button, width: float) -> void:
	b.size_flags_horizontal = Control.SIZE_FILL
	b.custom_minimum_size.x = width

func _open() -> void:
	_was_locked = GameInput.is_panel_open()
	_key.text = LiveTalk.config.key
	for i in _model.item_count:
		if LiveTalk.config.models()[i]["id"] == LiveTalk.config.model:
			_model.select(i)
	_said.words = ""
	_describe()
	set_open(true)

func _describe() -> void:
	_note.words = "%s ใช้ไปแล้วประมาณ $%.3f\nข้อความที่พิมพ์คุยและสถานการณ์ในเกมจะถูกส่งไปที่ Anthropic ซึ่งอาจเก็บไว้ถึง 30 วัน และคิดเงินจากบัญชีของคีย์นี้ อย่าพิมพ์ข้อมูลส่วนตัว คีย์เก็บไว้ในเครื่องนี้เท่านั้น สร้างคีย์ได้ที่ platform.claude.com แล้วตั้งวงเงินไว้ด้วย" % [
		String(LiveTalk.config.model_info()["text"]), LiveTalk.config.spent]

func _tell(words: String, good: bool) -> void:
	_said.words = words
	_said.add_theme_color_override("font_color", UiKit.MOSS if good else UiKit.PINK)
	_describe()

func _store() -> void:
	LiveTalk.config.key = AiConfig.clean(_key.text)
	LiveTalk.config.model = String(LiveTalk.config.models()[maxi(_model.selected, 0)]["id"])
	LiveTalk.config.write()
	_describe()

func _remove() -> void:
	_test.cancel()
	_key.text = ""
	_store()
	_tell("ลบคีย์แล้ว", true)

func _try() -> void:
	_store()
	if LiveTalk.config.key == "":
		_tell("ยังไม่ได้ใส่คีย์", false)
		return
	_test.endpoint = String(LiveTalk.config.defaults["endpoint"])
	_tell("กำลังลอง...", true)
	_test.send(PromptBuilder.build(LiveTalk.config, LiveTalk.profile("haruki"), [], [], "ทักทายสั้น ๆ"))

func _close() -> void:
	_store()
	_test.cancel()
	_key.release_focus()
	set_open(false)
	if _was_locked:   # back to the conversation this was opened from
		GameInput.set_gameplay_locked(true)
	LiveTalk.changed.emit()
