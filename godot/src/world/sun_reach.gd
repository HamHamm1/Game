class_name SunReach
extends Node
## How far the sunlight travels between what stops it and each spot of the ground. The edge of
## a real shadow is as sharp as its caster is near, because the sun is not a point; the phone
## renderer draws every edge alike. The ground shader reads this picture and blurs the edge by
## that distance (terrain_splat.gdshader). Every caster counts as its box. Worked out on another
## thread as the sun moves, so a frame only pays for one more read.

const CELL := 0.5          # metres
const FAR := 40.0          # the longest way told apart; stored as its root
const TALLEST_LOW := 0.8   # lower things keep their sharp edge
const WIDEST := 30.0       # wider is the land itself
const TURN := 1.5          # degrees the sun moves before it is worked out again
const LOWEST := 0.10       # sine of the lowest sun reckoned with

var _min: Vector2
var _w: int
var _d: int
var _boxes: Array = []     # [world -> unit box, metres per unit box, lowest corner y, corners]
var _sun: Node3D
var _last := Vector3.ZERO
var _task := -1
var _out := PackedByteArray()
var _stale := true

func setup(sun: Node3D, from: Vector2, to: Vector2) -> void:
	_sun = sun
	_min = from
	_w = ceili((to.x - from.x) / CELL)
	_d = ceili((to.y - from.y) / CELL)

func _ready() -> void:
	WorldEvents.region_loaded.connect(func(_p: String) -> void: _stale = true)
	WorldEvents.building_changed.connect(func() -> void: _stale = true)

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)

func _process(_delta: float) -> void:
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_hand_over()
		return
	if GraphicsManager.preset_name() == "LOW":   # no shadows there
		return
	var to_sun := _sun.global_basis.z
	if not _stale and to_sun.angle_to(_last) < deg_to_rad(TURN):
		return
	if _stale:
		var region := get_tree().get_first_node_in_group(&"stream_region")
		if region == null:
			return
		_boxes = gather(region)
		_stale = false
	_last = to_sun
	_task = WorkerThreadPool.add_task(_work.bind(_boxes, to_sun))

func _work(boxes: Array, to_sun: Vector3) -> void:
	_out = reckon(boxes, to_sun, _min, _w, _d)

func _hand_over() -> void:
	var m := TerrainBuilder.material()
	m.set_shader_parameter("sun_reach", ImageTexture.create_from_image(Image.create_from_data(_w, _d, false, Image.FORMAT_R8, _out)))
	m.set_shader_parameter("reach_area", Vector4(_min.x, _min.y, _w * CELL, _d * CELL))

## The boxes of all that casts a shadow and does not walk about.
static func gather(region: Node) -> Array:
	var out := []
	for mi: MeshInstance3D in region.find_children("*", "MeshInstance3D", true, false):
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or mi.mesh == null or mi.skin != null or not mi.is_visible_in_tree():
			continue
		var b := mi.get_aabb()
		if b.size.x < 0.001 or b.size.y < 0.001 or b.size.z < 0.001:
			continue
		var size := (mi.global_transform * b).size
		if size.y >= TALLEST_LOW and maxf(size.x, size.z) <= WIDEST:
			out.append(box(mi.global_transform * Transform3D(Basis.from_scale(b.size), b.position)))
	return out

## `t` carries the unit box into the world.
static func box(t: Transform3D) -> Array:
	var corners := PackedVector3Array()
	for i in 8:
		corners.append(t * Vector3(i & 1, (i >> 1) & 1, i >> 2))
	return [t.affine_inverse(), t.basis.get_scale(), corners]

static func reckon(boxes: Array, to_sun: Vector3, from: Vector2, w: int, d: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * d)
	if to_sun.y <= 0.0:
		return out
	var dir := Vector3(to_sun.x, maxf(to_sun.y, LOWEST), to_sun.z).normalized()
	var best := PackedFloat32Array()
	best.resize(w * d)
	best.fill(-1.0)
	for b: Array in boxes:
		var inv: Transform3D = b[0]
		var size: Vector3 = b[1]
		var corners: PackedVector3Array = b[2]
		var mid := (corners[0] + corners[7]) * 0.5
		var ground := GroundSampler.height_at(mid.x, mid.z)
		var rect := Rect2()
		for i in 8:
			var c := corners[i]
			var fall := clampf((c.y - ground) / dir.y, 0.0, FAR)
			var p := Vector2(c.x - dir.x * fall, c.z - dir.z * fall)
			rect = Rect2(p, Vector2.ZERO) if i == 0 else rect.expand(p)
		rect = rect.grow(1.0)
		var step := inv.basis * dir
		var i0 := clampi(floori((rect.position.x - from.x) / CELL), 0, w)
		var i1 := clampi(ceili((rect.end.x - from.x) / CELL), 0, w)
		for j in range(clampi(floori((rect.position.y - from.y) / CELL), 0, d), clampi(ceili((rect.end.y - from.y) / CELL), 0, d)):
			for i in range(i0, i1):
				var o := inv * Vector3(from.x + (i + 0.5) * CELL, ground, from.y + (j + 0.5) * CELL)
				var t := _way(o, step, size)
				var q := j * w + i
				if t >= 0.0 and (best[q] < 0.0 or t < best[q]):
					best[q] = t
	for q in best.size():
		out[q] = int(sqrt(clampf(best[q], 0.0, FAR) / FAR) * 255.0)
	return out

## Metres along the ray to the unit box (a little fatter than it is, for the outer half of
## the soft edge), or -1.
static func _way(o: Vector3, step: Vector3, size: Vector3) -> float:
	var near := 0.0
	var out := FAR
	for a in 3:
		var fat := 0.6 / size[a]
		var s: float = step[a]
		if absf(s) < 0.00001:
			if o[a] < -fat or o[a] > 1.0 + fat:
				return -1.0
			continue
		var t0 := (-fat - o[a]) / s
		var t1 := (1.0 + fat - o[a]) / s
		near = maxf(near, minf(t0, t1))
		out = minf(out, maxf(t0, t1))
	return near if near <= out else -1.0
