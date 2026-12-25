class_name RoomPieces
extends PlacedPieces
## The same as PlacedPieces, inside a house: a flat floor and four walls. Small things
## stand on whatever has a `top`, pictures hang on the walls, mats lie under everything.
## The player's own room shows what Village holds; the others show a fixed list.

const GAP := 0.04     # furniture may touch
const WALL := 0.075   # clear of the posts and rails

var size := Vector2(5.4, 6.2)
var window: float = 1.6
var mine: bool = false
var things: Array = []        # [piece, x, z, yaw degrees] of a house that is not the player's

var _fixed: Dictionary = {}

func _ready() -> void:
	for i in things.size():
		var t: Array = things[i]
		_fixed["f%d" % i] = {"id": t[0], "x": float(t[1]), "z": float(t[2]),
			"yaw": deg_to_rad(float(t[3])), "size": 1.0, "day": 0}
	super()

func entries() -> Dictionary:
	return Village.placed_in(true) if mine else _fixed

func is_players() -> bool:
	return mine

## One thing moved may have been what another stood on: draw the lot again.
func _on_changed(_uid: String) -> void:
	for uid: String in _nodes.keys() + entries().keys():
		_redo(uid)

func _regrow() -> void:
	pass

func _refresh_nav() -> void:
	pass

func put(n: Node3D, p: Dictionary, x: float, z: float, yaw: float) -> void:
	n.position = Vector3(x, _height_for(p, Vector2(x, z)), z)
	n.basis = Basis(Vector3.UP, yaw)

func _give_use(n: Node3D, p: Dictionary, uid: String, e: Dictionary) -> void:
	# What is not the player's can be sat on, and gives light; the rest is left alone.
	if mine or String(p.get("use", "")) in ["rest", "lamp"]:
		super(n, p, uid, e)

func _height_for(p: Dictionary, at: Vector2) -> float:
	if p.has("wall"):
		return float(p["wall"])
	if not bool(p.get("small", false)):
		return 0.018 if not bool(p.get("flat", false)) and _on_mat(at) else 0.0
	return _surface(at)

func _on_mat(at: Vector2) -> bool:
	return entries().values().any(func(e): return bool(Village.piece(e["id"]).get("flat", false)) and inside(_area(e), at))

func _area(e: Dictionary, pad: float = 0.0) -> Dictionary:
	return area(Village.piece(e["id"]), e["x"], e["z"], e["yaw"], e["size"], pad)

## The part of a table that things stand on; `edge` = cloth hanging out around it.
func _top(e: Dictionary) -> Dictionary:
	return _area(e, -float(Village.piece(e["id"]).get("edge", 0.0)) * float(e["size"]))

## Height of the table top (or the like) there, else the floor.
func _surface(at: Vector2) -> float:
	var top := 0.018 if _on_mat(at) else 0.0
	for e: Dictionary in entries().values():
		var p := Village.piece(e["id"])
		if p.has("top") and inside(_top(e), at):
			top = maxf(top, float(p["top"]) * float(e["size"]) + (0.018 if _on_mat(Vector2(e["x"], e["z"])) else 0.0))
	return top

## Where a look lands: on the furniture itself with empty hands or something small to put
## on it, else on the floor. Never outside the walls.
func look_height(at: Vector2, p: Dictionary) -> float:
	if p.is_empty():
		var tall := 0.0
		for e: Dictionary in entries().values():
			var q := Village.piece(e["id"])
			if not q.has("wall") and inside(_area(e), at):
				tall = maxf(tall, _height_for(q, at) + PropKit.height(path_of(q), scale_of(q, e["size"])))
		return tall
	return _surface(at) if bool(p.get("small", false)) else 0.0

func clamp_look(at: Vector2) -> Vector2:
	var h := size * 0.5
	return at.clamp(-h, h)

