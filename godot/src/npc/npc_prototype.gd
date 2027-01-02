class_name NpcPrototype
extends CharacterBody3D
## First high-fidelity NPC — the owner's rigged Meshy villager (`originals/npc/villager_walk.glb`,
## through a copy with repaired bone weights, tools/fix_villager_skin.py, and then
## tools/villagers, which gives everyone eyes of their own). One skinned mesh, 24-bone skeleton; NpcLife
## moves it).
## This node is the NPC BODY + movement: it wraps the model with a capsule
## collider, drives it along a NavigationAgent3D path (grounded on the terrain via
## physics, never floating/sinking), walks and stands, smoothly faces its
## heading or the player, and exposes the state API the roaming brain
## (`NpcRoaming`) and the future schedule / relationship / dialogue systems drive.
## No dialogue logic lives here — TALKING only holds the NPC in place and faces the
## player; DialogueManager runs the words and calls end_talk().
##
## Model is authored feet-at-origin, ~1.7 m, so scale = 1 and the feet sit on the
## ground when the node is placed at the terrain height.

const MODEL := "res://assets/npc/villager_haruki.glb"

signal talked(npc: NpcPrototype)          # a player interaction began (future: open dialogue)
signal talk_started(npc: NpcPrototype)    # entered TALKING (brain pauses roaming)
signal talk_ended(npc: NpcPrototype)      # left TALKING (brain resumes roaming)
signal reached_destination(npc: NpcPrototype)

## Active states + reserved future states (WORKING…SPECIAL_EVENT are not
## implemented yet — the machine is structured so they can be added later).
enum State { IDLE, ROAMING, RESTING, TALKING, WORKING, EATING, SHOPPING, GOING_HOME, SLEEPING, SPECIAL_EVENT }

@export var display_name: String = "Villager"
## The body: any GLB with the same 24-bone skeleton.
@export_file("*.glb") var model: String = MODEL
## Conversation in data/dialogue/<id>.json ("" = nothing to say yet).
@export var dialogue_id: String = ""
@export var interact_verb: String = "TALK"
@export var walk_speed: float = 1.35
## Beside a grown-up of 1.7 m, and how far the back is bent (degrees).
@export var size: float = 1.0
@export var stoop: float = 0.0
## How the eyes are drawn (eyes.gdshaderinc): `tone`, `shape`, `age`.
var eyes: Dictionary = {}
## Visual-model forward correction, applied to the ModelRoot container (NOT to the
## navigation/character yaw). The imported GLB's front was verified (offscreen
## render) to face +Z — the same forward the movement yaw uses — so the correction
## is 0°. If a future model faced -Z you'd set 180 here and nothing else changes.
@export var model_yaw_deg: float = 0.0
## Auto-end a conversation after this many seconds when NO dialogue system is
## driving it (0 = never auto-end; a future dialogue system calls end_talk()).
@export var talk_hold_seconds: float = 6.0
## Future schedule — [{time, pos, action}]. Stub, unused for now.
@export var schedule: Array = []
## Future relationship model. Stub, unused for now.
var relationship: Dictionary = {"affinity": 0, "met": false}

const GRAVITY := 18.0
const TURN_RATE := 6.5
const SLOW_RADIUS := 2.2      # start easing speed within this distance of the target

var _model_root: Node3D
var _model: Node3D
var _skeleton: Skeleton3D
var life: NpcLife            # breathing, looking, sitting (null without a skeleton)
var _agent: NavigationAgent3D
var _state: State = State.IDLE
var _face_target: Vector3 = Vector3.INF
var _desired_yaw: float = 0.0
var _talk_timer: float = 0.0
var _voice: AudioStreamPlayer3D
var _tune: AudioStreamPlayer3D          # what they play while they `play`
## Someone else to look at for now (Chatter); INF = the player when near.
var attention: Vector3 = Vector3.INF
## Where the feet go when sitting down, if the seat itself keeps the body off; INF = here.
var perch: Vector3 = Vector3.INF
var _straight: Vector3 = Vector3.INF   # set while walking a straight line, off the navmesh

