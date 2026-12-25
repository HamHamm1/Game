class_name NpcLife
extends SkeletonModifier3D
## Life for a model that ships only a walk: breathing, shifting weight, looking at
## whoever is near, gestures while speaking, and sitting. It poses the owner's own
## skeleton in code; the model itself is unchanged.
##
## Everything is a turn of a bone in MODEL space (+Z forward, +X the body's left, +Y
## up) on top of its rest pose, so no knowledge of the rig's local axes is needed.

enum Pose { STAND, SIT, GROUND }

## Bone turns in degrees (model-space euler x, y, z), hips offset in model units (cm).
## SIT: on an edge 0.45 m high. GROUND: on the ground, knees up.
const POSES := {
	Pose.STAND: {"hips": Vector3.ZERO},
	Pose.SIT: {"hips": Vector3(0, -35, -44),
		"LeftUpLeg": Vector3(-84, 0, 5), "RightUpLeg": Vector3(-84, 0, -5),
		"LeftLeg": Vector3(0, 0, 3), "RightLeg": Vector3(0, 0, -3),
		"LeftFoot": Vector3.ZERO, "RightFoot": Vector3.ZERO,
		"Spine02": Vector3(4, 0, 0), "Spine01": Vector3(6, 0, 0), "Spine": Vector3(7, 0, 0),
		"LeftArm": Vector3(4, 0, 5), "RightArm": Vector3(-24, 0, -4),
		"LeftForeArm": Vector3(-6, 0, 2), "RightForeArm": Vector3(-54, 0, 8),
		"LeftHand": Vector3(-6, 0, 2), "RightHand": Vector3(-66, 0, 8)},
	Pose.GROUND: {"hips": Vector3(0, -77, -30),
		"LeftUpLeg": Vector3(-153, 0, 7), "RightUpLeg": Vector3(-150, 0, -7),
		"LeftLeg": Vector3(-44, 0, 3), "RightLeg": Vector3(-42, 0, -3),
		"LeftFoot": Vector3(-6, 0, 0), "RightFoot": Vector3(-6, 0, 0),
		"Spine02": Vector3(10, 0, 0), "Spine01": Vector3(14, 0, 0), "Spine": Vector3(18, 0, 0),
		"LeftArm": Vector3(10, 0, 8), "RightArm": Vector3(-42, 0, -2),
		"LeftForeArm": Vector3(4, 0, 6), "RightForeArm": Vector3(-64, 0, 12),
		"LeftHand": Vector3(-20, 0, 6), "RightHand": Vector3(-50, 0, 12)},
}

var pose: Pose = Pose.STAND
var walking: bool = false
var look_at_point: Vector3 = Vector3.INF   # world; INF = nothing to look at

var _t: float = 0.0
var _walk: float = 0.0
var head_at := Vector3.INF   # in the world, in the pose really shown
var _pose_w: float = 0.0
var _shown: Pose = Pose.STAND
var _talk: float = 0.0       # seconds of gesturing left
var _hand: float = 0.0
var _look := Vector2.ZERO    # yaw, pitch
var _names := PackedStringArray()

## Take a pose at once (when nobody saw the sitting down).
func settle(p: Pose) -> void:
	pose = p
	_shown = p
	_pose_w = 0.0 if p == Pose.STAND else 1.0

func is_seated() -> bool:
	return _pose_w > 0.0

