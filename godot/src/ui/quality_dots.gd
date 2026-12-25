class_name QualityDots
extends Control
## A dish's quality, one to five.

var quality: int = 0

func _init(q: int = 0) -> void:
	quality = q
	custom_minimum_size = Vector2(5 * 18, 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	for i in 5:
		draw_circle(Vector2(9 + i * 18, size.y * 0.5), 5.5, UiKit.PINK if i < quality else Color(UiKit.MIST, 0.28))
