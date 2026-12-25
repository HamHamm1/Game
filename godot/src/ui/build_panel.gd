class_name BuildPanel
extends ModalPanel
## The pieces the player can put down: what they cost, what they do, what is in store.

var builder: Builder

var _list: VBoxContainer
var _detail: BoxContainer
var _purse: Label
var _chosen: String = ""
var _title: Label

func _ready() -> void:
	build_frame(true)
	var top := UiKit.stack(_col, 16, true)
	_title = UiKit.heading(top, "จัดหมู่บ้าน", UiKit.TITLE)
	_purse = UiKit.label(top, "", UiKit.BODY, UiKit.PINK)
	_purse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for b: Array in [["ย้าย / เก็บคืน", _empty_hands, 200], ["ปิด", set_open.bind(false), 110]]:
		var button := make_button(top, b[0], b[1])
		button.size_flags_horizontal = Control.SIZE_FILL
		button.custom_minimum_size.x = b[2]
	var halves := UiKit.stack(_col, 20, true)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list = make_scroll(halves)
	_detail = UiKit.card(halves)
	(_detail.get_parent() as Control).custom_minimum_size = Vector2(340, 0)
	(_detail.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	WorldEvents.game_loaded.connect(func(): set_open(false))

func _process(_delta: float) -> void:
	if not GameInput.consume_action("build"):
		return
	if PlacedPieces.current(get_tree()) == null:
		WorldEvents.notice_posted.emit("นี่บ้านคนอื่น จัดได้แค่บ้านตัวเอง")
		return
	builder.stop()
	_show()
	set_open(true)

func _show() -> void:
	var home := Homes.here != ""
	var choice := Village.pieces().filter(func(p): return Village.is_indoor(p["id"]) == home)
	if _chosen == "" or Village.is_indoor(_chosen) != home:
		_chosen = String(choice[0]["id"])
	_title.text = "จัดบ้าน" if home else "จัดหมู่บ้าน"
	_purse.text = "มี %d เหรียญ   วางแล้ว %d/%d ชิ้น" % [Village.coins, Village.placed_in(home).size(),
		Village.MAX_ROOM if home else Village.MAX_PLACED]
	clear(_list)
	var grid := make_grid(_list)
	if home:
		UiKit.label(_list, Village.comfort_text(), 21, UiKit.PINK, true)
		_list.move_child(_list.get_child(-1), 0)
	for p: Dictionary in choice:
		var id := String(p["id"])
		var b := make_button(grid, "", _choose.bind(id), "Card")
		b.toggle_mode = true
		b.button_pressed = id == _chosen
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		var row := UiKit.stack(b, 8, true)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
		var l := UiKit.label(row, String(p["label"]), 22)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		var free := Village.owned(id) > 0
		UiKit.label(row, "มี %d" % Village.owned(id) if free else str(int(p["price"])), 20,
			UiKit.MOSS if free else (UiKit.PINK if Village.coins >= int(p["price"]) else UiKit.MIST))
	clear(_detail)
	var p := Village.piece(_chosen)
	UiKit.heading(_detail, String(p["label"]), 27)
	UiKit.label(_detail, String(p["text"]), 21, UiKit.MIST, true)
	UiKit.label(_detail, "มีในคลัง %d ชิ้น" % Village.owned(_chosen) if Village.owned(_chosen) > 0
		else "ชิ้นละ %d เหรียญ จ่ายตอนวาง" % int(p["price"]), 21, UiKit.PINK, true)
	if home:
		UiKit.label(_detail, "ความน่าอยู่ +%d%s" % [int(p["comfort"]),
			" (มีในห้องแล้ว)" if Village.count_placed(_chosen) > 0 else ""], 21, UiKit.MOSS, true)
	if p.has("max"):
		UiKit.label(_detail, "วางแล้ว %d จาก %d" % [Village.count_placed(_chosen), int(p["max"])], 21, UiKit.MIST)
	var why := Village.refusal(_chosen)
	UiKit.label(_detail, why, 21, UiKit.PINK, true)
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(space)
	make_button(_detail, "หยิบไปวาง", _take, "Primary").disabled = why != ""

func _choose(id: String) -> void:
	_chosen = id
	_show()

func _take() -> void:
	set_open(false)
	builder.start(_chosen)

func _empty_hands() -> void:
	set_open(false)
	builder.start("")

func _on_tap() -> void:
	set_open(false)
