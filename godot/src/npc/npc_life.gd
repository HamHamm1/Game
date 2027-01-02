class_name NpcLife
extends SkeletonModifier3D
## Everything a villager's body does: walking, sitting down, waving (NpcMotion), and in
## between breathing, shifting weight, looking at whoever is near and gestures while
## speaking. It poses the owner's own skeleton in code; the model itself is unchanged.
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
		"LeftArm": Vector3(-14, 0, 5), "RightArm": Vector3(-24, 0, -4),
		"LeftForeArm": Vector3(-46, 0, -6), "RightForeArm": Vector3(-54, 0, 8),
		"LeftHand": Vector3(-46, 0, -6), "RightHand": Vector3(-66, 0, 8)},
	Pose.GROUND: {"hips": Vector3(0, -77, -30),
		"LeftUpLeg": Vector3(-153, 0, 7), "RightUpLeg": Vector3(-150, 0, -7),
		"LeftLeg": Vector3(-44, 0, 3), "RightLeg": Vector3(-42, 0, -3),
		"LeftFoot": Vector3(-6, 0, 0), "RightFoot": Vector3(-6, 0, 0),
		"Spine02": Vector3(10, 0, 0), "Spine01": Vector3(14, 0, 0), "Spine": Vector3(18, 0, 0),
		"LeftArm": Vector3(10, 0, 8), "RightArm": Vector3(-42, 0, -2),
		"LeftForeArm": Vector3(4, 0, 6), "RightForeArm": Vector3(-64, 0, 12),
		"LeftHand": Vector3(-20, 0, 6), "RightHand": Vector3(-50, 0, 12)},
}

## What the left hand can be busy with (the coat is skinned to the right arm): what it
## holds, and whether the eyes are on it.
const DOES := {
	"cook": {"held": "ladle", "eyes": 20.0},
	"plane": {"held": "plane", "eyes": 24.0},
	"read": {"held": "book", "eyes": 20.0},
	"eat": {"held": "bowl", "eyes": 6.0},
	"drink": {"held": "cup", "eyes": 2.0},
	"weave": {"held": "", "eyes": 18.0},
	"count": {"held": "abacus", "eyes": 20.0},
	"write": {"held": "brush", "eyes": 26.0},
	"play": {"held": "shamisen", "eyes": 8.0},
	"sweep": {"held": "broom", "eyes": 24.0},
}
const PLANE_TIME := 1.6     # seconds for one stroke
const WEAVE_TIME := 2.4     # seconds there and back
const SWEEP_TIME := 1.9

var size: float = 1.0         # of the whole body (NpcPrototype scales the model)
var stoop: float = 0.0        # degrees the back is bent forward; arms and head stay as they were
var steps: StepShade          # the shade under each foot
var does: String = ""
var pose: Pose = Pose.STAND
var walking: bool = false
var pace: float = 1.0         # metres a second, while walking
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
var _busy: float = 0.0       # 0-1: at work
var _doing: String = ""
var _held: Node3D
var _step: float = randf()   # 0-1 through the walk's two steps
var _wave_at: float = INF    # seconds into the wave

## Seconds to sit down on an edge, or to get up from it.
const SIT_TIME := 1.8
const GROUND_TIME := 2.4
## From here on a sitter settles into POSES: hands clear of the coat, or on down to the ground.
const SETTLE := {Pose.STAND: 1.0, Pose.SIT: 0.62, Pose.GROUND: 0.5}

## Take a pose at once (when nobody saw the sitting down).
func settle(p: Pose) -> void:
	pose = p
	_shown = p
	_pose_w = 0.0 if p == Pose.STAND else 1.0

func is_seated() -> bool:
	return _pose_w > 0.0

## Seconds until a seated villager stands.
func rise_time() -> float:
	return _pose_w * (SIT_TIME if _shown == Pose.SIT else GROUND_TIME)

## A short sitter is lifted onto an edge made for grown-ups, feet off the ground.
func seat_lift() -> float:
	return 0.45 * (1.0 - size) * seated_on_edge()

## 0-1: how far down on a bench or the like.
func seated_on_edge() -> float:
	return smoothstep(0.0, 1.0, _pose_w) if _shown == Pose.SIT else 0.0

## Wave, standing or sitting; a walker has other things to do.
func wave() -> void:
	if not walking and _wave_at == INF:
		_wave_at = 0.0

func is_waving() -> bool:
	return _wave_at != INF

