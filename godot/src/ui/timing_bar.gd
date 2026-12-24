class_name TimingBar
extends Control
## A marker sweeping over a bar with one good spot. Judges a tap, 0..1.

const REACH := 0.30   # this far from the middle of the spot scores 0

var target: float = 0.5
var speed: float = 0.8     # bar lengths per second
var running: bool = false
var _t: float = 0.0

func _init() -> void:
	custom_minimum_size = Vector2(0, 56)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func start(target_at: float, sweep_speed: float) -> void:
	target = target_at
	speed = sweep_speed
	_t = 0.0
	running = true
	queue_redraw()

func marker() -> float:
	return pingpong(_t * speed, 1.0)

## Stop and score: full marks within a small core, then falling to 0 at REACH.
func stop() -> float:
	running = false
	queue_redraw()
	return clampf(1.0 - (absf(marker() - target) - 0.035) / (REACH - 0.035), 0.0, 1.0)

func _process(delta: float) -> void:
	if running:
		_t += delta
		queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2(0, 14), Vector2(size.x, 28))
	draw_rect(r, Color(0.20, 0.17, 0.15))
	for z: Array in [[0.15, Color(0.55, 0.38, 0.22)], [0.08, Color(0.85, 0.58, 0.28)], [0.035, Color(1.0, 0.86, 0.55)]]:
		var a := clampf(target - z[0], 0.0, 1.0) * size.x
		var b := clampf(target + z[0], 0.0, 1.0) * size.x
		draw_rect(Rect2(a, r.position.y, b - a, r.size.y), z[1])
	draw_rect(Rect2(marker() * size.x - 4.0, 4.0, 8.0, 48.0), Color.WHITE)
