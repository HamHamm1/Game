class_name StreamFish
extends Node3D
## A few fish holding their place in the stream near the bridge, and the old koi under
## it. Only to look at; what bites is decided by Fishing.

const DIR := "res://assets/meshes/fishing/"
## [model, middle of its beat (x), how far it swims, lane (metres off the middle), size, pace]
const SHOAL := [
	["koi", 1.8, 2.6, 0.35, 1.0, 0.16],
	["ayu", 4.6, 1.8, -0.5, 1.1, 0.31], ["ayu", 5.1, 1.9, -0.25, 1.0, 0.33], ["ayu", 4.2, 1.7, -0.75, 1.15, 0.29],
	["ayu", -6.0, 2.2, 0.2, 1.1, 0.27], ["ayu", -6.6, 2.0, 0.5, 1.0, 0.30],
	["masu", -3.4, 2.8, -0.4, 0.95, 0.21], ["masu", 9.0, 3.0, 0.3, 1.0, 0.19],
]
const DEEP := 0.10

var _line: PackedVector2Array
var _fish: Array[Node3D] = []
var _t: float = 0.0

func setup(line: PackedVector2Array) -> void:
	_line = line

func _ready() -> void:
	for f: Array in SHOAL:
		var n := (load(DIR + String(f[0]) + ".glb") as PackedScene).instantiate() as Node3D
		Sway.dress(DIR + String(f[0]) + ".glb", n)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 30.0
		add_child(n)
		_fish.append(n)
	_process(0.0)

func _process(delta: float) -> void:
	_t += delta
	for i in _fish.size():
		var here := _at(i, _t)
		var ahead := _at(i, _t + 0.25) - here
		if ahead.length_squared() > 0.000001:
			_fish[i].basis = Basis(Vector3.UP, atan2(ahead.x, ahead.z)).scaled(Vector3.ONE * float(SHOAL[i][4]))
		_fish[i].position = here

## Long narrow loops, so they turn round instead of stopping.
func _at(i: int, t: float) -> Vector3:
	var f: Array = SHOAL[i]
	var a := t * float(f[5]) + i * 1.9
	var x := float(f[1]) + sin(a) * float(f[2])
	var z := Afloat.z_on(_line, x) + float(f[3]) + cos(a) * 0.35 + sin(t * 0.7 + i) * 0.05
	return Vector3(x, TerrainField.WATER_Y - DEEP, z)
