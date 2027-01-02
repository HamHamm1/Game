class_name HallPanel
extends PagePanel
## The long table in the big hall: calling everybody, laying the dishes, and the evenings
## there have been. The rules are in Hall.

const TABS := ["มื้อรวม", "ที่ผ่านมา"]

var player: Player
var _asked: bool = false
var _tray: Array[ItemInstance] = []     # a stack appears once for each dish taken from it

func _ready() -> void:
	build_page(TABS)
	WorldEvents.hall_requested.connect(func(): _asked = true)
	WorldEvents.game_loaded.connect(func(): _asked = false)

func _process(_delta: float) -> void:
	if _asked and player != null and not DialogueManager.is_open() and not GameInput.is_gameplay_locked():
		_asked = false
		_tray.clear()
		show_tab(0)
		set_open(true)

func show_tab(tab: int) -> void:
	turn_to(tab, TABS[tab])
	show_detail(tab == 0)
	if tab == 1:
		_past()
		return
	match Hall.state():
		"on": _laying()
		"soon": _called()
		"eaten":
			_empty("จานว่างหมดแล้ว เสียงซามิเซ็งดังมาจากเวที")
			show_detail(false)
		_: _calling()

# --- before ------------------------------------------------------------------

func _calling() -> void:
	_empty("โต๊ะยาวสองตัว เบาะสิบสองใบ รอแค่คนกับกับข้าว")
	_empty("นัดแล้วทุกคนจะมาที่นี่ตอนหกโมงเย็น")
	_empty("เตรียมอาหารที่ทำเองมา %d ถึง %d จาน" % [Hall.LEAST, Hall.MOST])
	_empty("ยิ่งหลายอย่าง ยิ่งมีโอกาสถูกใจหลายคน")
	UiKit.heading(_detail, "นัดทุกคน", 27)
	var why := Hall.why_not()
	UiKit.label(_detail, why if why != "" else "คืนนี้" if Hall.next_night() == TimeManager.day_index else "เย็นแล้ว นัดเป็นคืนพรุ่งนี้",
		21, UiKit.PINK if why != "" else UiKit.MOSS, true)
	_push_down()
	make_button(_detail, "นัดเลย", _call, "Primary").disabled = why != ""

func _call() -> void:
	if Hall.call_everyone():
		Sound.play("pickup")
	show_tab(0)

func _called() -> void:
	_side.text = Hall.when_text() + " 18:00"
	_about()
	_empty("ทำอาหารเตรียมไว้ แล้วมาวางที่โต๊ะนี้ตอนทุกคนมาถึง")
	_wish(_detail)

func _about() -> void:
	var c := UiKit.card(_list, UiKit.FOLD_LIT)
	UiKit.heading(c, String(Hall.night()["title"]))
	UiKit.label(c, String(Hall.night()["text"]), 21, UiKit.MIST, true)

func _wish(to: Control) -> void:
	var w := Hall.wish()
	if w.is_empty():
		return
	UiKit.label(to, "มีคนอยากกิน", UiKit.SMALL, UiKit.MIST)
	UiKit.heading(to, ItemRegistry.label_of(StringName(w["dish"])), 27).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.label(to, "%s พูดถึงมาหลายวันแล้ว" % Villagers.name_of(w["who"]), 21, UiKit.PINK, true)

# --- laying the table --------------------------------------------------------

func _laying() -> void:
	_side.text = "บนโต๊ะ %d/%d" % [_tray.size(), Hall.MOST]
	_about()
	var dishes := player.inventory.slots().filter(func(i): return i.quality > 0)
	if dishes.is_empty():
		_empty("ยังไม่มีอาหารที่ทำเองในกระเป๋า เตาดินยังอุ่นอยู่ ไปทำแล้วกลับมาทัน")
	var grid := make_grid(_list)
	for inst: ItemInstance in dishes:
		var on := _tray.count(inst)
		var row := choice_card(grid, on > 0, _lay.bind(inst))
		var col := UiKit.stack(row, 2)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		UiKit.label(col, ItemRegistry.label_of(inst.definition_id)).clip_text = true
		col.add_child(QualityDots.new(inst.quality))
		UiKit.heading(row, "%d/%d" % [on, inst.quantity], UiKit.HEAD, UiKit.MOSS if on > 0 else UiKit.MIST)
	_wish(_detail)
	_push_down()
	if not _tray.is_empty():
		make_button(_detail, "เก็บคืนทั้งหมด", _clear_tray, "Inset")
	var why := Hall.not_yet(_tray)
	if why != "":
		UiKit.label(_detail, why, 21, UiKit.PINK, true)
	make_button(_detail, "เริ่มมื้อ", _begin, "Primary").disabled = why != ""

## One more of this on the table; all of it there, or no room: back off again.
func _lay(inst: ItemInstance) -> void:
	if _tray.count(inst) < inst.quantity and _tray.size() < Hall.MOST:
		_tray.append(inst)
		Sound.play("thud", -6.0)
	else:
		_tray = _tray.filter(func(i): return i != inst)
	show_tab(0)

func _clear_tray() -> void:
	_tray.clear()
	show_tab(0)

func _begin() -> void:
	if not Hall.begin(_tray, player.inventory):
		show_tab(0)
		return
	_tray.clear()
	Sound.play("dish")
	set_open(false)
	DialogueManager.start("hall", null)

# --- the evenings there have been ---------------------------------------------

func _past() -> void:
	if Hall.past().is_empty():
		_empty("ยังไม่เคยกินข้าวด้วยกันที่นี่")
		return
	_side.text = "ทั้งหมด %d คืน" % Hall.nights_held()
	for n: Dictionary in Hall.past():
		var c := UiKit.card(_list)
		UiKit.heading(c, String(n["title"]))
		UiKit.label(c, "วันที่ %d  %s" % [int(n["day"]) + 1, ", ".join((n["dishes"] as Array).map(func(d): return ItemRegistry.label_of(StringName(d))))], 21, UiKit.MIST, true)
