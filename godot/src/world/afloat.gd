class_name Afloat
extends Node3D
## What a festival sets on the stream: petals or lanterns (the owner's models) drifting
## under the bridge until people go home. The region gives the stream's centreline.

const SPEED := 0.33
const SPAN := Vector2(9.0, -15.0)     # x where they are put in, and where they are gone

var _line: PackedVector2Array
var _things: Array[Node3D] = []       # lanterns
var _petals: MultiMesh                # petals are drawn in one go
var _size: float = 1.0
var _went: float = 0.0

func setup(line: PackedVector2Array) -> void:
	_line = line

func _process(delta: float) -> void:
	var want: Dictionary = Seasons.season()["festival"].get("afloat", {}) if Seasons.is_glowing() else {}
	if want.is_empty():
		if get_child_count() > 0:
			for c in get_children():
				c.queue_free()
			_things.clear()
			_petals = null
		return
	if _petals == null and _things.is_empty():
		_launch(want)
	_went += delta * SPEED
	for i in _things.size():
		_things[i].transform = _at(i, _things.size())
	if _petals != null:
		for i in _petals.instance_count:
			_petals.set_instance_transform(i, _at(i, _petals.instance_count).scaled_local(Vector3.ONE * _size))

func _launch(want: Dictionary) -> void:
	_went = 0.0
	_size = float(want["size"])
	if want["model"] == "petal":
		_petals = MultiMesh.new()
		_petals.transform_format = MultiMesh.TRANSFORM_3D
		_petals.mesh = Petals.petal_mesh()
		_petals.instance_count = int(want["count"])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = _petals
		var skin := Petals.skin(Color(1.45, 1.25, 1.55))
		skin.emission *= 2.2                # they catch the moon
		mmi.material_override = skin
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(SPAN.y - 2.0, -2.0, 8.0), Vector3(SPAN.x - SPAN.y + 4.0, 4.0, 14.0))
		add_child(mmi)
		return
	for i in int(want["count"]):
		var t := PropKit.make(PropKit.LANTERN, _size)
		var glow := Marker3D.new()    # NightLamps lights the ones nearest the player
		glow.position.y = 0.45
		glow.add_to_group(NightLamps.GROUP)
		t.add_child(glow)
		add_child(t)
		_things.append(t)

## Each keeps its own lane; they are strung out behind each other and come round again.
func _at(i: int, count: int) -> Transform3D:
	var length := SPAN.x - SPAN.y
	var x := SPAN.x - 3.0 - fposmod(_went + 4.0 + i * length * 0.62 / count, length - 3.0)
	var side := sin(i * 2.4) * 0.65 + sin(_went * 0.9 + i) * 0.12
	var turn := Basis.from_euler(Vector3(sin(_went * 2.2 + i) * 0.05, _went * 0.5 + i, cos(_went * 1.9 + i) * 0.05))
	return Transform3D(turn, Vector3(x, TerrainField.WATER_Y + 0.02 + sin(_went * 3.0 + i * 1.7) * 0.012, _z(x) + side))

func _z(x: float) -> float:
	return z_on(_line, x)

## Where the middle of the stream is at `x`.
static func z_on(line: PackedVector2Array, x: float) -> float:
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		if x <= a.x and x >= b.x:
			return lerpf(a.y, b.y, (a.x - x) / maxf(a.x - b.x, 0.001))
	return 13.5
