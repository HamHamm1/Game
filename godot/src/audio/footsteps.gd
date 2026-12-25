class_name Footsteps
extends Node
## A step for every stride of the CharacterBody3D it is added to: earth on the
## terrain, wood on anything built. Heard from the body when `positional` (villagers),
## plainly for the player.

@export var positional: bool = false

var _body: CharacterBody3D
var _voice: AudioStreamPlayer3D
var _walked: float = 0.0
var _last: Vector3
var _airborne: bool = false

func _ready() -> void:
	_body = get_parent() as CharacterBody3D
	_last = _body.global_position
	if positional:
		_voice = AudioStreamPlayer3D.new()
		_voice.unit_size = 2.5
		_voice.max_distance = 16.0
		_body.add_child.call_deferred(_voice)

static func stride(speed: float) -> float:
	return 0.5 + 0.23 * speed

func _physics_process(delta: float) -> void:
	var here := _body.global_position
	var moved := Vector2(here.x - _last.x, here.z - _last.z).length()
	_last = here
	if moved > 1.0:   # teleported
		_walked = 0.0
		return
	if not _body.is_on_floor():
		_airborne = true
		return
	if _airborne:
		_airborne = false
		_walked = 0.0
		_step(4.0)
		return
	_walked += moved
	var speed := moved / maxf(delta, 0.0001)
	if speed > 0.3 and _walked >= stride(speed):
		_walked = 0.0
		_step(speed)

func _step(speed: float) -> void:
	var q := PhysicsRayQueryParameters3D.create(_body.global_position + Vector3(0, 0.3, 0),
		_body.global_position - Vector3(0, 0.4, 0))
	q.exclude = [_body.get_rid()]
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(q)
	var earth := hit.is_empty() or String((hit["collider"] as Node).name).begins_with("Terrain")
	var id := "step_dirt" if earth else "step_wood"
	var db := clampf((speed - 4.0) * 1.8, -7.0, 4.0)   # creeping is quiet, running is not
	if _voice == null:
		Sound.play(id, db)
		return
	_voice.stream = Sound.effect(id)
	_voice.volume_db = -5.0
	_voice.pitch_scale = randf_range(0.94, 1.06)
	_voice.play()
