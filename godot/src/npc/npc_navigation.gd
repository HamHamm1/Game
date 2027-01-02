class_name NpcNavigation
extends Node3D
## M2.5.1 — reusable village navigation service. Builds ONE NavigationRegion3D for
## the whole safe village area from the existing terrain + collision structure, so
## any number of NPCs can path around it. The walkable surface is a terrain-
## conforming grid navmesh that EXCLUDES: the stream channel, every house
## footprint (so no walkable surface is ever created inside a building — the real
## doorways stay physically reachable by the player, the NPC just isn't routed
## through the sub-body-width gap), the play-area edge, and every solid prop
## (sheds, fences, racks, benches, big rocks, tree trunks, lamp/sign posts). The
## NPC's own physics capsule is the second safety net against clipping geometry.
##
## Configuration is passed in (not hard-coded) so this stays region-agnostic:
##   ground(x,z)->float, stream_dist(x,z)->float, plus the play disc, house pads,
##   solid-prop blocker rects and a set of safe destination anchors.

const CELL := 1.25           # navmesh grid resolution (m)
const EDGE_MARGIN := 1.0     # keep the walkable edge in from the play boundary
const STREAM_MARGIN := 1.2   # keep off the water + wet edge

var _ground: Callable
var _stream_dist: Callable
var _stream_half: float = 2.6
var _center: Vector2 = Vector2.ZERO
var _radius: float = 40.0
var _pads: Array = []         # [{c:Vector2, r:float}] — house no-go discs
var _blockers: Array = []     # [Rect2] — solid-prop XZ footprints
var _anchors: Array = []      # [Vector2] — safe destination seeds
var _region: NavigationRegion3D
var _origin: Vector2
var _cols: int = 0
var _verts := PackedVector3Array()
var _open := PackedByteArray()   # cells free of everything that never moves
var _extra: Array = []

func configure(ground: Callable, stream_dist: Callable, stream_half: float,
		center: Vector2, radius: float, pads: Array, blockers: Array, anchors: Array) -> void:
	_ground = ground
	_stream_dist = stream_dist
	_stream_half = stream_half
	_center = center
	_radius = radius
	_pads = pads
	_blockers = blockers
	_anchors = anchors

## Build the NavigationRegion3D + terrain-conforming grid navmesh (once).
func build() -> void:
	_origin = _center - Vector2(_radius + CELL, _radius + CELL)
	_cols = int(ceil((_radius * 2.0 + CELL * 2.0) / CELL)) + 1
	_verts.resize(_cols * _cols)
	for j in _cols:
		for i in _cols:
			var x := _origin.x + float(i) * CELL
			var z := _origin.y + float(j) * CELL
			_verts[j * _cols + i] = Vector3(x, _ground.call(x, z), z)
	_open.resize(_cols * _cols)
	for j in _cols - 1:
		for i in _cols - 1:
			var c := _cell_middle(j * _cols + i)
			_open[j * _cols + i] = 1 if is_walkable(c.x, c.y) else 0
	_region = NavigationRegion3D.new()
	_region.name = "VillageNav"
	_make_mesh()
	add_child(_region)

func _cell_middle(q: int) -> Vector2:
	return _origin + Vector2(q % _cols + 0.5, floorf(float(q) / _cols) + 0.5) * CELL

## The open cells with these extra obstacles standing.
func _open_with(extra: Array) -> PackedByteArray:
	var out := _open.duplicate()
	for a: Dictionary in extra:
		var middle := (a["to"] as Transform2D).affine_inverse().origin
		var r: float = (a["half"] as Vector2).length()
		var lo := Vector2i(((middle - Vector2(r, r) - _origin) / CELL).floor())
		var hi := Vector2i(((middle + Vector2(r, r) - _origin) / CELL).floor())
		for j in range(maxi(lo.y, 0), mini(hi.y, _cols - 2) + 1):
			for i in range(maxi(lo.x, 0), mini(hi.x, _cols - 2) + 1):
				if PlacedPieces.inside(a, _cell_middle(j * _cols + i)):
					out[j * _cols + i] = 0
	return out