func _ready() -> void:
	var steps := Footsteps.new()
	steps.positional = true
	add_child(steps)
	_build_model()
	_build_agent()
	_build_collision()
	_build_interaction()
	# Villagers pass each other: two capsules stuck in one doorway help nobody.
	for other: Node in get_tree().get_nodes_in_group(Villagers.GROUP):
		add_collision_exception_with(other)
		(other as NpcPrototype).add_collision_exception_with(self)
	add_to_group(Villagers.GROUP)
	_desired_yaw = rotation.y

# --- construction -----------------------------------------------------------

func _build_model() -> void:
	var packed := load(model) as PackedScene
	if packed == null:
		push_error("NpcPrototype: could not load %s" % model)
		return
	# CharacterBody3D → ModelRoot (holds the forward correction) → GLB. The GLB is
	# used unmodified; only this container carries the yaw correction, so the
	# navigation/character forward stays a clean +Z.
	_model_root = Node3D.new()
	_model_root.name = "ModelRoot"
	_model_root.rotation.y = deg_to_rad(model_yaw_deg)
	_model_root.scale = Vector3.ONE * size
	add_child(_model_root)
	_model = packed.instantiate() as Node3D
	_model_root.add_child(_model)
	_skeleton = _find_type(_model, "Skeleton3D") as Skeleton3D
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, _lit(mi.get_active_material(i), eyes))
	# Wide and faint under the body; what ties them to the ground is under each foot (StepShade).
	var shade := SoftShade.under(Vector2(0.95, 0.95) * size, 0.45, true)
	shade.position.y = 0.025
	_model_root.add_child(shade)
	var own := _find_type(_model, "AnimationPlayer")
	if own != null:   # the walk it came with is not used
		own.free()
	if _skeleton != null:
		life = NpcLife.new()
		life.name = "NpcLife"
		life.size = size
		life.stoop = stoop
		_skeleton.add_child(life)
		life.steps = StepShade.new()
		life.steps.name = "StepShade"
		life.steps.setup(_skeleton, size)
		_model_root.add_child(life.steps)

static var _skins: Dictionary = {}

## Cloth and skin in the light: soft where it turns away, a thin bright edge against it.
static func _lit(m: Material, eyes: Dictionary) -> Material:
	if not m is StandardMaterial3D:
		return m
	if not _skins.has(m):
		var s := ShaderMaterial.new()
		s.shader = load("res://src/world/shaders/person.gdshader")
		s.set_shader_parameter("look", (m as StandardMaterial3D).albedo_texture)
		s.set_shader_parameter("open_sky", ShadeMaps.of_body(m))      # folds, sleeves, under the chin
		if not eyes.is_empty():
			var t: Array = eyes["tone"]
			var e: Array = eyes["shape"]
			s.set_shader_parameter("eye_tone", Vector3(t[0], t[1], t[2]))
			s.set_shader_parameter("eye_shape", Vector4(e[0], e[1], e[2], e[3]))
			s.set_shader_parameter("eye_age", float(eyes["age"]))
		_skins[m] = s
	return _skins[m]

func _build_agent() -> void:
	_agent = NavigationAgent3D.new()
	_agent.name = "NavAgent"
	_agent.path_desired_distance = 0.5
	_agent.target_desired_distance = 0.7
	_agent.path_max_distance = 3.0
	_agent.avoidance_enabled = false
	add_child(_agent)

## Simple upright capsule (feet at local y=0) — the render mesh is NEVER a
## collider. This is also the physics safety net that stops the NPC clipping into
## any wall/rock even if navigation ever routed too close.
func _build_collision() -> void:
	var cs := CollisionShape3D.new()
	cs.name = "BodyCollision"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28 * size
	cap.height = 1.6 * size
	cs.shape = cap
	cs.position = Vector3(0.0, 0.8 * size, 0.0)
	add_child(cs)

func _build_interaction() -> void:
	var it := NpcInteractable.new()
	it.name = "NpcInteractable"
	it.npc = self
	add_child(it)

## Name, body and ways from data/villagers.json. Before it enters the tree.
func become(v: Dictionary) -> void:
	display_name = v["name"]
	dialogue_id = v["id"]
	model = v.get("model", MODEL)
	walk_speed = float(v["speed"])
	size = float(v.get("size", 1.0))
	stoop = float(v.get("stoop", 0.0))
	eyes = v.get("eyes", {})

# --- public API (roaming brain + future systems drive these) ----------------

