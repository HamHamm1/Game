class_name StepDots
extends Control
## Rounds of a timing game: how each one went, and how many are left.

var results: Array[float] = []   # 0..1, played rounds
var rounds: int = 0

func _init() -> void:
	custom_minimum_size = Vector2(150, 24)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func begin(n: int) -> void:
	results.clear()
	rounds = n
	queue_redraw()

func add(score: float) -> void:
	results.append(score)
	queue_redraw()

func _draw() -> void:
	for i in rounds:
		var at := Vector2(size.x - 12 - (rounds - 1 - i) * 30, size.y * 0.5)
		if i < results.size():
			draw_circle(at, 9, UiKit.MOSS if results[i] > 0.6 else (UiKit.PINK if results[i] > 0.2 else UiKit.PLUM))
		else:
			draw_arc(at, 8, 0, TAU, 24, UiKit.THREAD if i == results.size() else UiKit.MIST, 2.0, true)
