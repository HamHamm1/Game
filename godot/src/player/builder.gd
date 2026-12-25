class_name Builder
extends Node3D
## Build mode: the player walks about freely while a ghost of the piece in hand stands
## where they look. With empty hands, the placed piece they look at can be moved or taken
## back. Feeds on GameInput like everything else; Village and PlacedPieces hold the rules.

const REACH := 9.0
const TURN := PI / 12.0

var player: Player

var active: bool = false
var piece_id: String = ""      # in hand, "" = empty hands
var problem: String = ""       # why it does not fit here
var target: String = ""        # with empty hands: the placed piece looked at

var _moving: String = ""       # uid of a placed piece being moved
var _yaw: float = 0.0
var _size: float = 1.0
var _at := Vector2.ZERO
var _ghost: Node3D
var _tint := StandardMaterial3D.new()
var _glow := StandardMaterial3D.new()
var _lit: Node3D

func _ready() -> void:
	for m: StandardMaterial3D in [_tint, _glow]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.albedo_color = Color(UiKit.PINK, 0.35)
	WorldEvents.game_loaded.connect(stop)
	WorldEvents.location_entered.connect(func(_p): stop())
	WorldEvents.location_exited.connect(stop)

func _pieces() -> PlacedPieces:
	return PlacedPieces.current(get_tree())

## The player, as the pieces count: from the middle of the room, or of the village.
func _player_at() -> Vector2:
	var p := player.global_position - _pieces().global_position
	return Vector2(p.x, p.z)

## Take a piece in hand ("" = empty hands, to move and take back).
func start(id: String) -> void:
	_drop_hand()
	active = true
	piece_id = id
	_size = 1.0
	if id != "":
		# Facing the player to begin with.
		_yaw = snappedf(player.camera_rig.rotation.y, TURN)
		_make_ghost()
	player.interaction.pause(true)
	WorldEvents.building_changed.emit()

func stop() -> void:
	if not active:
		return
	_drop_hand()
	active = false
	player.interaction.pause(false)
	WorldEvents.building_changed.emit()

func _drop_hand() -> void:
	if _moving != "" and _pieces() != null and _pieces().node_of(_moving) != null:
		_pieces().node_of(_moving).visible = true
	_moving = ""
	piece_id = ""
	problem = ""
	_light("")
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null

func _make_ghost() -> void:
	if _ghost != null:
		_ghost.queue_free()
	_ghost = PlacedPieces.build(Village.piece(piece_id), _size, false)
	for mi: MeshInstance3D in _ghost.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = _tint
	add_child(_ghost)

func _process(_delta: float) -> void:
	if not active or GameInput.is_panel_open() or _pieces() == null:
		return
	if GameInput.consume_action("done"):
		stop()
		return
	if piece_id == "":
		_empty_hands()
	else:
		_piece_in_hand()

func _empty_hands() -> void:
	var now := _pieces().piece_at(_look_at())
	if now != target:
		_light(now)
		WorldEvents.building_changed.emit()
	if target == "":
		GameInput.consume_action("interact")
		return
	if GameInput.consume_action("lift"):
		Sound.play("pickup")
		var uid := target
		_light("")
		Village.lift(uid, player.inventory)
		WorldEvents.building_changed.emit()
	elif GameInput.consume_action("interact"):
		var uid := target
		var e: Dictionary = Village.placed()[uid]
		_light("")
		piece_id = e["id"]
		_moving = uid
		_yaw = e["yaw"]
		_size = e["size"]
		_pieces().node_of(uid).visible = false
		_make_ghost()
		WorldEvents.building_changed.emit()

