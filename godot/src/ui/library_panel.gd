class_name LibraryPanel
extends PagePanel
## The shelves of the book house, and the record of the village. The rules are in Library.

const TABS := ["ชั้นหนังสือ", "บันทึกหมู่บ้าน"]

var _asked: bool = false
var _open_book: String = ""

func _ready() -> void:
	build_page(TABS)
	WorldEvents.library_requested.connect(func(): _asked = true)
	WorldEvents.game_loaded.connect(func(): _asked = false)

func _process(_delta: float) -> void:
	if _asked and not DialogueManager.is_open() and not GameInput.is_gameplay_locked():
		_asked = false
		_open_book = Library.books()[0]["id"]
		show_tab(0)
		set_open(true)

func show_tab(tab: int) -> void:
	turn_to(tab, TABS[tab])
	show_detail(tab == 0)
	if tab == 0:
		_shelf()
	else:
		_record()

func _shelf() -> void:
	_side.text = "อ่านแล้ว %d/%d" % [Library.read_count(), Library.books().size()]
	var grid := make_grid(_list)
	for b: Dictionary in Library.books():
		var there := Library.is_there(b)
		var col := UiKit.stack(choice_card(grid, b["id"] == _open_book, _take.bind(b["id"])), 2)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		UiKit.label(col, String(b["title"]) if there else "ที่ว่างบนชั้น", UiKit.BODY, UiKit.THREAD if there else UiKit.MIST).clip_text = true
		UiKit.label(col, "อ่านแล้ว" if Library.has_read(b["id"]) else Skills.label_of(b["skill"]) if there else "ยังไม่ถึงเวลา",
			UiKit.SMALL, UiKit.MOSS if Library.has_read(b["id"]) else UiKit.MIST)
	var b: Dictionary = Library.books().filter(func(x): return x["id"] == _open_book)[0]
	if not Library.is_there(b):
		UiKit.heading(_detail, "ที่ว่างบนชั้น", 27)
		UiKit.label(_detail, String(b["locked"]), 21, UiKit.MIST, true)
		return
	UiKit.heading(_detail, String(b["title"]), 27).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if Library.has_read(b["id"]):
		for p: String in b["pages"]:
			UiKit.label(_detail, p, 21, UiKit.THREAD, true)
		if b.has("gives"):
			UiKit.label(_detail, String(b["gives"]), 21, UiKit.MOSS, true)
		return
	UiKit.label(_detail, "ได้ประสบการณ์%s +%d" % [Skills.label_of(b["skill"]), Library.points(b)], 21, UiKit.MOSS, true)
	_push_down()
	if Library.can_read_new():
		make_button(_detail, "เปิดอ่าน", _read.bind(b), "Primary")
	else:
		UiKit.label(_detail, "วันนี้อ่านเล่มใหม่ไปแล้ว พรุ่งนี้ค่อยมาต่อ", 21, UiKit.PINK, true)

func _take(id: String) -> void:
	_open_book = id
	show_tab(0)

func _read(b: Dictionary) -> void:
	if Library.read(b):
		Sound.play("page")
	show_tab(0)

func _record() -> void:
	var pages := Library.record()
	if pages.is_empty():
		_empty("สมุดเล่มนี้ยังว่างอยู่ Kaede คงอยากได้อะไรสักอย่างมาเป็นหน้าแรก")
		return
	_side.text = "เขียนโดย Kaede"
	for p: Dictionary in pages:
		var c := UiKit.card(_list)
		UiKit.heading(c, String(p["title"]))
		UiKit.label(c, String(p["text"]), 21, UiKit.MIST, true)