func _make_mesh() -> void:
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.35
	nm.agent_height = 1.6
	nm.cell_size = 0.25
	nm.vertices = _verts
	var open := _open_with(_extra)
	for q in open.size():
		if open[q] == 1:   # CCW from above (up normal)
			nm.add_polygon(PackedInt32Array([q, q + _cols, q + _cols + 1, q + 1]))
	_region.navigation_mesh = nm

## Obstacles that come and go (PlacedPieces.area each).
func set_extra(extra: Array) -> void:
	if extra.is_empty() and _extra.is_empty():
		return
	_extra = extra
	_make_mesh()

## With these obstacles, can a villager still walk between all the `stops` that are
## joined without any?
func still_joined(extra: Array, stops: Array[Vector2]) -> bool:
	var before := _reached(_open, stops[0])
	var after := _reached(_open_with(extra), stops[0])
	return stops.all(func(s: Vector2) -> bool: return not _touches(before, s) or _touches(after, s))

func _cell_of(p: Vector2) -> int:
	var c := Vector2i(((p - _origin) / CELL).floor())
	return c.y * _cols + c.x

func _around(p: Vector2) -> Array:
	var q := _cell_of(p)
	return [q, q - 1, q + 1, q - _cols, q + _cols]

func _touches(reached: PackedByteArray, p: Vector2) -> bool:
	return _around(p).any(func(q: int) -> bool: return reached[q] == 1)

func _reached(open: PackedByteArray, from: Vector2) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(open.size())
	var todo := PackedInt32Array()
	for q: int in _around(from):
		if open[q] == 1:
			seen[q] = 1
			todo.append(q)
			break
	while not todo.is_empty():
		var q := todo[todo.size() - 1]
		todo.remove_at(todo.size() - 1)
		for n: int in [q - 1, q + 1, q - _cols, q + _cols]:
			if n >= 0 and n < open.size() and open[n] == 1 and seen[n] == 0:
				seen[n] = 1
				todo.append(n)
	return seen

## Pure geometric walkability test (also used to pre-filter destinations + tests):
## inside the play disc, clear of the stream, houses and solid props.
func is_walkable(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if p.distance_to(_center) > _radius - EDGE_MARGIN:
		return false
	if _stream_dist.is_valid() and float(_stream_dist.call(x, z)) < _stream_half + STREAM_MARGIN:
		return false
	for pad in _pads:
		if p.distance_to(pad["center"]) < float(pad["radius"]):
			return false
	for b in _blockers:
		if (b as Rect2).has_point(p):
			return false
	for a: Dictionary in _extra:
		if PlacedPieces.inside(a, p):
			return false
	return true

## A grounded, walkable destination near a randomly chosen safe anchor (with
## jitter so routes vary), avoiding a point too close to `last`. Never returns a
## point in water / a house / a blocked area.
func random_destination(rng: RandomNumberGenerator, last: Vector3 = Vector3.INF) -> Vector3:
	for _try in 28:
		var a: Vector2 = _anchors[rng.randi() % _anchors.size()]
		var ang := rng.randf() * TAU
		var off := Vector2(cos(ang), sin(ang)) * rng.randf_range(2.0, 7.5)
		var p := a + off
		if not is_walkable(p.x, p.y):
			continue
		var w := Vector3(p.x, _ground.call(p.x, p.y), p.y)
		if last == Vector3.INF or Vector2(w.x, w.z).distance_to(Vector2(last.x, last.z)) > 4.0:
			return w
	var f: Vector2 = _anchors[0]
	return Vector3(f.x, _ground.call(f.x, f.y), f.y)

## A walkable point to stroll to within `radius` of a place.
func destination_near(rng: RandomNumberGenerator, center: Vector2, radius: float) -> Vector3:
	for _try in 20:
		var p := center + Vector2.from_angle(rng.randf() * TAU) * radius * sqrt(rng.randf())
		if is_walkable(p.x, p.y):
			return Vector3(p.x, _ground.call(p.x, p.y), p.y)
	return Vector3(center.x, _ground.call(center.x, center.y), center.y)

func has_region() -> bool:
	return _region != null and _region.navigation_mesh != null \
		and _region.navigation_mesh.get_polygon_count() > 0
