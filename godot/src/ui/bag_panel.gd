class_name BagPanel
extends ModalPanel
## The notebook: what the player carries (and may eat), tasks and goals, skills, what
## has happened with Haruki (data/journal/memories.json), fish, and recipes. It shows
## what other systems know and passes on two wishes: eat this, collect that reward.

const MEMORIES := "res://data/journal/memories.json"
const TABS := ["กระเป๋า", "งาน", "ทักษะ", "เรื่องราว", "ปลา", "อาหาร"]
const CLOSENESS := [[0, "เพิ่งรู้จัก"], [2, "คุ้นเคยกัน"], [4, "เพื่อน"], [8, "เพื่อนสนิท"], [14, "คนสำคัญ"]]

var player: Player
var _tabs: BoxContainer
var _title: Label
var _side: Label          # beside the title
var _body: BoxContainer
var _list: VBoxContainer
var _detail: BoxContainer
var _tab: int = 0
var _chosen: ItemInstance
var _trading: bool = false   # opened at the village baskets
var _memories: Array = []

func _ready() -> void:
	build_frame(true)
	_memories = JSON.parse_string(FileAccess.get_file_as_string(MEMORIES))
	var halves := UiKit.stack(_col, 24, true)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL

	_tabs = UiKit.stack(halves, 6)
	_tabs.size_flags_horizontal = Control.SIZE_FILL
	_tabs.custom_minimum_size = Vector2(170, 0)
	for i in TABS.size():
		make_button(_tabs, TABS[i], show_tab.bind(i), "Tab").alignment = HORIZONTAL_ALIGNMENT_LEFT
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_child(space)
	make_button(_tabs, "ปิด", set_open.bind(false))

	var page := UiKit.stack(halves, 12)
	var top := UiKit.stack(page, 16, true)
	_title = UiKit.heading(top, "", UiKit.TITLE)
	_side = UiKit.label(top, "", UiKit.SMALL, UiKit.MIST)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_side.size_flags_vertical = Control.SIZE_SHRINK_END
	_body = UiKit.stack(page, 18, true)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list = make_scroll(_body)
	_detail = UiKit.card(_body)
	(_detail.get_parent() as Control).custom_minimum_size = Vector2(330, 0)
	(_detail.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	WorldEvents.game_loaded.connect(func(): set_open(false))
	WorldEvents.trade_requested.connect(_trade)

func _process(_delta: float) -> void:
	if GameInput.consume_action("bag") and player != null:
		_chosen = null
		_trading = false
		show_tab(1 if Goals.waiting() > 0 else 0)
		set_open(true)

func _trade() -> void:
	if GameInput.is_gameplay_locked() or player == null:
		return
	_chosen = null
	_trading = true
	show_tab(0)
	set_open(true)

func show_tab(tab: int) -> void:
	var same := tab == _tab
	_tab = tab
	for i in TABS.size():
		(_tabs.get_child(i) as Button).disabled = i == tab
	var waiting := Goals.waiting()
	(_tabs.get_child(1) as Button).text = TABS[1] + (" (%d)" % waiting if waiting > 0 else "")
	_title.text = TABS[tab]
	_side.text = ""
	clear(_list)
	(_detail.get_parent() as Control).visible = tab == 0
	if not same:
		(_list.get_parent().get_parent() as ScrollContainer).scroll_vertical = 0
	match tab:
		0: _bag()
		1: _goals()
		2: _skills()
		3: _story()
		4: _fish()
		5: _food()

func _empty(text: String) -> void:
	UiKit.label(_list, text, UiKit.BODY, UiKit.MIST, true)

# --- bag ---------------------------------------------------------------------

func _bag() -> void:
	_title.text = "ขายของ" if _trading else TABS[0]
	_side.text = "มี %d เหรียญ" % Village.coins
	var slots := player.inventory.slots()
	if _chosen not in slots:
		_chosen = slots[0] if not slots.is_empty() else null
	(_detail.get_parent() as Control).visible = _chosen != null
	if _chosen == null:
		_empty("ยังไม่มีอะไรเลย ลองดูที่ราวตากปลาหรือโรงเก็บของในหมู่บ้าน")
		return
	var grid := make_grid(_list)
	for inst in slots:
		var b := make_button(grid, "", _choose.bind(inst), "Card")
		b.toggle_mode = true
		b.button_pressed = inst == _chosen
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.custom_minimum_size = Vector2(0, 78)
		var row := UiKit.stack(b, 8, true)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
		var name_col := UiKit.stack(row, 2)
		name_col.alignment = BoxContainer.ALIGNMENT_CENTER
		UiKit.label(name_col, ItemRegistry.label_of(inst.definition_id)).clip_text = true
		if inst.quality > 0:
			name_col.add_child(QualityDots.new(inst.quality))
		UiKit.heading(row, "%d" % inst.quantity, UiKit.HEAD, UiKit.MIST)
	_show_detail()

func _choose(inst: ItemInstance) -> void:
	_chosen = inst
	show_tab(0)

func _show_detail() -> void:
	clear(_detail)
	var id := _chosen.definition_id
	var def := _chosen.definition()
	UiKit.heading(_detail, ItemRegistry.label_of(id), 27)
	if def != null and def.text != "":
		UiKit.label(_detail, def.text, 21, UiKit.MIST, true)
	if _chosen.quality > 0:
		var row := UiKit.stack(_detail, 10, true)
		row.add_child(QualityDots.new(_chosen.quality))
		UiKit.label(row, Cooking.QUALITY_NAMES[_chosen.quality], 21, UiKit.PINK)
		var effect := Meals.effect_of(String(id))
		if not effect.is_empty():
			UiKit.label(_detail, "กินแล้ว: %s\nนาน %s" % [effect["text"],
				UiKit.duration(Meals.minutes_for(String(id), _chosen.quality))], 21, UiKit.MOSS, true)
			if Meals.minutes_left() > 0:
				UiKit.label(_detail, "จะแทนผลของมื้อก่อนที่ยังเหลืออยู่", UiKit.SMALL, UiKit.MIST, true)
			if not _trading:
				_push_down()
				make_button(_detail, "กินเลย", _eat, "Primary")
	else:
		var uses: Array[String] = []
		for r: Dictionary in Cooking.recipes():
			if Cooking.is_known(r["id"]) and r["ingredients"].any(func(n): return n["item"] == String(id)):
				uses.append(ItemRegistry.label_of(StringName(r["id"])))
		if not uses.is_empty():
			UiKit.label(_detail, "ใช้ทำ: " + ", ".join(uses), 21, UiKit.THREAD, true)

	if _trading:
		UiKit.label(_detail, "ราคาชิ้นละ %d เหรียญ" % Village.price_of(_chosen), 21, UiKit.PINK)
		_push_down()
		make_button(_detail, "ขาย 1 ชิ้น", _sell.bind(1), "Primary")
		if _chosen.quantity > 1:
			make_button(_detail, "ขายทั้งหมด (%d เหรียญ)" % (Village.price_of(_chosen) * _chosen.quantity), _sell.bind(_chosen.quantity), "Inset")

func _sell(qty: int) -> void:
	WorldEvents.notice_posted.emit("ได้ %d เหรียญ" % Village.sell(_chosen, qty, player.inventory))
	Sound.play("pickup")
	show_tab(0)

func _push_down() -> void:
	var s := Control.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(s)

func _eat() -> void:
	if Meals.eat(_chosen, player.inventory):
		Sound.play("dish")
	show_tab(0)

# --- tasks and goals ---------------------------------------------------------

func _goals() -> void:
	for t: Dictionary in Seasons.as_tasks() + StoryState.active_quests():
		var c := UiKit.card(_list, UiKit.FOLD_LIT)
		UiKit.heading(c, String(t["title"]), UiKit.HEAD, UiKit.PINK)
		for n: Dictionary in t["needs"]:
			var done: bool = n["have"] >= n["qty"]
			var row := UiKit.stack(c, 10, true)
			UiKit.label(row, "%s  %s" % [n["label"], "" if done else "(%s)" % n["where"]], 21).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiKit.label(row, "%d/%d" % [n["have"], n["qty"]], 21, UiKit.MOSS if done else UiKit.MIST)
		if t["ready"]:
			UiKit.label(c, String(t["where"]), 21, UiKit.MOSS, true)
	var all := Goals.all()
	_side.text = "สำเร็จ %d/%d" % [all.filter(Goals.is_claimed).size(), all.size()]
	# Rewards first, then what is under way, then what is done.
	for step in 3:
		for g: Dictionary in all:
			var at := 2 if Goals.is_claimed(g) else (0 if Goals.can_claim(g) else 1)
			if at == step:
				_goal(g, at)

func _goal(g: Dictionary, at: int) -> void:
	var c := UiKit.card(_list, UiKit.FOLD if at < 2 else Color(UiKit.FOLD, 0.45))
	var row := UiKit.stack(c, 14, true)
	var words := UiKit.stack(row, 6)
	UiKit.label(words, String(g["label"]), UiKit.BODY, UiKit.THREAD if at < 2 else UiKit.MIST, true)
	if at == 2:
		UiKit.label(row, "เสร็จแล้ว", UiKit.SMALL, UiKit.MOSS)
		return
	UiKit.label(words, "รางวัล: " + Goals.reward_text(g), UiKit.SMALL, UiKit.MIST, true)
	var target := int(g["target"])
	if at == 0:
		var b := make_button(row, "รับรางวัล", _claim.bind(g), "Primary")
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size.x = 170
	elif target > 1:
		var have := mini(Goals.value(g), target)
		UiKit.bar(words, float(have) / target)
		UiKit.label(row, "%d/%d" % [have, target], UiKit.BODY, UiKit.MIST)

func _claim(g: Dictionary) -> void:
	if Goals.claim(g, player.inventory):
		Sound.play("dish")
		WorldEvents.notice_posted.emit("ได้รับ " + Goals.reward_text(g))
	show_tab(1)

# --- skills ------------------------------------------------------------------

func _skills() -> void:
	_side.text = Meals.active_text() + ("  อีก " + UiKit.duration(Meals.minutes_left()) if Meals.minutes_left() > 0 else "")
	for d: Dictionary in Skills.all():
		var id := String(d["id"])
		var l := Skills.level(id)
		var c := UiKit.card(_list)
		var row := UiKit.stack(c, 12, true)
		UiKit.heading(row, String(d["label"]), 27).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.heading(row, "ระดับ %d" % l, UiKit.HEAD, UiKit.PINK)
		UiKit.bar(c, Skills.progress(id))
		UiKit.label(c, String(d["text"]) if l >= Skills.MAX_LEVEL else "%s  (อีก %d แต้มถึงระดับถัดไป)"
			% [d["text"], Skills.points_for(l + 1) - Skills.points(id)], UiKit.SMALL, UiKit.MIST, true)
		for p: Dictionary in d["perks"]:
			var has := l >= int(p["level"])
			var line := UiKit.stack(c, 12, true)
			var tag := UiKit.label(line, "ได้แล้ว" if has else "ระดับ %d" % int(p["level"]), 19, UiKit.MOSS if has else UiKit.MIST)
			tag.custom_minimum_size.x = 76
			UiKit.label(line, "%s: %s" % [p["label"], p["text"]], 21, UiKit.THREAD if has else UiKit.MIST, true)

# --- story -------------------------------------------------------------------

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
	var known := Villagers.all().filter(func(v): return Villagers.met(v["id"]))
	if known.is_empty():
		_empty("หน้ากระดาษยังว่างอยู่ ลองข้ามสะพานไปคุยกับคนในหมู่บ้าน")
		return
	_year()
	for v: Dictionary in known:
		_person(v)
	for m: Dictionary in memories():
		var card := UiKit.card(_list)
		UiKit.heading(card, String(m["title"]))
		UiKit.label(card, DialogueManager.pick(m["text"]), 21, UiKit.MIST, true)

## Where the year stands and what is coming.
func _year() -> void:
	var s := Seasons.season()
	var c := UiKit.card(_list)
	var row := UiKit.stack(c, 12, true)
	UiKit.heading(row, String(s["label"]), 27).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Seasons.day_of() > 0:
		UiKit.label(row, "วันที่ %d จาก %d" % [Seasons.day_of(), Seasons.DAYS], 21, UiKit.MIST)
	UiKit.label(c, String(s["text"]), 21, UiKit.MIST, true)
	var n := Seasons.festival_in()
	if n >= 0 and n <= Seasons.FESTIVAL_DAY:
		var f: Dictionary = s["festival"]
		var when := "คืนนี้" if n == 0 else "พรุ่งนี้" if n == 1 else "อีก %d วัน" % n
		UiKit.label(c, "%s: %s ที่%s" % [when, f["title"], f["where"]] if not Seasons.was_kept() else "%s ผ่านไปด้วยดี" % f["title"], 21, UiKit.PINK, true)

## How close the player is to one of them, and where they are now.
func _person(v: Dictionary) -> void:
	var a := StoryState.affinity(v["id"])
	var c := UiKit.card(_list, UiKit.FOLD_LIT)
	var row := UiKit.stack(c, 12, true)
	UiKit.heading(row, v["name"], 27).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.heading(row, closeness(a), UiKit.HEAD, UiKit.PINK)
	var from := 0
	var to := 0
	for step: Array in CLOSENESS:
		if a >= int(step[0]):
			from = int(step[0])
		elif to == 0:
			to = int(step[0])
	UiKit.bar(c, 1.0 if to == 0 else float(a - from) / (to - from), UiKit.MOSS)
	var at := StoryState.where_is(v["id"])
	if at != "":
		UiKit.label(c, "ตอนนี้: " + at, 21, UiKit.MIST)

# --- fish and food -----------------------------------------------------------

func _fish() -> void:
	_side.text = "จับได้ทั้งหมด %d ตัว" % Fishing.total()
	for d: Dictionary in Fishing.all():
		var id := String(d["id"])
		var known := Fishing.caught(id) > 0
		var c := UiKit.card(_list, UiKit.FOLD if known else Color(UiKit.FOLD, 0.45))
		var row := UiKit.stack(c, 12, true)
		UiKit.heading(row, String(d["label"]) if known else "ยังไม่เคยเจอ", UiKit.HEAD,
			UiKit.THREAD if known else UiKit.MIST).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if known:
			UiKit.label(row, "%d ตัว   ใหญ่สุด %.1f ซม." % [Fishing.caught(id), Fishing.best(id)], 21, UiKit.PINK)
		UiKit.label(c, String(d["text"] if known else d["hint"]), 21, UiKit.MIST, true)

func _food() -> void:
	for r: Dictionary in Cooking.recipes():
		var id := String(r["id"])
		var known := Cooking.is_known(id)
		var c := UiKit.card(_list, UiKit.FOLD if known else Color(UiKit.FOLD, 0.45))
		var row := UiKit.stack(c, 12, true)
		UiKit.heading(row, ItemRegistry.label_of(StringName(id)) if known else "ยังไม่รู้วิธีทำ", UiKit.HEAD,
			UiKit.THREAD if known else UiKit.MIST).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not known:
			UiKit.label(c, String(r.get("locked_text", "")), 21, UiKit.MIST, true)
			continue
		if Cooking.best(id) > 0:
			row.add_child(QualityDots.new(Cooking.best(id)))
		var parts: Array[String] = []
		for n: Dictionary in r["ingredients"]:
			parts.append("%s x%d" % [ItemRegistry.label_of(StringName(n["item"])), int(n["qty"])])
		UiKit.label(c, "%s   ทำแล้ว %d ครั้ง" % [",  ".join(parts), Cooking.times_cooked(id)], 21, UiKit.MIST, true)
		UiKit.label(c, "กินแล้ว: " + String(Meals.effect_of(id)["text"]), 21, UiKit.MOSS, true)

func _on_tap() -> void:
	set_open(false)

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo():
		set_open(false)
		get_viewport().set_input_as_handled()