func gesture(seconds: float) -> void:
	_talk = seconds

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var delta := get_process_delta_time()
	_t += delta
	if _names.is_empty():
		for i in sk.get_bone_count():
			_names.append(sk.get_bone_name(i))
	_walk = move_toward(_walk, 1.0 if walking else 0.0, delta * 3.5)
	# Change seat only after standing up.
	if _shown != pose and _pose_w <= 0.0:
		_shown = pose
	_pose_w = move_toward(_pose_w, 1.0 if _shown == pose and pose != Pose.STAND and not walking else 0.0, delta * 1.1)
	_talk = maxf(_talk - delta, 0.0)
	_hand = move_toward(_hand, 1.0 if _talk > 0.0 else 0.0, delta * 2.5)
	_turn_head(sk, delta)

	var still := 1.0 - _walk
	var sit := smoothstep(0.0, 1.0, _pose_w)
	var p: Dictionary = POSES[_shown]
	var turns := _breathing()
	var turned: Array[Basis] = []    # each bone's turn, inherited where it has none
	var globals: Array[Basis] = []   # each bone's posed model-space rotation
	for i in sk.get_bone_count():
		var id := _names[i]
		var parent := sk.get_bone_parent(i)
		var up := turned[parent] if parent >= 0 else Basis.IDENTITY
		var own := up
		if p.has(id):   # a seat fixes the bone's direction outright
			own = Basis(up.get_rotation_quaternion().slerp(_basis(p[id]).get_rotation_quaternion(), sit))
		if turns.has(id):
			own = _basis(turns[id]) * own
		turned.append(own)
		var rest_global := sk.get_bone_global_rest(i).basis.orthonormalized()
		var g := own * rest_global
		var local := g if parent < 0 else globals[parent].inverse() * g
		globals.append(g)
		var walk_rot := sk.get_bone_pose_rotation(i)
		sk.set_bone_pose_rotation(i, walk_rot.slerp(local.get_rotation_quaternion(), still)
			if still < 1.0 else local.get_rotation_quaternion())
		if parent < 0:
			var rest := sk.get_bone_rest(i).origin
			var sway := Vector3(sin(_t * 0.55) * 0.9, sin(_t * 1.5) * 0.12, 0.0) * (1.0 - sit)
			var hips: Vector3 = rest + (p["hips"] as Vector3) * sit + sway
			sk.set_bone_pose_position(i, sk.get_bone_pose_position(i).lerp(hips, still))
	# While walking only the head is ours.
	if _walk > 0.0:
		var h := sk.find_bone("Head")
		var g := sk.get_bone_global_pose(sk.get_bone_parent(h)).basis.orthonormalized()
		var want := _basis(Vector3(-_look.y, _look.x, 0) * 0.6) * g * Basis(sk.get_bone_pose_rotation(h))
		sk.set_bone_pose_rotation(h, sk.get_bone_pose_rotation(h).slerp(
			(g.inverse() * want).get_rotation_quaternion(), _walk))
	head_at = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin

func _basis(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * (PI / 180.0))

## Small turns that never stop: breath in the chest, weight from leg to leg, arms
## loose, and hands that move with the words.
func _breathing() -> Dictionary:
	var breath := sin(_t * 1.5)
	var drift := sin(_t * 0.55)
	var a := _hand * (0.55 + 0.45 * sin(_t * 2.3))
	var b := _hand * maxf(0.0, sin(_t * 1.1 + 1.0))
	var stand := 1.0 - smoothstep(0.0, 1.0, _pose_w)
	return {
		"Spine01": Vector3(breath * 0.7, drift * 0.8, -drift * 0.9 * stand),
		"Spine": Vector3(breath * 1.1, 0, 0),
		# The coat is skinned to the right arm: only the left one speaks.
		"LeftArm": Vector3(sin(_t * 0.9) * 1.2 - (a * 16.0 + b * 8.0) * stand, 0, breath * 0.8 + a * 5.0),
		"RightArm": Vector3(sin(_t * 0.9 + 1.3) * 1.2, 0, -breath * 0.8),
		"LeftForeArm": Vector3(-6.0 * stand - (a * 48.0 + b * 16.0) * (0.35 + 0.65 * stand), -a * 12.0, 0),
		"neck": Vector3(-_look.y * 0.4, _look.x * 0.4, 0),
		"Head": Vector3(-_look.y * 0.6 + _hand * sin(_t * 3.1) * 2.5, _look.x * 0.6, drift * 1.2),
	}

## Eyes on `look_at_point` as far as a neck can turn; otherwise an idle look around.
func _turn_head(sk: Skeleton3D, delta: float) -> void:
	var want := Vector2(sin(_t * 0.23) * 14.0 + sin(_t * 0.61) * 7.0, sin(_t * 0.37) * 4.0) * (1.0 - _walk)
	if look_at_point != Vector3.INF and head_at != Vector3.INF:
		var d := sk.global_transform.basis.orthonormalized().inverse() * (look_at_point - head_at)
		var yaw := rad_to_deg(atan2(d.x, d.z))
		if absf(yaw) < 105.0:
			want = Vector2(clampf(yaw, -62.0, 62.0),
				clampf(rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())), -28.0, 24.0))
	_look = _look.lerp(want, 1.0 - exp(-delta * 4.0))
