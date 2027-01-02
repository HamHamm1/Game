class_name RoomShade
extends RefCounted
## What the furniture does to the light of its room: a dark line where it touches the floor,
## shade under and around it, and a soft shadow away from the window. One small picture seen
## from above, read by floors and walls (room.gdshader); made again when something is moved.

const PER_M := 14.0

var _plan: HousePlan
var _from: Vector2
var _w: int
var _d: int
var _px: PackedByteArray      # r = touching, g = height / 2.55 m, b = away from the window
var _reach: Dictionary = {}   # half-metre cell -> [sum, count] of the daylight on the floor

func _init(plan: HousePlan) -> void:
	_plan = plan
	_from = -plan.size * 0.5
	_w = int(plan.size.x * PER_M)
	_d = int(plan.size.y * PER_M)
	clear()

func clear() -> void:
	_px = PackedByteArray()
	_px.resize(_w * _d * 3)

## Learns from the floors of the model how much daylight lies where.
func learn(mesh: Mesh) -> void:
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var up: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var col: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		for i in col.size():
			if up[i].y > 0.9 and at[i].y < 0.1 and at[i].y > -0.5:
				var k := Vector2i((Vector2(at[i].x, at[i].z) * 2.0).floor())
				var v: Array = _reach.get_or_add(k, [0.0, 0])
				v[0] += col[i].a
				v[1] += 1

func daylight_at(at: Vector2) -> float:
	var sum := 0.0
	var n := 0.0
	var mid := Vector2i((at * 2.0).floor())
	var room := _plan.room_at(at)
	for j in range(-1, 2):
		for i in range(-1, 2):
			var k := mid + Vector2i(i, j)
			var c := (Vector2(k) + Vector2(0.5, 0.5)) * 0.5
			if _reach.has(k) and _plan.room_at(c) == room:
				var w := 1.0 / (0.15 + c.distance_to(at))
				sum += w * float(_reach[k][0]) / float(_reach[k][1])
				n += w
	return sum / n if n > 0.0 else 0.35

## Towards the light: the windows of that room, the near ones most. Length = how clearly.
func light_from(at: Vector2) -> Vector2:
	var v := Vector2.ZERO
	var all := 0.0
	var room := _plan.room_at(at)
	for w in _plan.windows:
		if _plan.room_at(w["at"]) != room:
			continue
		var to: Vector2 = w["at"] - at
		var k: float = w["width"] / maxf(to.length_squared(), 0.3)
		v += to.normalized() * k
		all += k
	return v / all if all > 0.0 else Vector2.ZERO

## Something `tall` metres high standing on the floor; `t` = the unit square -> the plan.
func stand(t: Transform2D, tall: float) -> void:
	var size := Vector2(t.x.length(), t.y.length())
	var half := size * 0.5
	var inv := t.affine_inverse()
	var wide := clampf(tall * 0.6, 0.15, 0.5)
	var mid := t * Vector2(0.5, 0.5)
	var from := light_from(mid)
	var cast := -from * clampf(tall * 1.1, 0.06, 0.85)
	var deep := 0.95 if tall > 0.15 else 0.85
	var high := int(clampf(tall / 2.55, 0.0, 1.0) * 255.0)
	var rect := (t * Rect2(0, 0, 1, 1)).grow(wide)
	rect = rect.merge(Rect2(rect.position + cast, rect.size))
	var i0 := clampi(floori((rect.position.x - _from.x) * PER_M), 0, _w)
	var i1 := clampi(ceili((rect.end.x - _from.x) * PER_M), 0, _w)
	var j0 := clampi(floori((rect.position.y - _from.y) * PER_M), 0, _d)
	var j1 := clampi(ceili((rect.end.y - _from.y) * PER_M), 0, _d)
	var step := inv.basis_xform(cast)
	for j in range(j0, j1):
		for i in range(i0, i1):
			var q := (inv * (_from + Vector2(i + 0.5, j + 0.5) / PER_M)) - Vector2(0.5, 0.5)
			var out := _outside(q, size, half)
			var near := maxf(1.0 - out / wide, 0.0)
			var touch := deep * near * sqrt(near)
			var thrown := 0.0
			for s in 4:
				var k := (s + 1) * 0.25
				var o := _outside(q - step * k, size, half)
				thrown = maxf(thrown, (1.0 - k * 0.55) * maxf(1.0 - o / (0.05 + 0.22 * k), 0.0))
			var p := (j * _w + i) * 3
			if touch * 255.0 > _px[p]:
				_px[p] = int(touch * 255.0)
				_px[p + 1] = high
			_px[p + 2] = maxi(_px[p + 2], int(thrown * from.length() * 255.0))

static func _outside(q: Vector2, size: Vector2, half: Vector2) -> float:
	var x := maxf(absf(q.x) * size.x - half.x, 0.0)
	var y := maxf(absf(q.y) * size.y - half.y, 0.0)
	return sqrt(x * x + y * y)

func hand_to(materials: Array) -> void:
	var tex := ImageTexture.create_from_image(Image.create_from_data(_w, _d, false, Image.FORMAT_RGB8, _px))
	for m: ShaderMaterial in materials:
		m.set_shader_parameter("stood", tex)
		m.set_shader_parameter("stood_area", Vector4(_from.x, _from.y, _w / PER_M, _d / PER_M))
