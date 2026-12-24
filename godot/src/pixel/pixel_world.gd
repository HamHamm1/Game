class_name PixelWorld
extends Node2D
## M3.0 — the 2D pixel village: a terrain TileMapLayer (grass / flowers / dirt
## road / a stream with a bridge), Y-sorted houses, trees, rocks, a lantern and a
## sign (all with base collision), a player, wandering villager NPCs, a dialogue
## box, and on-screen touch controls so it plays on Android. All art is the
## procedurally-baked pixel set (assets/pixel/); no 3D models are used.

const TILE := 16
const COLS := 46
const ROWS := 32
const STREAM_ROWS := [15, 16]
const BRIDGE_COLS := [21, 22, 23]
const ROAD_COLS := [21, 22, 23]
const ROAD_ROWS := [8, 9]

var _tilemap: TileMapLayer
var _entities: Node2D          # y-sorted: objects + characters
var _solids: Node2D            # invisible object collision
var _dialogue: DialogueBox
var _player: PixelPlayer
var _active_npc: PixelNpc = null

func _ready() -> void:
	add_to_group("pixel_world")
	_build_tilemap()
	_entities = Node2D.new()
	_entities.name = "Entities"
	_entities.y_sort_enabled = true
	add_child(_entities)
	_solids = Node2D.new()
	_solids.name = "Solids"
	add_child(_solids)
	_place_objects()
	_spawn_player()
	_spawn_npcs()
	_dialogue = DialogueBox.new()
	_dialogue.name = "Dialogue"
	add_child(_dialogue)
	_build_touch_controls()

# --- terrain ----------------------------------------------------------------

func _build_tilemap() -> void:
	_tilemap = TileMapLayer.new()
	_tilemap.name = "Terrain"
	_tilemap.tile_set = PixelArt.terrain_tileset()
	_tilemap.collision_enabled = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	for y in ROWS:
		for x in COLS:
			var t := PixelArt.Tile.GRASS
			if rng.randf() < 0.06:
				t = PixelArt.Tile.FLOWER
			if y in STREAM_ROWS and not (x in BRIDGE_COLS):
				t = PixelArt.Tile.WATER
			if _on_road(x, y) and not (y in STREAM_ROWS and not (x in BRIDGE_COLS)):
				t = PixelArt.Tile.PATH
			_tilemap.set_cell(Vector2i(x, y), int(t), Vector2i(0, 0))
	add_child(_tilemap)

func _on_road(x: int, y: int) -> bool:
	if x in ROAD_COLS:
		return true
	if y in ROAD_ROWS and x >= 7 and x <= 38:
		return true
	return false

func _cell(x: int, y: int) -> Vector2:
	return Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)

# --- objects ----------------------------------------------------------------

func _place_objects() -> void:
	# houses (base-centre at the given tile), north of the stream along the road
	for h in [[9, 6], [31, 6], [15, 12], [30, 12], [38, 10]]:
		_object("house.png", _cell(h[0], h[1]), Vector2(26, 9))
	# trees, kept off the road and stream
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var placed := 0
	while placed < 16:
		var x := rng.randi_range(2, COLS - 3)
		var y := rng.randi_range(2, ROWS - 3)
		if _on_road(x, y) or (y in STREAM_ROWS) or (absf(y - 15.5) < 2.0):
			continue
		_object("tree.png", _cell(x, y), Vector2(5, 3))
		placed += 1
	# rocks along the stream banks
	for r in [[12, 14], [28, 17], [34, 14], [8, 17], [40, 16]]:
		_object("rock.png", _cell(r[0], r[1]), Vector2(0, 0))
	# lanterns + sign at the bridge / entrance
	_object("lantern.png", _cell(20, 14), Vector2(0, 0))
	_object("lantern.png", _cell(24, 17), Vector2(0, 0))
	_object("sign.png", _cell(19, 27), Vector2(0, 0))

## A Y-sorted sprite whose node sits at its FEET (bottom-centre), plus an optional
## base collider (size>0) added to the solids layer.
func _object(tex_name: String, feet: Vector2, collide: Vector2) -> void:
	var tex := PixelArt.sprite(tex_name)
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	spr.position = feet
	_entities.add_child(spr)
	if collide.length() > 0.0:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.position = feet
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = collide
		cs.shape = shape
		cs.position = Vector2(0, -collide.y * 0.5)
		body.add_child(cs)
		_solids.add_child(body)

# --- characters -------------------------------------------------------------

func _spawn_player() -> void:
	_player = PixelPlayer.new()
	_player.name = "Player"
	_player.world = self
	_player.position = _cell(22, 28)
	_entities.add_child(_player)
	_player.set_camera_limits(Rect2(0, 0, COLS * TILE, ROWS * TILE))

