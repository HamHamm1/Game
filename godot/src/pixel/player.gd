class_name PixelPlayer
extends CharacterBody2D
## M3.0 — top-down pixel player: 4-direction movement + walk animation, a follow
## camera, and interact (talk to the nearest NPC). Movement locks while a dialogue
## is open. Collides with world solids (houses, trees, rocks, water) on layer 1.

const SPEED := 62.0

var world: Node = null            # set by PixelWorld; receives interact requests
var input_locked := false
var _facing := "down"
var _anim: AnimatedSprite2D
var _cam: Camera2D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(9, 6)
	cs.shape = shape
	cs.position = Vector2(0, 5)     # feet box
	add_child(cs)
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = PixelArt.char_frames(PixelArt.DIR + "player.png")
	_anim.position = Vector2(0, -3)
	_anim.animation = "down"
	add_child(_anim)
	_cam = Camera2D.new()
	_cam.zoom = Vector2(3.4, 3.4)
	_cam.position_smoothing_enabled = true
	_cam.position_smoothing_speed = 8.0
	add_child(_cam)

func set_camera_limits(rect: Rect2) -> void:
	_cam.limit_left = int(rect.position.x)
	_cam.limit_top = int(rect.position.y)
	_cam.limit_right = int(rect.end.x)
	_cam.limit_bottom = int(rect.end.y)

func _physics_process(_delta: float) -> void:
	if input_locked:
		velocity = Vector2.ZERO
		_idle()
		return
	var dir := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down"))
	if dir.length() > 1.0:
		dir = dir.normalized()
	velocity = dir * SPEED
	move_and_slide()
	if dir != Vector2.ZERO:
		_face(dir)
		if not _anim.is_playing():
			_anim.play(_facing)
	else:
		_idle()

func _unhandled_input(event: InputEvent) -> void:
	if input_locked:
		return
	if event.is_action_pressed("ui_accept") and world != null and world.has_method("player_interact"):
		world.player_interact(self, _facing_vec())

func _face(dir: Vector2) -> void:
	if absf(dir.x) > absf(dir.y):
		_facing = "right" if dir.x > 0.0 else "left"
	else:
		_facing = "down" if dir.y > 0.0 else "up"

func _idle() -> void:
	_anim.animation = _facing
	_anim.pause()
	_anim.frame = 0

func _facing_vec() -> Vector2:
	match _facing:
		"left": return Vector2.LEFT
		"right": return Vector2.RIGHT
		"up": return Vector2.UP
		_: return Vector2.DOWN

func face_point(world_pos: Vector2) -> void:
	_face((world_pos - global_position))
	_idle()