## Really at it: seated or standing there with the thing in hand.
func is_at(what: String) -> bool:
	return _doing == what and _busy > 0.6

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
	_pose_w = move_toward(_pose_w, 1.0 if _shown == pose and pose != Pose.STAND and not walking else 0.0, delta / (SIT_TIME if _shown == Pose.SIT else GROUND_TIME))
	_talk = maxf(_talk - delta, 0.0)
	_hand = move_toward(_hand, 1.0 if _talk > 0.0 else 0.0, delta * 2.5)
	_work(delta)
	_turn_head(sk, delta)
	var walk := NpcMotion.get_one("walk")
	var sitting := NpcMotion.get_one("sit")
	var waving := NpcMotion.get_one("wave")
	_step = fposmod(_step + delta * pace / (walk.speed * size * walk.seconds), 1.0) if walking else _step
	var wave_w := 0.0
	if _wave_at != INF:
		_wave_at += delta
		wave_w = smoothstep(0.0, 0.3, _wave_at) * (1.0 - smoothstep(waving.seconds - 0.4, waving.seconds, _wave_at)) * (1.0 - _walk)
		if _wave_at >= waving.seconds:
			_wave_at = INF

	var seated := _shown != Pose.STAND and _pose_w > 0.0
	var sit := smoothstep(SETTLE[_shown], 1.0, _pose_w) if seated else 0.0
	var down := _pose_w if _shown == Pose.SIT else minf(_pose_w / 0.7, 1.0)
	var p: Dictionary = POSES[_shown]
	var turns := _breathing()
	var turned: Array[Basis] = []    # each bone's turn, inherited where it has none
	var globals: Array[Basis] = []   # each bone's posed model-space rotation
	for i in sk.get_bone_count():
		var id := _names[i]
		var parent := sk.get_bone_parent(i)
		var up := turned[parent] if parent >= 0 else Basis.IDENTITY
		var own := up
		if seated and sitting.has(id):
			own = Basis(sitting.turn(id, down))
		if p.has(id):   # a seat fixes the bone's direction outright
			own = Basis(own.get_rotation_quaternion().slerp(_basis(p[id]).get_rotation_quaternion(), sit))
		if turns.has(id):
			own = _basis(turns[id]) * own
		if _busy > 0.0 and WORK_BONES.has(id):
			own = Basis(own.get_rotation_quaternion().slerp((up * _basis(_work_turn(id))).get_rotation_quaternion(), smoothstep(0.0, 1.0, _busy)))
		if wave_w > 0.0 and waving.has(id) and (_pose_w <= 0.0 or id.begins_with("Left")):
			own = Basis(own.get_rotation_quaternion().slerp(waving.turn(id, _wave_at / waving.seconds), wave_w))
		if _walk > 0.0 and walk.has(id):
			var stride := walk.turn(id, _step)
			if id == "Head":
				stride = _basis(Vector3(-_look.y, _look.x, 0) * 0.6).get_rotation_quaternion() * stride
			own = Basis(own.get_rotation_quaternion().slerp(stride, smoothstep(0.0, 1.0, _walk)))
		turned.append(own)
		var rest_global := sk.get_bone_global_rest(i).basis.orthonormalized()
		var g := own * rest_global
		if LEAN.has(id) and stoop > 0.0:
			g = _basis(Vector3(stoop * LEAN[id], 0, 0)) * g
		var local := g if parent < 0 else globals[parent].inverse() * g
		globals.append(g)
		sk.set_bone_pose_rotation(i, local.get_rotation_quaternion())
		if parent < 0:
			var rest := sk.get_bone_rest(i).origin
			var sway := Vector3(sin(_t * 0.55) * 0.9, sin(_t * 1.5) * 0.12, 0.0) * (1.0 - smoothstep(0.0, 1.0, _pose_w))
			var low := sitting.hips(down) if seated else Vector3.ZERO
			var hips := low.lerp(p["hips"], sit) + sway
			sk.set_bone_pose_position(i, rest + hips.lerp(walk.hips(_step), smoothstep(0.0, 1.0, _walk)))
	head_at = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin
	if steps != null:
		steps.follow()
	if _held != null:
		_hold(sk)

## How much of the stoop each part of the back has.
const LEAN := {"Spine02": 0.35, "Spine01": 0.7, "Spine": 1.0}

const WORK_BONES := ["Spine", "LeftArm", "LeftForeArm", "LeftHand"]

## Start and stop: what is in hand comes and goes with the arm.
func _work(delta: float) -> void:
	var on := does != "" and does == _doing and not walking and _talk <= 0.0
	_busy = move_toward(_busy, 1.0 if on else 0.0, delta * 1.6)
	if _busy <= 0.0 and does != _doing:
		_doing = does
		if _held != null:
			_held.queue_free()
			_held = null
		if _doing != "" and DOES[_doing]["held"] != "":
			_held = (load("res://assets/meshes/home/held_%s.glb" % DOES[_doing]["held"]) as PackedScene).instantiate() as Node3D
			_held.top_level = true
			add_child(_held)
	if _held != null:
		_held.visible = _busy > 0.45

