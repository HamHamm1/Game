class_name CookingPanel
extends ModalPanel
## Cooking: choose a recipe, then tap at the right moment for each step. Rules live
## in Cooking; missing every step still gives a (plain) dish.

enum Stage { LIST, STEP, PAUSE, RESULT }

var player: Player

var _stage: Stage = Stage.LIST
var _title: Label
var _text: Label
var _bar: TimingBar
var _grid: GridContainer
var _hint: Label
var _recipe: Dictionary = {}
var _step: int = 0
var _score: float = 0.0
var _wait: float = 0.0
var _fire: AudioStreamPlayer

func _ready() -> void:
	build_frame()
	_title = make_label(_col, 26, Color(0.95, 0.76, 0.62))
	_text = make_label(_col, 26)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bar = TimingBar.new()
	_col.add_child(_bar)
	_grid = make_grid(_col)
	_hint = make_label(_col, 20, Color(1, 1, 1, 0.55))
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

func _show_list() -> void:
	_stage = Stage.LIST
	_title.text = "เตาดิน"
	_text.text = "วันนี้ทำอะไรดี"
	_bar.visible = false
	_hint.visible = false
	_grid.visible = true
	clear(_grid)
	for r: Dictionary in Cooking.recipes():
		var id := String(r["id"])
		var line := String(r.get("locked_text", "ยังไม่รู้วิธีทำ"))
		if Cooking.is_known(id):
			var parts: Array[String] = []
			for n: Dictionary in r["ingredients"]:
				var item := StringName(n["item"])
				parts.append("%s %d/%d" % [ItemRegistry.label_of(item), player.inventory.total_of(item), int(n["qty"])])
			line = "   ".join(parts)
		var b := make_button(_grid, "%s\n%s" % [ItemRegistry.label_of(StringName(id)), line], _start.bind(id), 21)
		b.disabled = not Cooking.can_cook(id, player.inventory)
	make_button(_grid, "ไว้ทีหลัง", set_open.bind(false))

func _start(id: String) -> void:
	if not Cooking.begin(id, player.inventory):
		return
	_recipe = Cooking.recipe(id)
	_title.text = ItemRegistry.label_of(StringName(id))
	_grid.visible = false
	_bar.visible = true
	_hint.visible = true
	_hint.text = "แตะตอนขีดขาวอยู่ตรงช่องสว่าง"
	_step = 0
	_score = 0.0
	_next_step()

func _next_step() -> void:
	_stage = Stage.STEP
	_text.text = String(_recipe["steps"][_step])
	_bar.start(randf_range(0.35, 0.8), float(_recipe.get("speed", 0.6)) * (1.0 + 0.2 * _step))

func _on_tap() -> void:
	match _stage:
		Stage.STEP:
			var s := _bar.stop()
			_score += s
			Sound.play("sizzle" if s > 0.2 else "thud")
			_text.text = "พอดีเป๊ะ!" if s > 0.95 else ("กำลังดี" if s > 0.6 else ("เกือบไป" if s > 0.2 else "พลาดจังหวะ"))
			_stage = Stage.PAUSE
			_wait = 0.7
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
	_text.text = "ได้ %s คุณภาพ: %s" % [_title.text, Cooking.QUALITY_NAMES[q]]
	_hint.text = "แตะเพื่อกลับไปที่เตา"

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		_on_tap()
		get_viewport().set_input_as_handled()
