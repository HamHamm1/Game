class_name GroundShade
extends RefCounted
## Everything that stands in the village leaves a soft dark patch on the ground around its
## foot, and thick grass colours the soil under it. Collected while the region builds, then
## handed to the terrain shader as one small picture: no cost per frame beyond one read.

const PER_M := 4.0
const WALL := 0.9          # metres the shade reaches out from a house

var _min: Vector2
var _w: int
var _d: int
var _px := PackedByteArray()      # shade, grass, shade, grass ...

func _init(from: Vector2, to: Vector2) -> void:
	_min = from
	_w = int((to.x - from.x) * PER_M)
	_d = int((to.y - from.y) * PER_M)
	_px.resize(_w * _d * 2)

## A box seen from above (unit square -> world XZ), shade fading over `reach` metres.
func box(t: Transform2D, reach: float, dark: float) -> void:
	var size := Vector2(t.x.length(), t.y.length())
	var inv := t.affine_inverse()
	var rect := (t * Rect2(0, 0, 1, 1)).grow(reach)
	_paint(rect, func(p: Vector2) -> float:
		var l := ((inv * p) - Vector2(0.5, 0.5)).abs() * size - size * 0.5
		var out := Vector2(maxf(l.x, 0.0), maxf(l.y, 0.0)).length()
		return dark * pow(maxf(1.0 - out / reach, 0.0), 2.0))

## A round foot: dark in the middle, gone at `r`.
func spot(at: Vector2, r: float, dark: float) -> void:
	_paint(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), func(p: Vector2) -> float:
		var k := maxf(1.0 - p.distance_to(at) / r, 0.0)
		return dark * k * k * (3.0 - 2.0 * k))

func grass(x: float, z: float) -> void:
	var i := (int((z - _min.y) * PER_M) * _w + int((x - _min.x) * PER_M)) * 2 + 1
	if i > 0 and i < _px.size():
		_px[i] = mini(_px[i] + 210, 255)

func shade_at(x: float, z: float) -> float:
	return _px[(int((z - _min.y) * PER_M) * _w + int((x - _min.x) * PER_M)) * 2] / 255.0

func _paint(rect: Rect2, dark: Callable) -> void:
	var i0 := clampi(floori((rect.position.x - _min.x) * PER_M), 0, _w)
	var i1 := clampi(ceili((rect.end.x - _min.x) * PER_M), 0, _w)
	var j0 := clampi(floori((rect.position.y - _min.y) * PER_M), 0, _d)
	var j1 := clampi(ceili((rect.end.y - _min.y) * PER_M), 0, _d)
	for j in range(j0, j1):
		for i in range(i0, i1):
			var v: float = dark.call(_min + Vector2(i + 0.5, j + 0.5) / PER_M)
			var q := (j * _w + i) * 2
			_px[q] = maxi(_px[q], int(v * 255.0))

func hand_to(m: ShaderMaterial) -> void:
	var img := Image.create_from_data(_w, _d, false, Image.FORMAT_RG8, _px)
	# A pass down and up again runs the single dots of grass together.
	img.resize(_w / 2, _d / 2, Image.INTERPOLATE_BILINEAR)
	img.resize(_w, _d, Image.INTERPOLATE_CUBIC)
	m.set_shader_parameter("stood", ImageTexture.create_from_image(img))
	m.set_shader_parameter("stood_area", Vector4(_min.x, _min.y, _w / PER_M, _d / PER_M))