func _spawn_npcs() -> void:
	var data := [
		{"name": "ฮารุกิ", "pos": Vector2i(12, 11),
			"lines": ["โอ้ นักเดินทาง! ยินดีต้อนรับสู่หมู่บ้านของเรา",
				"ข้ามสะพานไปจะเจอบ้านของผู้ใหญ่บ้านนะ",
				"ระวังอย่าตกน้ำล่ะ ฮ่าๆ"]},
		{"name": "ยูกิ", "pos": Vector2i(29, 10),
			"lines": ["ดอกซากุระปีนี้สวยจริงๆ เลยเนอะ",
				"ฉันชอบนั่งมองมันริมลำธารตอนเย็น"]},
		{"name": "ตาคาชิ", "pos": Vector2i(20, 6),
			"lines": ["หึ... คนแปลกหน้าอีกแล้วสินะ",
				"อยู่ให้ห่างจากไร่ของข้าก็พอ"]},
	]
	for d in data:
		var npc := PixelNpc.new()
		npc.display_name = d["name"]
		var lines: Array[String] = []
		for s in d["lines"]:
			lines.append(s)
		npc.lines = lines
		npc.world = self
		npc.position = _cell((d["pos"] as Vector2i).x, (d["pos"] as Vector2i).y)
		_entities.add_child(npc)

# --- dialogue flow ----------------------------------------------------------

## Called by the player on interact (when no dialogue is open): talk to the
## nearest villager within reach.
func player_interact(player: PixelPlayer, _facing: Vector2) -> void:
	if _dialogue.is_open():
		return
	var best: PixelNpc = null
	var best_d := 22.0
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as PixelNpc
		var d := player.global_position.distance_to(npc.global_position)
		if d < best_d:
			best_d = d
			best = npc
	if best != null:
		_start_dialogue(player, best)

func _start_dialogue(player: PixelPlayer, npc: PixelNpc) -> void:
	_active_npc = npc
	player.input_locked = true
	player.face_point(npc.global_position)
	npc.talk(player)
	_dialogue.open(npc.display_name, npc.lines)

func _unhandled_input(event: InputEvent) -> void:
	if _dialogue.is_open() and event.is_action_pressed("ui_accept"):
		_dialogue.advance()
		if not _dialogue.is_open():
			_end_dialogue()

func _end_dialogue() -> void:
	if _player != null:
		_player.input_locked = false
	if _active_npc != null:
		_active_npc.end_talk()
	_active_npc = null

# --- touch controls (Android) -----------------------------------------------

var _touch_buttons: Array = []   # [{btn, corner, offset}]

func _build_touch_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Touch"
	layer.layer = 5
	add_child(layer)
	# D-pad (bottom-left) + action A (bottom-right). offset is from the named
	# corner, in screen pixels; re-anchored on resize.
	_add_touch(layer, "ui_up",    "bl", Vector2(78, -150), "▲")
	_add_touch(layer, "ui_down",  "bl", Vector2(78, -70),  "▼")
	_add_touch(layer, "ui_left",  "bl", Vector2(38, -110), "◀")
	_add_touch(layer, "ui_right", "bl", Vector2(118, -110), "▶")
	_add_touch(layer, "ui_accept", "br", Vector2(-96, -110), "A")
	_anchor_all()
	get_viewport().size_changed.connect(_anchor_all)

func _add_touch(layer: CanvasLayer, action: String, corner: String, offset: Vector2, glyph: String) -> void:
	var btn := TouchScreenButton.new()
	btn.action = action
	var shape := CircleShape2D.new()
	shape.radius = 34.0
	btn.shape = shape
	btn.texture_normal = _round_button_texture()
	var lbl := Label.new()
	lbl.text = glyph
	lbl.add_theme_font_size_override("font_size", 30)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.8, 0.85))
	lbl.size = Vector2(68, 68)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	btn.add_child(lbl)
	layer.add_child(btn)
	_touch_buttons.append({"btn": btn, "corner": corner, "offset": offset})

func _anchor_all() -> void:
	var vp := get_viewport().get_visible_rect().size
	for e in _touch_buttons:
		var btn: TouchScreenButton = e["btn"]
		var off: Vector2 = e["offset"]
		var base := Vector2(0, vp.y) if e["corner"] == "bl" else Vector2(vp.x, vp.y)
		btn.position = base + off - Vector2(34, 34)   # texture is 68px, centre it

func _round_button_texture() -> Texture2D:
	var sz := 68
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := sz * 0.5
	for y in sz:
		for x in sz:
			var d := Vector2(x - c, y - c).length()
			if d <= c - 1.0:
				img.set_pixel(x, y, Color(0.88, 0.82, 0.66, 0.30) if d > c - 5.0 else Color(0.10, 0.09, 0.12, 0.34))
	return ImageTexture.create_from_image(img)

