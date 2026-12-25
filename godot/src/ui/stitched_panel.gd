class_name StitchedPanel
extends PanelContainer
## A piece of indigo cloth with a running stitch along its hem.

const HEM := 8.0
const DASH := 9.0
const GAP := 7.0

var stitch := Color(UiKit.THREAD, 0.34)

func _init(color: Color = UiKit.CLOTH, mx: float = 28.0, my: float = 22.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.box(color, 14, mx, my))

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size).grow(-HEM)
	for horizontal: bool in [true, false]:
		var length := (r.size.x if horizontal else r.size.y) - 10.0
		var n := maxi(int(length / (DASH + GAP)), 1)
		var step := (length + GAP) / n
		for i in n:
			var a := 5.0 + i * step
			for far: bool in [false, true]:
				var from := r.position + (Vector2(a, r.size.y if far else 0.0) if horizontal else Vector2(r.size.x if far else 0.0, a))
				draw_line(from, from + (Vector2(step - GAP, 0) if horizontal else Vector2(0, step - GAP)), stitch, 2.0)