## Honest capability check: a skeleton that every recorded movement fits.
func has_animation() -> bool:
	return _skeleton != null and ["walk", "sit", "wave"].all(func(id): return NpcMotion.get_one(id).bones().all(
		func(bone): return _skeleton.find_bone(bone) >= 0))

func set_agent_navigation_map(map: RID) -> void:
	if _agent != null:
		_agent.set_navigation_map(map)

func state() -> State:
	return _state

func is_busy_talking() -> bool:
	return _state == State.TALKING

## Walk to a world destination (enters ROAMING). Ignored while TALKING so the NPC
## can never wander off mid-conversation.
func go_to(dest: Vector3) -> void:
	if _state == State.TALKING or _agent == null:
		return
	_straight = Vector3.INF
	_agent.target_position = dest
	_state = State.ROAMING

## Walk a short, known-clear line (up the porch steps) without the navmesh.
func go_straight(dest: Vector3) -> void:
	if _state == State.TALKING:
		return
	_straight = dest
	_state = State.ROAMING

## Indoors: not seen, not in the way, not to be talked to.
func set_away(away: bool) -> void:
	if away == is_away():
		return
	visible = not away
	(get_node("BodyCollision") as CollisionShape3D).set_deferred("disabled", away)
	halt(false)
	if away:
		_state = State.SLEEPING

## Sit or stand; `now` skips the movement.
func take_pose(p: NpcLife.Pose, now: bool = false) -> void:
	if life == null:
		return
	if now:
		life.settle(p)
	else:
		life.pose = p

## Where to look to meet their eyes.
func head_point() -> Vector3:
	return life.head_at if life != null and life.head_at != Vector3.INF else global_position + Vector3.UP * 1.55 * size

func is_seated() -> bool:
	return life != null and life.is_seated()

## A line was spoken: let the hands and head go with it.
func speak(line: String) -> void:
	if life != null:
		life.gesture(clampf(line.length() * 0.045, 0.8, 3.0))

## A sound from where they are.
func sound(id: String, extra_db: float = 0.0) -> void:
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.unit_size = 4.0
		_voice.position.y = 1.0
		add_child(_voice)
	_voice.stream = Sound.effect(id)
	_voice.volume_db = float(Sound.EFFECTS[id][1]) + extra_db
	_voice.pitch_scale = randf_range(0.92, 1.08)
	_voice.play()

## Music for as long as they are really playing; it goes on from where it stopped. An
## evening with everybody there asks for the livelier tune.
func _make_music() -> void:
	var on := life != null and not is_away() and life.is_at("play")
	if _tune == null:
		if not on:
			return
		_tune = AudioStreamPlayer3D.new()
		_tune.volume_db = -9.0
		_tune.unit_size = 5.0
		_tune.max_distance = 40.0
		_tune.position.y = 0.8
		add_child(_tune)
	_tune.stream_paused = not on
	if not on:
		return
	var id := "shamisen_lively" if Hall.state() == "eaten" or Seasons.is_glowing() else "shamisen"
	if not _tune.playing or not _tune.stream.resource_path.ends_with("/%s.ogg" % id):
		_tune.stream = Sound.loop(id)
		_tune.play()

func wave() -> void:
	if life != null:
		life.wave()

func is_away() -> bool:
	return _state == State.SLEEPING

## Stop cleanly where it stands (IDLE/RESTING). `rest` marks a longer pause.
func halt(rest: bool = false) -> void:
	if _agent != null:
		_agent.target_position = global_position
	velocity.x = 0.0
	velocity.z = 0.0
	_state = State.RESTING if rest else State.IDLE

## Begin a conversation: stop, cancel roaming, hold in place, face the player.
func begin_talk(player_pos: Vector3) -> void:
	if _agent != null:
		_agent.target_position = global_position
	velocity.x = 0.0
	velocity.z = 0.0
	_state = State.TALKING
	_talk_timer = talk_hold_seconds
	relationship["met"] = true
	look_at_player(player_pos)
	talk_started.emit(self)
	talked.emit(self)

## Stay in the conversation until end_talk(), however long the player reads.
func hold_talk() -> void:
	_talk_timer = INF

## End the conversation → IDLE (the brain waits briefly then resumes roaming).
func end_talk() -> void:
	if _state != State.TALKING:
		return
	_state = State.IDLE
	_talk_timer = 0.0
	talk_ended.emit(self)

