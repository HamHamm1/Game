class_name WrapLabel
extends Label
## A label that wraps Thai properly. Godot 4.3's own wrapping trims spaces at the line
## ends, and between two Thai words that repeats the last letter on the next line
## ("กินได้ / ด้นาน"). So the breaks are worked out here, without trimming, and written
## into the text. Set `words`, never `text`.

var words: String = "":
	set(value):
		words = value
		_wrap()

func _init() -> void:
	clip_text = true   # the longest line must not hold the box open
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_READY:
		_wrap()

func _wrap() -> void:
	if size.x < 40.0 or not is_inside_tree():
		return
	var wrapped := "\n".join(lines_for(words, get_theme_font("font"), get_theme_font_size("font_size"), size.x))
	if wrapped != text:
		text = wrapped

static func lines_for(from: String, font: Font, font_size: int, width: float) -> PackedStringArray:
	var ts := TextServerManager.get_primary_interface()
	var shaped := ts.create_shaped_text()
	ts.shaped_text_add_string(shaped, from, font.get_rids(), font_size)
	ts.shaped_text_shape(shaped)
	var at := ts.shaped_text_get_line_breaks(shaped, width, 0,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	ts.free_rid(shaped)
	var out := PackedStringArray()
	for i in range(0, at.size(), 2):
		out.append(from.substr(at[i], at[i + 1] - at[i]).strip_edges())
	return out
