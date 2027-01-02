class_name NpcMotion
extends RefCounted
## A recorded movement (data/motions.json, baked by tools/motions/bake_motions.py from
## Ajian Motion's MIT-licensed motion data): how far each bone is turned away from its rest
## pose, in model space, and where the hips are. NpcLife puts it on the villagers.

const FILE := "res://data/motions.json"

static var _all: Dictionary = {}

var seconds: float
var speed: float             # of a walk on the spot, metres a second
var _hips := PackedVector3Array()
var _turns: Dictionary = {}  # bone -> Array[Quaternion], one a frame

static func get_one(id: String) -> NpcMotion:
	if _all.is_empty():
		var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		for k: String in file:
			if file[k] is Dictionary:
				_all[k] = NpcMotion.new(file[k])
	return _all[id]

func _init(d: Dictionary) -> void:
	seconds = d["seconds"]
	speed = d.get("speed", 0.0)
	var h: Array = d["hips"]
	for i in range(0, h.size(), 3):
		_hips.append(Vector3(h[i], h[i + 1], h[i + 2]))
	for bone: String in d["turns"]:
		var v: Array = d["turns"][bone]
		var frames: Array[Quaternion] = []
		for i in range(0, v.size(), 4):
			frames.append(Quaternion(v[i], v[i + 1], v[i + 2], v[i + 3]).normalized())
		_turns[bone] = frames

func bones() -> Array:
	return _turns.keys()

func has(bone: String) -> bool:
	return _turns.has(bone)

## `t` runs from 0 to 1.
func turn(bone: String, t: float) -> Quaternion:
	var frames: Array[Quaternion] = _turns[bone]
	var at := clampf(t, 0.0, 1.0) * (frames.size() - 1)
	var i := mini(int(at), frames.size() - 2)
	return frames[i].slerp(frames[i + 1], at - i)

func hips(t: float) -> Vector3:
	var at := clampf(t, 0.0, 1.0) * (_hips.size() - 1)
	var i := mini(int(at), _hips.size() - 2)
	return _hips[i].lerp(_hips[i + 1], at - i)
