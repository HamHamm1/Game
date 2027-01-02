class_name StepShade
extends Node3D
## A small dark patch under each foot of a villager: closest when the foot is down, gone as
## it lifts. Lives beside the skeleton, whose origin is on the ground.

const PATCH := Vector2(0.30, 0.48)      # half of it is under the sole
const LIFTED := 0.14       # metres above its standing height where nothing is left

var _sk: Skeleton3D
var _size := 1.0
var _feet: Array = []      # [ankle bone, toe bone, patch, height of the ankle when standing]

func setup(sk: Skeleton3D, size: float) -> void:
	_sk = sk
	_size = size
	for side: String in ["Left", "Right"]:
		var ankle := sk.find_bone(side + "Foot")
		var toe := sk.find_bone(side + "ToeBase")
		if ankle < 0:
			continue
		var patch := SoftShade.under(PATCH * size, 0.85, true)
		patch.top_level = true
		add_child(patch)
		_feet.append([ankle, toe if toe >= 0 else ankle, patch, -1.0])

## Called by NpcLife while the pose of this frame is on the skeleton.
func follow() -> void:
	if not is_visible_in_tree():
		return
	var ground := global_position.y
	for f: Array in _feet:
		var a := _sk.global_transform * _sk.get_bone_global_pose(f[0]).origin
		var b := _sk.global_transform * _sk.get_bone_global_pose(f[1]).origin
		if f[3] < 0.0:
			f[3] = (_sk.global_transform * _sk.get_bone_global_rest(f[0]).origin).y - ground
		var patch: MeshInstance3D = f[2]
		var near := nearness(a.y - ground - f[3])
		patch.visible = near > 0.01
		if not patch.visible:
			continue
		var way := Vector2(b.x - a.x, b.z - a.z)
		var mid := (a + b) * 0.5
		patch.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.y))
			* Basis.from_scale(Vector3(PATCH.x * _size, 1.0, PATCH.y * _size)), Vector3(mid.x, ground + 0.03, mid.z))
		patch.set_instance_shader_parameter("fade", near)

## 1 = standing on it, 0 = lifted away.
static func nearness(lift: float) -> float:
	return 1.0 - smoothstep(0.01, LIFTED, lift)
