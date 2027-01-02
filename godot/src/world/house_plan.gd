class_name HousePlan
extends RefCounted
## The floor plan of a house (data/village/rooms.json): its rooms, inner walls, openings
## and windows, x to the right and z towards the front door, in metres around the middle.
## tools/furniture/house.py builds the model from the same file.

const FILE := "res://data/village/rooms.json"
const DOOR := 1.6        # width of the front door
const HALF := 0.045      # half an inner wall
const CLEAR := 0.075     # from a wall to what stands or hangs there: posts and rails

static var _plans: Dictionary = {}

var name: String
var size: Vector2
var height: float
var door: float                    # x of the front door
var rooms: Array[Dictionary] = []  # {rect, floor, name, inner: where furniture may be}
var solids: Array[Rect2] = []      # inner walls and posts
var ways: Array[Rect2] = []        # kept free: in front of the door, through the openings
var gaps: Array[Vector2] = []      # middles of the openings
var faces: Array[Dictionary] = []  # where things hang: {room, axis, at, from, to, yaw, cuts}
var windows: Array[Dictionary] = []  # {at, yaw: looking in, width, kind}
var lights: Array[Dictionary] = [] # {at, reach}: daylight, one for each room with a window

static func of(plan_name: String) -> HousePlan:
	if _plans.is_empty():
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		for n: String in all:
			_plans[n] = HousePlan.new(n, all[n])
	return _plans[plan_name]

static func names() -> Array:
	of("home")
	return _plans.keys()

func model() -> String:
	return "res://assets/meshes/home/room_%s.glb" % name

func _init(plan_name: String, d: Dictionary) -> void:
	name = plan_name
	size = Vector2(d["size"][0], d["size"][1])
	height = d["height"]
	door = d["door"]
	var h := size * 0.5
	var cuts := {"left": [], "right": [], "front": [[door - DOOR * 0.5 - 0.1, door + DOOR * 0.5 + 0.1]], "back": []}
	for w: Array in d["windows"]:
		if w[3] != "high":
			cuts[w[0]].append([w[1] - w[2] * 0.5 - 0.05, w[1] + w[2] * 0.5 + 0.05])
	# Every wall as a line: axis 0 runs along x, 1 along z.
	var lines: Array[Dictionary] = [
		{"axis": 0, "at": -h.y, "from": -h.x, "to": h.x, "half": 0.0, "cuts": cuts["back"]},
		{"axis": 0, "at": h.y, "from": -h.x, "to": h.x, "half": 0.0, "cuts": cuts["front"]},
		{"axis": 1, "at": -h.x, "from": -h.y, "to": h.y, "half": 0.0, "cuts": cuts["left"]},
		{"axis": 1, "at": h.x, "from": -h.y, "to": h.y, "half": 0.0, "cuts": cuts["right"]}]
	ways.append(Rect2(door - DOOR * 0.5, h.y - 1.0, DOOR, 1.0))
	for w: Dictionary in d.get("walls", []):
		var axis := 0 if w["from"][1] == w["to"][1] else 1
		var line := {"axis": axis, "at": float(w["from"][1 - axis]), "from": float(w["from"][axis]), "to": float(w["to"][axis]), "half": HALF, "cuts": []}
		var from: float = line["from"]
		var holes: Array = w.get("gaps", []).duplicate()
		holes.sort_custom(func(a, b): return a[0] < b[0])
		for g: Array in holes:
			var half := float(g[1]) * 0.5
			var side := 0.7 if g[2] == "slide" else 0.0   # the panels pushed aside
			solids.append(_strip(axis, line["at"], from, g[0] - half, HALF, HALF))
			ways.append(_strip(axis, line["at"], g[0] - half, g[0] + half, 0.5, 0.5))
			if side > 0.0:
				ways.append(_strip(axis, line["at"], g[0] - half - side, g[0] + half + side, 0.0, 0.17))
			gaps.append(Vector2(g[0], line["at"]) if axis == 0 else Vector2(line["at"], g[0]))
			line["cuts"].append([g[0] - half - side - 0.1, g[0] + half + side + 0.1])
			from = g[0] + half
		solids.append(_strip(axis, line["at"], from, line["to"], HALF, HALF))
		lines.append(line)
	for p: Array in d.get("posts", []):
		solids.append(Rect2(p[0] - 0.11, p[1] - 0.11, 0.22, 0.22))
	for r: Dictionary in d["rooms"]:
		var rect := Rect2(r["rect"][0], r["rect"][1], r["rect"][2] - r["rect"][0], r["rect"][3] - r["rect"][1])
		if r["floor"] == "stone":
			continue   # where shoes come off
		var room := {"rect": rect, "floor": r["floor"], "name": r.get("name", "")}
		var inner := rect
		for side in 4:     # back, front, left, right
			var axis := 0 if side < 2 else 1
			var far := side % 2 == 1
			var at: float = (rect.end if far else rect.position)[1 - axis]
			for l in lines:
				if l["axis"] != axis or not is_equal_approx(l["at"], at):
					continue
				var a := maxf(l["from"], rect.position[axis])
				var b := minf(l["to"], rect.end[axis])
				if b - a < 0.3:
					continue
				var off: float = l["half"] + CLEAR
				inner = inner.grow_individual(-off if side == 2 else 0.0, -off if side == 0 else 0.0,
					-off if side == 3 else 0.0, -off if side == 1 else 0.0)
				faces.append({"room": rooms.size(), "axis": axis, "at": at + (-l["half"] if far else l["half"]), "out": -1.0 if far else 1.0,
					"from": a, "to": b, "yaw": [0.0, PI, PI * 0.5, -PI * 0.5][side], "cuts": l["cuts"]})
		room["inner"] = inner
		rooms.append(room)
	for w: Array in d["windows"]:
		var side: int = ["back", "front", "left", "right"].find(w[0])
		windows.append({"at": [Vector2(w[1], -h.y), Vector2(w[1], h.y), Vector2(-h.x, w[1]), Vector2(h.x, w[1])][side],
			"yaw": [0.0, PI, PI * 0.5, -PI * 0.5][side], "width": float(w[2]), "kind": w[3]})
	var lit := {}
	for w: Array in d["windows"]:
		var at := Vector2(-h.x if w[0] == "left" else h.x, w[1]) if w[0] in ["left", "right"] else Vector2(w[1], -h.y if w[0] == "back" else h.y)
		var i := room_at(at)
		at = at.move_toward((rooms[i]["rect"] as Rect2).get_center(), 0.7)
		var long := (rooms[i]["rect"] as Rect2).size.length()
		if lit.has(i):
			lit[i]["at"] = (lit[i]["at"] + at) * 0.5
		else:
			lit[i] = {"at": at, "reach": clampf(long * 0.95, 3.6, 8.5)}
	lights.assign(lit.values())

static func _strip(axis: int, at: float, from: float, to: float, before: float, after: float) -> Rect2:
	return Rect2(from, at - before, to - from, before + after) if axis == 0 else Rect2(at - before, from, before + after, to - from)

## The room there, or the nearest one.
func room_at(at: Vector2) -> int:
	var best := 0
	var best_d := INF
	for i in rooms.size():
		var r: Rect2 = rooms[i]["rect"]
		var d := at.distance_to(at.clamp(r.position, r.end))
		if d < best_d:
			best_d = d
			best = i
	return best

## Somewhere a body of this radius can be, walls only.
func is_free(at: Vector2, radius: float) -> bool:
	return Rect2(-size * 0.5, size).grow(-radius).has_point(at) and not solids.any(func(s): return s.grow(radius).has_point(at))