## Against the nearest wall for what hangs; kept inside the walls for what stands.
func settle(p: Dictionary, at: Vector2, yaw: float, s: float) -> Array:
	var h := size * 0.5
	if bool(p.get("small", false)):   # aimed at a table: onto it, clear of the edge
		for e: Dictionary in entries().values():
			if Village.piece(e["id"]).has("top") and inside(_area(e), at):
				var a := _top(e)
				var spare: Vector2 = a["half"] - _reach(p, yaw - float(e["yaw"]), s) - Vector2(0.01, 0.01)
				spare = spare.max(Vector2.ZERO)
				at = (a["to"] as Transform2D).affine_inverse() * ((a["to"] as Transform2D) * at).clamp(-spare, spare)
				return [at, yaw]
	if not p.has("wall"):
		var r := _reach(p, yaw, s)
		var room := Rect2(-h + r, Vector2(size.x, size.y - Homes.DOMA) - r * 2.0).grow(-WALL)
		return [at.clamp(room.position, room.end), yaw]
	var half := PropKit.footprint(path_of(p), scale_of(p, s)).x * 0.5 + 0.12
	var gaps := [at.y + h.y, at.x + h.x, h.x - at.x]
	var w := gaps.find(gaps.min())
	if w == 0:
		return [Vector2(clampf(at.x, -h.x + half, h.x - half), -h.y + WALL), 0.0]
	return [Vector2((-h.x + WALL) if w == 1 else (h.x - WALL), clampf(at.y, -h.y + half, h.y - half - Homes.DOMA)),
		PI * 0.5 if w == 1 else -PI * 0.5]

## Half the width and depth of a turned piece, along the walls.
func _reach(p: Dictionary, yaw: float, s: float) -> Vector2:
	var f := PropKit.footprint(path_of(p), scale_of(p, s)) * 0.5
	return Vector2(absf(cos(yaw)) * f.x + absf(sin(yaw)) * f.y, absf(sin(yaw)) * f.x + absf(cos(yaw)) * f.y)

func reason(p: Dictionary, x: float, z: float, yaw: float, s: float, skip: String = "") -> String:
	var at := Vector2(x, z)
	if (settle(p, at, yaw, s)[0] as Vector2).distance_to(at) > 0.02:
		return "ตรงนี้วางไม่ได้"
	var mine_ := area(p, x, z, yaw, s, -GAP)
	if p.has("wall") and absf(x) > size.x * 0.5 - 0.2:
		var f := PropKit.footprint(path_of(p), scale_of(p, s)).x * 0.5
		if absf(z + Homes.DOMA * 0.5) < window * 0.5 + f:
			return "ติดหน้าต่าง"
	if bool(p.get("flat", false)):
		return ""
	var small := bool(p.get("small", false))
	for uid: String in entries():
		if uid == skip:
			continue
		var e: Dictionary = entries()[uid]
		var q := Village.piece(e["id"])
		if bool(q.get("flat", false)) or p.has("wall") != q.has("wall") or not _overlap(mine_, _area(e, -GAP)):
			continue
		if small and q.has("top"):
			if not _within(mine_, _top(e)):
				return "วางให้พ้นขอบอีกนิด"
			continue
		if bool(q.get("small", false)) and p.has("top"):   # what stands on another table is not in the way
			if _surface(Vector2(e["x"], e["z"])) > 0.1:
				continue
		return "มีของอยู่แล้ว"
	return ""

func blocks_way(_p: Dictionary, _x: float, _z: float, _yaw: float, _s: float, _skip: String = "") -> bool:
	return false

static func _corners(a: Dictionary) -> Array[Vector2]:
	var back := (a["to"] as Transform2D).affine_inverse()
	var h: Vector2 = a["half"]
	return [back * h, back * Vector2(h.x, -h.y), back * -h, back * Vector2(-h.x, h.y)]

static func _within(a: Dictionary, b: Dictionary) -> bool:
	return _corners(a).all(func(c): return inside(b, c))

## Two turned rectangles share ground: no side of either keeps them apart.
static func _overlap(a: Dictionary, b: Dictionary) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var to: Transform2D = pair[0]["to"]
		var h: Vector2 = pair[0]["half"]
		var pts: Array = _corners(pair[1]).map(func(c): return to * c)
		for axis in 2:
			var v: Array = pts.map(func(c): return c[axis])
			if v.min() >= h[axis] or v.max() <= -h[axis]:
				return false
	return true

## Looking at something: the smallest of what is there.
func piece_at(at: Vector2) -> String:
	var best := ""
	var best_d := INF
	for uid: String in entries():
		var e: Dictionary = entries()[uid]
		var a := _area(e)
		var l := ((a["to"] as Transform2D) * at).abs() - (a["half"] as Vector2)
		var d := Vector2(maxf(l.x, 0.0), maxf(l.y, 0.0)).length()
		if d > (0.45 if Village.piece(e["id"]).has("wall") else 0.25):
			continue
		d += (a["half"] as Vector2).length() * 0.05   # a tie goes to the smaller
		if d < best_d:
			best_d = d
			best = uid
	return best