## Yaw that makes the body's forward (+Z) — and thus the model's visible front —
## point along `dir` (XZ). No offset: the model faces +Z, the same as the body.
func heading_yaw(dir: Vector3) -> float:
	return atan2(dir.x, dir.z)

## World-space horizontal direction the VISIBLE model faces (body forward through
## the ModelRoot correction). Used to verify front == movement/look direction.
func model_forward() -> Vector3:
	var b := global_transform.basis
	if _model_root != null:
		b = b * _model_root.transform.basis
	var f := b * Vector3(0.0, 0.0, 1.0)
	return Vector3(f.x, 0.0, f.z).normalized()

## Face a world position (yaw only, smoothed). clear_look() releases it.
func look_at_player(world_pos: Vector3) -> void:
	_face_target = world_pos

func face_now(at: Vector2) -> void:
	_desired_yaw = heading_yaw(Vector3(at.x - global_position.x, 0.0, at.y - global_position.z))
	rotation.y = _desired_yaw

func clear_look() -> void:
	_face_target = Vector3.INF

# --- per-frame movement -----------------------------------------------------

func _physics_process(delta: float) -> void:
	_make_music()
	if is_away():
		return
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta

	var moving := false
	if _state == State.ROAMING and _straight != Vector3.INF:
		var line := _straight - global_position
		line.y = 0.0
		if line.length() < 0.15:
			_arrive()
		else:
			var way := line.normalized()
			velocity.x = way.x * walk_speed * 0.8
			velocity.z = way.z * walk_speed * 0.8
			_desired_yaw = heading_yaw(way)
			moving = true
	elif _state == State.ROAMING and _agent != null:
		if _agent.is_navigation_finished():
			_arrive()
		else:
			var next := _agent.get_next_path_position()
			var to := next - global_position
			to.y = 0.0
			if to.length() > 0.01:
				var tgt := _agent.target_position
				var remain := Vector2(global_position.x - tgt.x, global_position.z - tgt.z).length()
				var spd := walk_speed * clampf(remain / SLOW_RADIUS, 0.3, 1.0)
				var dir := to.normalized()
				velocity.x = dir.x * spd
				velocity.z = dir.z * spd
				_desired_yaw = heading_yaw(dir)
				moving = true
	if not moving:
		velocity.x = 0.0
		velocity.z = 0.0

	move_and_slide()

	# Eyes follow the player when close; seated, only the head turns.
	if life != null:
		var who := get_tree().get_first_node_in_group(&"player") as Node3D
		life.look_at_point = who.global_position + Vector3(0, 1.55, 0) if who != null \
			and who.global_position.distance_to(global_position) < 5.0 else Vector3.INF
		if attention != Vector3.INF:
			life.look_at_point = attention

	# Facing: heading while walking, otherwise the look target (talk / rest turn).
	if not moving and _face_target != Vector3.INF and not (is_seated() and _state == State.TALKING):
		var f := _face_target - global_position
		f.y = 0.0
		if f.length_squared() > 0.0025:
			_desired_yaw = heading_yaw(f)
	rotation.y = lerp_angle(rotation.y, _desired_yaw, clampf(delta * TURN_RATE, 0.0, 1.0))

	if life != null:
		life.walking = moving
		life.pace = Vector2(velocity.x, velocity.z).length()
		var down := life.seated_on_edge()
		var slide := global_basis.inverse() * (perch - global_position) if perch != Vector3.INF and down > 0.0 else Vector3.ZERO
		_model_root.position = Vector3(slide.x, 0.0, slide.z) * down + Vector3.UP * life.seat_lift()

	# Auto-end a held conversation when no dialogue system is driving it.
	if _state == State.TALKING and talk_hold_seconds > 0.0:
		_talk_timer -= delta
		if _talk_timer <= 0.0:
			end_talk()

func _arrive() -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if _state == State.ROAMING:
		_state = State.IDLE
		reached_destination.emit(self)

# --- helpers ----------------------------------------------------------------

func _find_type(n: Node, type_name: String) -> Node:
	if n.is_class(type_name):
		return n
	for c in n.get_children():
		var r := _find_type(c, type_name)
		if r != null:
			return r
	return null