## How the arm is turned away from its parent, in model space. At rest it hangs down;
## x < 0 lifts it forward.
func _work_turn(bone: String) -> Vector3:
	var s := sin(_t * 2.6)
	var c := cos(_t * 2.6)
	var bite := maxf(0.0, sin(_t * 0.9)) ** 3.0    # now and then to the mouth
	if bone == "LeftHand":   # the palm up under what lies in it
		return Vector3(0, 75, 0) if _doing in ["read", "eat", "drink", "count"] else Vector3.ZERO
	match _doing:
		"cook": return {"Spine": Vector3(7, 0, 0), "LeftArm": Vector3(-34 + s * 7, 0, 4 + c * 6), "LeftForeArm": Vector3(-42 - s * 7, -14, 0)}.get(bone, Vector3.ZERO)
		"plane":
			var k := sin(_t * TAU / PLANE_TIME)
			return {"Spine": Vector3(33 + k * 5, 0, 0), "LeftArm": Vector3(-52 - k * 14, 0, 0), "LeftForeArm": Vector3(-6 + k * 12, -4, 0)}.get(bone, Vector3.ZERO)
		"weave":   # the shuttle across and back
			var k := sin(_t * TAU / WEAVE_TIME)
			return {"Spine": Vector3(10 + absf(k) * 3, 0, 0), "LeftArm": Vector3(-44, 0, 6 + k * 12), "LeftForeArm": Vector3(-34 - absf(k) * 8, -18 + k * 22, 0)}.get(bone, Vector3.ZERO)
		"read": return {"Spine": Vector3(4, 0, 0), "LeftArm": Vector3(-30 + s * 0.5, 0, 2), "LeftForeArm": Vector3(-62, -22, 0)}.get(bone, Vector3.ZERO)
		"count":   # tilted now and then to clear the beads
			var k := maxf(0.0, sin(_t * 0.7)) ** 12.0
			return {"Spine": Vector3(4, 0, 0), "LeftArm": Vector3(-28 + s * 0.8, 0, 2), "LeftForeArm": Vector3(-60 - k * 14 + sin(_t * 9.0) * 1.2, -24, 0)}.get(bone, Vector3.ZERO)
		"write":   # down the page, then back up for the next line
			var k := fposmod(_t, 4.0) / 4.0
			return {"Spine": Vector3(34, 0, 0), "LeftArm": Vector3(-82 + k * 7 + s * 0.8, 0, 2), "LeftForeArm": Vector3(-16 + k * 6, -20 + sin(_t * 5.0) * 2.5, 0)}.get(bone, Vector3.ZERO)
		"play":   # fingers up and down the neck
			var k := sin(_t * 1.3) * 0.6 + sin(_t * 3.1) * 0.4
			return {"Spine": Vector3(5 + s * 0.8, 0, sin(_t * 1.1) * 1.5), "LeftArm": Vector3(-46 + k * 2.5, 0, 24 + k * 3), "LeftForeArm": Vector3(-96 - k * 4, -6, 0)}.get(bone, Vector3.ZERO)
		"sweep":
			var k := sin(_t * TAU / SWEEP_TIME)
			return {"Spine": Vector3(13, k * 9, 0), "LeftArm": Vector3(-34 + k * 4, 0, 6 + k * 13), "LeftForeArm": Vector3(-30, -12 + k * 12, 0)}.get(bone, Vector3.ZERO)
		"eat", "drink":
			return {"Spine": Vector3(3, 0, 0), "LeftArm": Vector3(-26 - bite * 20, 0, 3), "LeftForeArm": Vector3(-62 - bite * 52, -18 - bite * 12, 0)}.get(bone, Vector3.ZERO)
	return Vector3.ZERO

## Level in the hand whatever the wrist does, turned with the body.
func _hold(sk: Skeleton3D) -> void:
	var hand := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftHand"))
	var elbow := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftForeArm")).origin
	var along := (hand.origin - elbow).normalized()
	var front := sk.global_basis.z.normalized()
	var tip := 0.0                                  # degrees, the top away from them
	var lift := 0.045
	var reach := 0.09
	var side := 0.0                                 # towards their left
	match _doing:
		"read": tip = 30.0                          # the page towards the eyes
		"cook": tip = -30.0; lift = 0.07; reach = 0.13          # down into the pot
		"plane": lift = 0.02; reach = 0.13
		"play": lift = 0.03; reach = 0.06; side = 0.09       # the body of it in the lap
		"sweep": tip = -24.0; lift = 0.0; reach = 0.07
	var right := Vector3.UP.cross(front).normalized()
	var b := Basis(right, Vector3.UP, front).rotated(right, deg_to_rad(tip))
	_held.global_transform = Transform3D(b, hand.origin + (along * reach + Vector3.UP * lift + right * side) * size)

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
	if _busy > 0.5:
		want = Vector2(want.x * 0.35 + 6.0, want.y - float(DOES[_doing]["eyes"]))
	# At work they look up at whoever is near only now and then.
	if look_at_point != Vector3.INF and head_at != Vector3.INF and (_busy <= 0.5 or sin(_t * 0.5) > 0.35):
		var d := sk.global_transform.basis.orthonormalized().inverse() * (look_at_point - head_at)
		var yaw := rad_to_deg(atan2(d.x, d.z))
		if absf(yaw) < 105.0:
			want = Vector2(clampf(yaw, -62.0, 62.0),
				clampf(rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())), -28.0, 24.0))
	_look = _look.lerp(want, 1.0 - exp(-delta * 4.0))
