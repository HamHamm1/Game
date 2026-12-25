class_name TalkPanel
extends ModalPanel
## Free conversation: type anything, and the answer is written out as it arrives. Sits at
## the bottom so the villager is seen, and at the top while typing, clear of a phone's
## keyboard. Pure view of LiveTalk.

const LETTERS_PER_SECOND := 48.0

var _name: Label
var _asked: Label
var _text: WrapLabel
var _notice: WrapLabel
var _yes: Button
var _row: BoxContainer
var _line: LineEdit
var _send: Button
var _setup: Button
var _shown: float = 0.0
var _wait: float = 0.0
var _spoke: bool = false

func _ready() -> void:
	build_frame(true)
	_dim.visible = false   # the villager stays in view
	_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	var top := UiKit.stack(_col, 14, true)
	_name = UiKit.heading(top, "", UiKit.HEAD, UiKit.PINK)
	_asked = UiKit.label(top, "", UiKit.SMALL, UiKit.MIST)
	_asked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_asked.clip_text = true
	_asked.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_asked.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_text = UiKit.label(_col, "", 26, UiKit.THREAD, true)
	_text.custom_minimum_size = Vector2(0, 112)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_notice = UiKit.label(_col, "", UiKit.SMALL, UiKit.PINK, true)
	_yes = make_button(_col, "", LiveTalk.accept, "Primary")
	_row = UiKit.stack(_col, 12, true)
	_line = LineEdit.new()
	_line.max_length = int(LiveTalk.config.defaults["message_limit"])
	_line.placeholder_text = "พิมพ์คุยอะไรก็ได้"
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line.custom_minimum_size.y = BUTTON_HEIGHT
	_line.text_submitted.connect(func(_t): _on_send())
	_row.add_child(_line)
	_line.focus_entered.connect(func():
		if GameInput.touch_ui_enabled:
			_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN)
	_line.focus_exited.connect(func(): _panel.size_flags_vertical = Control.SIZE_SHRINK_END)
	_send = make_button(_row, "ส่ง", _on_send, "Primary")
	_setup = make_button(_row, "ใส่คีย์ AI", func(): WorldEvents.ai_settings_requested.emit(), "Primary")
	for b: Array in [[_send, 120], [_setup, 200], [make_button(_row, "พอแค่นี้", DialogueManager.end), 150]]:
		(b[0] as Button).size_flags_horizontal = Control.SIZE_FILL
		(b[0] as Button).custom_minimum_size.x = b[1]
	DialogueManager.changed.connect(_on_dialogue)
	LiveTalk.changed.connect(_refresh)

func _on_dialogue() -> void:
	if DialogueManager.live == visible:
		return
	if DialogueManager.live:
		_line.text = ""
		LiveTalk.open(DialogueManager.npc_id)
	else:
		_line.release_focus()
	if not DialogueManager.live and DialogueManager.is_open():
		visible = false   # DialogueBox goes on, the lock stays
		return
	set_open(DialogueManager.live)
	if DialogueManager.live:
		_refresh()

func _refresh() -> void:
	if not visible:
		return
	var ready_now := LiveTalk.is_ready()
	var feeling := String(ReplyCheck.EMOTIONS[LiveTalk.emotion])
	_name.text = DialogueManager.speaker + ("  (%s)" % feeling if feeling != "" else "")
	_asked.text = "เธอ: " + LiveTalk.asked if LiveTalk.asked != "" else ""
	_notice.words = LiveTalk.notice if ready_now \
		else "ต้องใส่คีย์ AI ก่อนถึงจะพิมพ์คุยสด ๆ ได้ ส่วนบทสนทนาปกติไม่ต้องใช้"
	_notice.visible = _notice.words != ""
	_yes.visible = LiveTalk.proposal != ""
	if _yes.visible:
		_yes.text = String(Together.activity(LiveTalk.proposal)["button"])
	_line.visible = ready_now
	_send.visible = ready_now
	_setup.visible = not ready_now
	_send.text = "ส่ง" if LiveTalk.state == LiveTalk.State.IDLE else "หยุด"
	if not LiveTalk.text.begins_with(_text.words) or _text.words == "" or LiveTalk.text == "":
		_shown = 0.0
		_spoke = false
	_text.words = LiveTalk.text
	if not _spoke and LiveTalk.text != "":
		_spoke = true
		DialogueManager.gesture(LiveTalk.text)

func _process(delta: float) -> void:
	if not visible:
		return
	if LiveTalk.state == LiveTalk.State.WAITING:
		_wait += delta
		_text.words = ".".repeat(1 + int(_wait * 3.0) % 3)
		_text.visible_ratio = 1.0
		return
	_shown = minf(_shown + delta * LETTERS_PER_SECOND, float(_text.words.length()))
	_text.visible_ratio = _shown / maxf(_text.words.length(), 1.0)

func _on_send() -> void:
	if LiveTalk.state != LiveTalk.State.IDLE:
		LiveTalk.stop()
		return
	var words := _line.text
	if words.strip_edges() == "":
		return
	_line.text = ""
	if GameInput.touch_ui_enabled:   # the keyboard goes, the villager comes into view
		_line.release_focus()
	LiveTalk.say(words)

## A tap beside the box puts the keyboard away, nothing more.
func _on_tap() -> void:
	_line.release_focus()
	_shown = float(_text.words.length())
