class_name FishingPanel
extends ModalPanel
## Fishing: wait for the bite, strike in time, then play the fish with well-timed
## taps. Rules live in Fishing. The rings are drawn by the water shader.

enum Stage { WAIT, BITE, PLAY, PAUSE, RESULT }

const BITE_TIME := 1.1       # seconds to strike
const LAND_SCORE := 0.3      # average timing needed to land a fish

var player: Player
var stage: Stage = Stage.WAIT

var _title: Label
var _text: Label
var _bar: TimingBar
var _grid: GridContainer
var _wait: float = 0.0
var _nibble: float = 0.0
var _id: String = ""
var _pull: int = 0
var _score: float = 0.0
var _spot := Vector3.ZERO
var _ring: float = 0.0       # strength of the rings on the water
var _look: Tween

func _ready() -> void:
	build_frame()
	_title = make_label(_col, 26, Color(0.95, 0.76, 0.62))
	_text = make_label(_col, 26)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bar = TimingBar.new()
	_col.add_child(_bar)
	_grid = make_grid(_col)
	WorldEvents.fishing_requested.connect(open)
	WorldEvents.game_loaded.connect(close)

func open(spot: Vector3) -> void:
	if GameInput.is_gameplay_locked() or player == null:
		return
	_spot = spot
	set_open(true)
	# Look a little below the line, so it stays clear of the panel.
	var rig := player.camera_rig
	var d := spot - rig.camera.global_position
	var from := Vector2(rig.rotation.y, rig.pitch_node.rotation.x)
	var yaw := from.x + angle_difference(from.x, atan2(-d.x, -d.z))
	var pitch := atan2(d.y, Vector2(d.x, d.z).length()) - 0.22
	_look = create_tween()
	_look.tween_method(func(v: Vector2): rig.set_look(v.x, v.y), from, Vector2(yaw, pitch), 0.5) \
		.set_trans(Tween.TRANS_SINE)
	_cast()

func close() -> void:
	if _look != null:
		_look.kill()
	_ring = 0.0
	_ripple()
	set_open(false)

func _cast() -> void:
	stage = Stage.WAIT
	_wait = randf_range(3.0, 8.0)
	_nibble = randf_range(1.0, 2.5)
	_title.text = "ริมลำธาร"
	_text.text = "หย่อนเบ็ดแล้ว คอยดูวงน้ำ... พอปลากินเบ็ดค่อยแตะ"
	_bar.visible = false
	_buttons([["เก็บเบ็ด", close]])
	_ring = 0.5
	Sound.play("plop", -4.0)

func _buttons(list: Array) -> void:
	clear(_grid)
	for b: Array in list:
		make_button(_grid, b[0], b[1])
	_grid.visible = not list.is_empty()

func _on_tap() -> void:
	match stage:
		Stage.WAIT:
			# Too early: it swims off for a moment. No other penalty.
			_text.text = "ใจร้อนไปหน่อย ปลาตกใจหนีไปแล้ว รอใหม่นะ"
			_wait = randf_range(4.0, 8.0)
			_nibble = 2.5
			_ring = 0.4
		Stage.BITE:
			_pull = 0
			_score = 0.0
			_title.text = "ติดเบ็ดแล้ว!"
			_buttons([])
			_next_pull()
		Stage.PLAY:
			var s := _bar.stop()
			_score += s
			_ring = 1.0
			Sound.play("splash", -4.0)
			_text.text = "ดึงได้จังหวะเลย!" if s > 0.6 else ("ยังอยู่ ๆ" if s > 0.2 else "สายตึงไปแล้ว!")
			_pull += 1
			stage = Stage.PAUSE
			_wait = 0.7

func _next_pull() -> void:
	stage = Stage.PLAY
	var d := Fishing.fish(_id)
	_bar.visible = true
	_text.text = "แตะตอนขีดขาวอยู่ตรงช่องสว่าง (%d/%d)" % [_pull + 1, int(d["pulls"])]
	_bar.start(randf_range(0.25, 0.8), float(d["speed"]) * (1.0 + 0.12 * _pull))

func _process(delta: float) -> void:
	if not visible:
		return
	_ring = move_toward(_ring, 0.0, delta * 0.5)
	_ripple()
	if stage == Stage.PLAY or stage == Stage.RESULT:
		return
	_wait -= delta
	if stage == Stage.WAIT:
		_nibble -= delta
		if _nibble <= 0.0 and _wait > 0.8:   # a small touch of the bait, not a bite
			_nibble = randf_range(1.5, 3.0)
			_ring = 0.35
	if _wait > 0.0:
		return
	match stage:
		Stage.WAIT:
			_id = Fishing.pick(randf())
			stage = Stage.BITE
			_wait = BITE_TIME
			_ring = 1.0
			_title.text = "กินเบ็ดแล้ว!"
			_text.text = "แตะเลย!"
			_buttons([])   # the whole screen is the strike
			Sound.play("splash")
		Stage.BITE:
			_ended("หลุดไปแล้ว", "ช้าไปนิดเดียวเอง")
		Stage.PAUSE:
			if _pull < int(Fishing.fish(_id)["pulls"]):
				_next_pull()
			else:
				_finish(_score / _pull)

func _finish(skill: float) -> void:
	if skill < LAND_SCORE:
		_ended("หลุดไปแล้ว", "เงาในน้ำตัวไม่เล็กเลย ไว้ลองใหม่")
		return
	var d := Fishing.fish(_id)
	var first := Fishing.caught(_id) == 0
	var r := Fishing.land(_id, skill, randf(), player.inventory)
	var line := "ยาว %.1f ซม." % r["size"]
	if first:
		line += "  ตัวแรกเลย! " + String(d["text"])
	elif r["record"]:
		line += "  ตัวใหญ่ที่สุดเท่าที่เคยจับได้!"
	if StoryState.is_doing("haruki", ["river", "bridge"]):
		var words: Array = d["haruki"]
		line += "\nHaruki: " + String(words[randi() % words.size()])
	Sound.play("dish")
	_ended(String(d["label"]) if not bool(d.get("release", false)) else String(d["label"]) + " (ปล่อยคืนลำธารแล้ว)", line)

func _ended(title: String, text: String) -> void:
	stage = Stage.RESULT
	_title.text = title
	_text.text = text
	_bar.visible = false
	_buttons([["หย่อนเบ็ดอีกที", _cast], ["พอแค่นี้", close]])

func _ripple() -> void:
	for m: MeshInstance3D in get_tree().get_nodes_in_group(&"stream_water"):
		(m.material_override as ShaderMaterial).set_shader_parameter("ripple", Vector3(_spot.x, _spot.z, _ring))

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo():
		if (event as InputEventKey).physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
			_on_tap()
		get_viewport().set_input_as_handled()
