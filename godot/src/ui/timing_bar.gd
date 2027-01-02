class_name TimingBar
extends Control
## A marker sweeping over a bar with one good spot. Judges a tap, 0..1.

const REACH := 0.30   # this far from the middle of the spot scores 0
const CORE := 0.035   # and this near scores full marks

var target: float = 0.5
var speed: float = 0.8     # bar lengths per second
var ease_by: float = 1.0   # skill: every zone this much wider
var running: bool = false
var _t: float = 0.0

func _init() -> void:
	custom_minimum_size = Vector2(0, 56)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func start(target_at: float, sweep_speed: float, wider: float = 1.0) -> void:
	ease_by = wider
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
	return clampf(1.0 - (absf(marker() - target) / ease_by - CORE) / (REACH - CORE), 0.0, 1.0)

func _process(delta: float) -> void:
	if running:
		_t += delta
		queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2(0, 14), Vector2(size.x, 28))
	draw_style_box(UiKit.box(UiKit.WELL, 14), r)
	for z: Array in [[0.15, UiKit.PLUM], [0.08, UiKit.PINK_DEEP], [CORE, UiKit.PINK]]:
		var a := clampf(target - z[0] * ease_by, 0.0, 1.0) * size.x
		var b := clampf(target + z[0] * ease_by, 0.0, 1.0) * size.x
		draw_style_box(UiKit.box(z[1], 8), Rect2(a, r.position.y, b - a, r.size.y))
	draw_style_box(UiKit.box(UiKit.THREAD, 4), Rect2(marker() * size.x - 5.0, 4.0, 10.0, 48.0))
