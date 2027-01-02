class_name EndingPanel
extends ModalPanel
## The page that closes Haruki's story: how it ended, and what the two of you did.
## Opens once the last talk is over; the game goes on afterwards.

const FILE := "res://data/journal/endings.json"

var _waiting: bool = false
var _quiet: float = 0.0
var _title: Label
var _text: WrapLabel
var _facts: GridContainer

func _ready() -> void:
	build_frame(true)
	_title = UiKit.heading(_col, "", UiKit.TITLE, UiKit.PINK)
	_text = UiKit.label(_col, "", 26, UiKit.THREAD, true)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_facts = make_grid(_col)
	_facts.columns = 3
	make_button(_col, "อยู่ในหมู่บ้านต่อ", func(): set_open(false), "Primary")
	WorldEvents.ending_reached.connect(func(): _waiting = true)
	WorldEvents.game_loaded.connect(func():
		_waiting = false
		set_open(false))

func _process(delta: float) -> void:
	if _waiting and not DialogueManager.is_open() and not GameInput.is_panel_open():
		_quiet += delta
		if _quiet > 3.0:   # a moment with the view, and for the notice of the present
			_waiting = false
			_show_page()
	else:
		_quiet = 0.0

static func ending() -> Dictionary:
	for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(FILE)):
		if StoryState.matches(e["when"]):
			return e
	return {}

func _show_page() -> void:
	var e := ending()
	if e.is_empty():
		return
	_title.text = String(e["title"])
	_text.words = "\n".join((e["text"] as Array).map(DialogueManager.pick))
	clear(_facts)
	for f: Array in [["อยู่มาแล้ว", "%d วัน" % (TimeManager.day_index + 1)], ["ทำอาหาร", "%d จาน" % Cooking.total()],
			["จับปลา", "%d ตัว" % Fishing.total()], ["วางของในหมู่บ้าน", "%d ชิ้น" % Village.count_placed()],
			["หาเงินได้", "%d เหรียญ" % Village.earned],
			["ปลาคาร์ปใต้สะพาน", StoryState.fill("{koi}") if StoryState.has_flag("koi_named") else "ยังไม่มีชื่อ"]]:
		var c := UiKit.card(_facts)
		(c.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.label(c, f[0], UiKit.SMALL, UiKit.MIST)
		UiKit.label(c, f[1], UiKit.HEAD)
	set_open(true)