func _piece_in_hand() -> void:
	if GameInput.consume_action("turn"):
		_yaw = wrapf(_yaw + TURN, -PI, PI)
	for step: Array in [["bigger", 0.1], ["smaller", -0.1]]:
		if GameInput.consume_action(step[0]):
			_size = clampf(_size + step[1], Village.SIZE_MIN, Village.SIZE_MAX)
			_make_ghost()
	var p := Village.piece(piece_id)
	_at = _look_at()
	var yaw := _yaw
	if bool(p.get("snap", false)):
		_at = _joined(p, _at)
	var fit := _pieces().settle(p, _at, yaw, _size)
	_at = fit[0]
	yaw = fit[1]
	_pieces().put(_ghost, p, _at.x, _at.y, yaw)
	_ghost.position += _pieces().global_position
	var was := problem
	problem = _pieces().reason(p, _at.x, _at.y, yaw, _size, _moving)
	if problem == "" and _moving == "":
		problem = Village.refusal(piece_id)
	if problem == "" and String(p.get("collide", "")) != "" and PlacedPieces.inside(
			PlacedPieces.area(p, _at.x, _at.y, yaw, _size, 0.45), _player_at()):
		problem = "ถอยออกมาอีกนิด"
	_tint.albedo_color = Color(UiKit.MOSS, 0.30) if problem == "" else Color(0.9, 0.25, 0.25, 0.45)
	if problem != was:
		WorldEvents.building_changed.emit()
	if GameInput.consume_action("interact"):
		_put_down(p, yaw)

func _put_down(p: Dictionary, yaw: float) -> void:
	if problem == "" and _pieces().blocks_way(p, _at.x, _at.y, yaw, _size, _moving):
		WorldEvents.notice_posted.emit("วางตรงนี้แล้วชาวบ้านจะเดินผ่านไม่ได้")
		return
	if problem != "":
		WorldEvents.notice_posted.emit(problem)
		return
	Sound.play("pickup")
	if _moving != "":
		var uid := _moving
		_moving = ""
		Village.move(uid, _at.x, _at.y, yaw, _size)
		start("")
		return
	Village.place(piece_id, _at.x, _at.y, yaw, _size)
	WorldEvents.building_changed.emit()

## The end of a neighbouring panel, if this one is close to joining it.
func _joined(p: Dictionary, at: Vector2) -> Vector2:
	var half := PropKit.footprint(PlacedPieces.path_of(p), PlacedPieces.scale_of(p, _size)).x * 0.5
	var along := Vector2(cos(_yaw), -sin(_yaw)) * half
	var best := at
	var best_d := 0.8
	for uid: String in _pieces().entries():
		var e: Dictionary = Village.placed()[uid]
		if uid == _moving or e["id"] != piece_id:
			continue
		var other := PropKit.footprint(PlacedPieces.path_of(p), PlacedPieces.scale_of(p, e["size"])).x * 0.5
		for end: float in [-other, other]:
			var post := Vector2(e["x"], e["z"]) + Vector2(cos(e["yaw"]), -sin(e["yaw"])) * end
			for c: Vector2 in [post + along, post - along]:
				# Not back on top of the neighbour itself.
				if c.distance_to(at) < best_d and c.distance_to(Vector2(e["x"], e["z"])) > half * 0.8:
					best_d = c.distance_to(at)
					best = c
	return best

## Where the player looks, on the ground, at most REACH away.
func _look_at() -> Vector2:
	var cam := player.camera_rig.camera
	var from := cam.global_position - _pieces().global_position
	var dir := -cam.global_basis.z
	var held := Village.piece(piece_id)
	var d := 1.0
	while d < REACH:
		var q := from + dir * d
		var at := Vector2(q.x, q.z)
		if at != _pieces().clamp_look(at):   # a wall
			return _pieces().clamp_look(at)
		if q.y <= _pieces().look_height(at, held):
			return at
		d += 0.2 if held.is_empty() or not held.has("room") else 0.1
	var flat := Vector2(dir.x, dir.z).normalized() * (REACH - 3.0)
	return _pieces().clamp_look(Vector2(from.x, from.z) + flat)

func _light(uid: String) -> void:
	if is_instance_valid(_lit):
		for mi: MeshInstance3D in _lit.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = null
	target = uid
	_lit = _pieces().node_of(uid) if uid != "" else null
	if _lit != null:
		for mi: MeshInstance3D in _lit.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = _glow
