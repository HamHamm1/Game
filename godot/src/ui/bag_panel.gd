class_name BagPanel
extends ModalPanel
## What the player carries, and the notebook: what has happened with Haruki
## (data/journal/memories.json), fish caught and dishes learnt. Read only.

const MEMORIES := "res://data/journal/memories.json"
const TABS := ["ของในกระเป๋า", "เรื่องราว", "ปลา", "อาหาร"]
const CLOSENESS := [[0, "เพิ่งรู้จัก"], [2, "คุ้นเคยกัน"], [4, "เพื่อน"], [8, "เพื่อนสนิท"], [14, "คนสำคัญ"]]

var player: Player
var _tabs: HBoxContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _tab: int = 0
var _memories: Array = []

func _ready() -> void:
	build_frame()
	_memories = JSON.parse_string(FileAccess.get_file_as_string(MEMORIES))
	_tabs = HBoxContainer.new()
	_tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tabs.add_theme_constant_override("separation", 10)
	_col.add_child(_tabs)
	for i in TABS.size():
		make_button(_tabs, TABS[i], show_tab.bind(i), 22)
	make_button(_tabs, "ปิด", set_open.bind(false), 22)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(0, 300)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	WorldEvents.game_loaded.connect(func(): set_open(false))

func _process(_delta: float) -> void:
	if GameInput.consume_action("bag") and player != null:
		show_tab(0)
		set_open(true)

func show_tab(tab: int) -> void:
	_tab = tab
	for i in TABS.size():
		(_tabs.get_child(i) as Button).disabled = i == tab
	clear(_list)
	_scroll.scroll_vertical = 0
	match tab:
		0: _bag()
		1: _story()
		2: _fish()
		3: _food()

func _line(text: String, font_size: int = 24, color: Color = Color(0.96, 0.94, 0.90)) -> void:
	var l := make_label(_list, font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = text

func _heading(text: String) -> void:
	_line(text, 24, Color(0.95, 0.76, 0.62))

func _bag() -> void:
	for inst in player.inventory.slots():
		_line("%s x%d%s" % [ItemRegistry.label_of(inst.definition_id), inst.quantity,
			"  (%s)" % Cooking.QUALITY_NAMES[inst.quality] if inst.quality > 0 else ""])
	if _list.get_child_count() == 0:
		_line("ยังไม่มีอะไรเลย")

static func closeness(affinity: int) -> String:
	var out := ""
	for c: Array in CLOSENESS:
		if affinity >= int(c[0]):
			out = String(c[1])
	return out

## The memories that have happened, newest first.
func memories() -> Array:
	var out := _memories.filter(func(m: Dictionary): return StoryState.matches(m["when"]))
	out.reverse()
	return out

func _story() -> void:
	if StoryState.has_flag("met_haruki"):
		_line("Haruki  (%s)" % closeness(StoryState.affinity("haruki")), 24, Color(0.80, 0.88, 0.74))
	for m: Dictionary in memories():
		_heading(String(m["title"]))
		_line(DialogueManager.pick(m["text"]), 22)
	if _list.get_child_count() == 0:
		_line("หน้ากระดาษยังว่างอยู่")

func _fish() -> void:
	for d: Dictionary in Fishing.all():
		var id := String(d["id"])
		if Fishing.caught(id) > 0:
			_heading("%s  จับได้ %d ตัว  ใหญ่สุด %.1f ซม." % [d["label"], Fishing.caught(id), Fishing.best(id)])
			_line(String(d["text"]), 22)
		else:
			_line("???  " + String(d["hint"]), 22, Color(1, 1, 1, 0.55))

func _food() -> void:
	for r: Dictionary in Cooking.recipes():
		var id := String(r["id"])
		if Cooking.is_known(id):
			var parts: Array[String] = []
			for n: Dictionary in r["ingredients"]:
				parts.append("%s x%d" % [ItemRegistry.label_of(StringName(n["item"])), int(n["qty"])])
			_heading("%s  ทำแล้ว %d ครั้ง" % [ItemRegistry.label_of(StringName(id)), Cooking.times_cooked(id)])
			_line("   ".join(parts), 22)
		else:
			_line("???  " + String(r.get("locked_text", "")), 22, Color(1, 1, 1, 0.55))

func _on_tap() -> void:
	set_open(false)

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo():
		set_open(false)
		get_viewport().set_input_as_handled()
