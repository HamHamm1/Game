class_name CookingPanel
extends ModalPanel
## Cooking: read the recipes on the left, start one on the right, then tap at the right
## moment for each step. Rules live in Cooking; missing every step still gives a dish.

enum Stage { LIST, STEP, PAUSE, RESULT }

var player: Player

var _stage: Stage = Stage.LIST
var _page_box: BoxContainer     # the recipe page
var _list: VBoxContainer
var _detail: BoxContainer
var _game: BoxContainer         # the timing game, along the bottom
var _title: Label
var _dots: StepDots
var _text: WrapLabel
var _quality: QualityDots
var _bar: TimingBar
var _hint: Label
const FREE := "*"           # the "make something up" card
const FREE_MAX := 3

var _chosen: String = ""
var _mix: Array[StringName] = []
var _recipe: Dictionary = {}
var _step: int = 0
var _score: float = 0.0
var _wait: float = 0.0
var _fire: AudioStreamPlayer

func _ready() -> void:
	build_frame(true)
	_page_box = UiKit.stack(_col, 12)
	_page_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := UiKit.stack(_page_box, 16, true)
	UiKit.heading(top, "เตาดิน", UiKit.TITLE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var shut := make_button(top, "ไว้ทีหลัง", set_open.bind(false))
	shut.size_flags_horizontal = Control.SIZE_FILL
	shut.custom_minimum_size.x = 150
	var halves := UiKit.stack(_page_box, 20, true)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list = make_scroll(halves)
	_detail = UiKit.card(halves)

	_game = UiKit.stack(_col, 10)
	var row := UiKit.stack(_game, 12, true)
	_title = UiKit.heading(row, "", UiKit.HEAD, UiKit.PINK)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dots = StepDots.new()
	row.add_child(_dots)
	_text = UiKit.label(_game, "", 27, UiKit.THREAD, true)
	_quality = QualityDots.new()
	_game.add_child(_quality)
	_bar = TimingBar.new()
	_game.add_child(_bar)
	_hint = make_label(_game, UiKit.SMALL, UiKit.MIST)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_fire = AudioStreamPlayer.new()
	_fire.stream = Sound.loop("fire")
	_fire.volume_db = -10.0
	add_child(_fire)
	visibility_changed.connect(func(): _fire.playing = visible)
	WorldEvents.cooking_requested.connect(open)
	WorldEvents.game_loaded.connect(func(): set_open(false))

func open() -> void:
	if GameInput.is_gameplay_locked() or player == null:
		return
	set_open(true)
	_show_list()

## The page fills the screen; the game only takes what it needs at the bottom.
func _layout(page: bool) -> void:
	_page_box.visible = page
	_game.visible = not page
	_dim.visible = page
	_panel.size_flags_vertical = Control.SIZE_FILL if page else Control.SIZE_SHRINK_END
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP if page else Control.MOUSE_FILTER_IGNORE

func _show_list() -> void:
	_stage = Stage.LIST
	_layout(true)
	clear(_list)
	var recipes := Cooking.recipes()
	if _chosen != FREE and (_chosen == "" or not Cooking.can_cook(_chosen, player.inventory)):
		var ready_now := recipes.filter(func(r): return Cooking.can_cook(r["id"], player.inventory))
		_chosen = String((ready_now[0] if not ready_now.is_empty() else recipes[0])["id"])
	_mix.clear()
	var free := make_button(_list, "ลองผสมเอง", _choose.bind(FREE), "Card")
	free.toggle_mode = true
	free.button_pressed = _chosen == FREE
	free.mouse_filter = Control.MOUSE_FILTER_PASS
	free.alignment = HORIZONTAL_ALIGNMENT_LEFT
	free.custom_minimum_size.y = 70
	for r: Dictionary in recipes:
		var id := String(r["id"])
		var known := Cooking.is_known(id)
		var b := make_button(_list, "", _choose.bind(id), "Card")
		b.toggle_mode = true
		b.button_pressed = id == _chosen
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.custom_minimum_size.y = 70
		var row := UiKit.stack(b, 8, true)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
		b.set_meta("id", id)
		var ok := Cooking.can_cook(id, player.inventory)
		UiKit.label(row, ItemRegistry.label_of(StringName(id)) if known else "ยังไม่รู้วิธีทำ", 24,
			UiKit.THREAD if ok else UiKit.MIST).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.label(row, "ทำได้เลย" if ok else ("ของไม่ครบ" if known else ""), 19, UiKit.MOSS if ok else UiKit.MIST)
	_show_detail()

func _choose(id: String) -> void:
	_chosen = id
	for i in _list.get_child_count():
		(_list.get_child(i) as Button).set_pressed_no_signal(String(_list.get_child(i).get_meta("id", FREE)) == id)
	_show_detail()

func _show_detail() -> void:
	clear(_detail)
	if _chosen == FREE:
		_show_mix()
		return
	var r := Cooking.recipe(_chosen)
	if not Cooking.is_known(_chosen):
		UiKit.heading(_detail, "ยังไม่รู้วิธีทำ", 28)
		UiKit.label(_detail, String(r.get("locked_text", "")), UiKit.BODY, UiKit.MIST, true)
		return
	var top := UiKit.stack(_detail, 12, true)
	UiKit.heading(top, ItemRegistry.label_of(StringName(_chosen)), 28).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Cooking.best(_chosen) > 0:
		top.add_child(QualityDots.new(Cooking.best(_chosen)))
	UiKit.label(_detail, "%s  ทำแล้ว %d ครั้ง" % [ItemRegistry.get_definition(StringName(_chosen)).text,
		Cooking.times_cooked(_chosen)], 21, UiKit.MIST, true)
	for n: Dictionary in r["ingredients"]:
		var have := player.inventory.total_of(StringName(n["item"]))
		var row := UiKit.stack(_detail, 10, true)
		UiKit.label(row, ItemRegistry.label_of(StringName(n["item"]))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.label(row, "มี %d  ใช้ %d" % [have, int(n["qty"])], UiKit.BODY, UiKit.MOSS if have >= int(n["qty"]) else UiKit.PINK)
	UiKit.label(_detail, "กินแล้ว: " + String(Meals.effect_of(_chosen)["text"]), 21, UiKit.MOSS, true)
	var s := Control.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(s)
	var go := make_button(_detail, "ลงมือทำ", _start.bind(_chosen), "Primary")
	go.disabled = not Cooking.can_cook(_chosen, player.inventory)

## Pick up to three things and see what comes of it.
func _show_mix() -> void:
	UiKit.heading(_detail, "ลองผสมเอง", 28)
	UiKit.label(_detail, "เลือกของ 1-3 อย่าง ใช้ฟืน 1 ท่อน ออกมาเป็นอะไรก็กินได้", 21, UiKit.MIST, true)
	var things := make_scroll(_detail)
	var grid := make_grid(things)
	var seen := {}
	for inst in player.inventory.slots():
		var def := inst.definition()
		if def == null or def.category != &"ingredient" or seen.has(def.id):
			continue
		seen[def.id] = true
		var b := make_button(grid, "%s  %d" % [def.label, player.inventory.total_of(def.id)], _toggle.bind(def.id), "Inset")
		b.toggle_mode = true
		b.button_pressed = def.id in _mix
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 21)
	if seen.is_empty():
		UiKit.label(things, "ยังไม่มีวัตถุดิบเลย ลองเก็บกลีบซากุระ เห็ด หรือตกปลาดู", 21, UiKit.MIST, true)
	var wood := player.inventory.total_of(&"firewood") > 0
	var go := make_button(_detail, "ลงหม้อเลย" if wood else "ไม่มีฟืน", _start_mix, "Primary")
	go.disabled = _mix.is_empty() or not wood

func _toggle(id: StringName) -> void:
	if id in _mix:
		_mix.erase(id)
	elif _mix.size() < FREE_MAX:
		_mix.append(id)
	_show_detail()

func _start_mix() -> void:
	var id := Cooking.improvise(_mix, player.inventory)
	if id != "":
		_play(id)

func _start(id: String) -> void:
	if Cooking.begin(id, player.inventory):
		_play(id)

func _play(id: String) -> void:
	_recipe = Cooking.recipe(id)
	_layout(false)
	_title.text = ItemRegistry.label_of(StringName(id))
	_dots.begin((_recipe["steps"] as Array).size())
	_dots.visible = true
	_quality.visible = false
	_bar.visible = true
	_hint.text = "แตะตอนขีดขาวอยู่ตรงช่องชมพู"
	_step = 0
	_score = 0.0
	_next_step()

func _next_step() -> void:
	_stage = Stage.STEP
	_text.words = String(_recipe["steps"][_step])
	_bar.start(randf_range(0.35, 0.8), float(_recipe.get("speed", 0.6)) * (1.0 + 0.2 * _step) * Skills.tempo("cooking"),
		Skills.steadiness("cooking"))

func _on_tap() -> void:
	match _stage:
		Stage.STEP:
			var s := _bar.stop()
			_score += s
			_dots.add(s)
			Sound.play("sizzle" if s > 0.2 else "thud")
			_text.words = "พอดีเป๊ะ!" if s > 0.95 else ("กำลังดี" if s > 0.6 else ("เกือบไป" if s > 0.2 else "พลาดจังหวะ"))
			_stage = Stage.PAUSE
			_wait = 0.7
		Stage.LIST:
			set_open(false)
		Stage.RESULT:
			if _wait <= 0.0:
				_show_list()

func _process(delta: float) -> void:
	if not visible or _wait <= 0.0:
		return
	_wait -= delta
	if _wait > 0.0 or _stage != Stage.PAUSE:
		return
	_step += 1
	if _step < (_recipe["steps"] as Array).size():
		_next_step()
		return
	var q := Cooking.finish(String(_recipe["id"]), _score / _step, player.inventory)
	_stage = Stage.RESULT
	Sound.play("dish" if q > 1 else "thud")
	_wait = 0.4   # a late tap must not skip the result
	_bar.visible = false
	_dots.visible = false
	_quality.quality = q
	_quality.visible = true
	_quality.queue_redraw()
	_text.words = "ได้%s คุณภาพ%s" % [_title.text, Cooking.QUALITY_NAMES[q]]
	_hint.text = "แตะเพื่อกลับไปที่เตา"

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		_on_tap()
		get_viewport().set_input_as_handled()
