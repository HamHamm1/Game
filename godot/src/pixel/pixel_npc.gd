class_name PixelNpc
extends CharacterBody2D
## M3.0 — a pixel villager: wanders near its home spot, pauses, and stops to talk
## when the player interacts. Lightweight 2D roam (no navmesh): it walks toward a
## random nearby point, re-picks on arrival or when blocked, and never strays past
## its wander radius. Talking stops it and faces the player; it resumes after.

enum State { IDLE, ROAM, TALK }

const SPEED := 34.0

@export var display_name: String = "ชาวบ้าน"
@export var lines: Array[String] = ["สวัสดี", "วันนี้อากาศดีนะ"]
@export var wander_radius: float = 46.0

var world: Node = null
var _state: State = State.IDLE
var _home: Vector2
var _target: Vector2
var _wait: float = 1.5
var _stuck: float = 0.0
var _facing: String = "down"
var _anim: AnimatedSprite2D
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("npc")
	collision_layer = 4
	collision_mask = 1
	_rng.randomize()
	_home = global_position
	_target = _home
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(9, 6)
	cs.shape = shape
	cs.position = Vector2(0, 5)
	add_child(cs)
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = PixelArt.char_frames(PixelArt.DIR + "npc.png")
	_anim.position = Vector2(0, -3)
	_anim.animation = "down"
	add_child(_anim)
	_idle(_rng.randf_range(2.0, 5.0))

func _physics_process(delta: float) -> void:
	match _state:
		State.TALK:
			velocity = Vector2.ZERO
			_pause_anim()
			return
		State.IDLE:
			velocity = Vector2.ZERO
			_pause_anim()
			_wait -= delta
			if _wait <= 0.0:
				_pick_target()
		State.ROAM:
			var to := _target - global_position
			if to.length() < 3.0:
				_idle(_rng.randf_range(2.0, 6.0))
				return
			var dir := to.normalized()
			velocity = dir * SPEED
			var before := global_position
			move_and_slide()
			_face(dir)
			if not _anim.is_playing():
				_anim.play(_facing)
			# stuck against a solid → give up this target
			if global_position.distance_to(before) < 0.3:
				_stuck += delta
				if _stuck > 0.4:
					_idle(_rng.randf_range(1.0, 2.5))
			else:
				_stuck = 0.0

func _pick_target() -> void:
	for _i in 8:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(10.0, wander_radius)
		var p := _home + Vector2(cos(a), sin(a)) * r
		_target = p
		_state = State.ROAM
		_stuck = 0.0
		return

func _idle(secs: float) -> void:
	_state = State.IDLE
	_wait = secs

# --- talking ----------------------------------------------------------------

func talk(player: Node2D) -> void:
	_state = State.TALK
	velocity = Vector2.ZERO
	_face((player.global_position - global_position))
	_pause_anim()

func end_talk() -> void:
	_idle(_rng.randf_range(1.5, 3.0))

func is_talking() -> bool:
	return _state == State.TALK

# --- anim helpers -----------------------------------------------------------

func _face(dir: Vector2) -> void:
	if absf(dir.x) > absf(dir.y):
		_facing = "right" if dir.x > 0.0 else "left"
	else:
		_facing = "down" if dir.y > 0.0 else "up"

func _pause_anim() -> void:
	_anim.animation = _facing
	_anim.pause()
	_anim.frame = 0
