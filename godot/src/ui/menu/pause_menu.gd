class_name PauseMenu
extends CanvasLayer
## Pause + settings menu (MOBILE_FIRST.md §5/§23, MOBILE_ART_DIRECTION.md
## §51). Opens on the abstract "pause" action (Esc, or the mobile menu
## button). Pauses the tree while open; runs with PROCESS_MODE_ALWAYS so it
## keeps working while paused. Settings changes commit + persist immediately.
##
## Layout is scroll-safe for small phone screens: the settings live in a
## vertical ScrollContainer (touch-drag scrollable), while Resume/Quit stay
## in a fixed column that is always visible. Everything is inset to the device
## safe area. Labels ignore touches so a finger-drag over them scrolls;
## sliders/dropdowns/buttons keep consuming their own touches, so adjusting a
## slider never scrolls the menu.

const PRESET_LABELS := {"LOW": "ต่ำ (ลื่นที่สุด)", "MEDIUM": "กลาง", "HIGH": "สูง", "ULTRA": "สูงสุด"}

var _open: bool = false
var _dim: ColorRect
var _root: MarginContainer
var _preset_option: OptionButton
var _where: WrapLabel

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_set_open(false)

func _process(_delta: float) -> void:
	# Single owner of the pause toggle (keyboard Esc or touch menu button,
	# both routed through GameInput). Works while paused because ALWAYS.
	if GameInput.consume_action("pause"):
		toggle()

func toggle() -> void:
	_set_open(not _open)

func _set_open(value: bool) -> void:
	_open = value
	_dim.visible = value
	_root.visible = value
	if value:
		_where.words = "วันที่ %d  %s  %s" % [TimeManager.day_index + 1, TimeManager.clock_string(),
			UiKit.weather_name(WeatherManager.current_state())]
	get_tree().paused = value
	if not GameInput.touch_ui_enabled:
		Input.mouse_mode = (Input.MOUSE_MODE_VISIBLE if value or GameInput.is_panel_open() else Input.MOUSE_MODE_CAPTURED)

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.03, 0.06, 0.6)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	# Safe-area-inset container that holds the whole panel.
	_root = MarginContainer.new()
	_root.theme = UiKit.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var panel := StitchedPanel.new()
	_root.add_child(panel)
	var halves := UiKit.stack(panel, 36, true)

	# Left: where we are, and what to do.
	var left := UiKit.stack(halves, 14)
	left.size_flags_stretch_ratio = 0.55
	UiKit.heading(left, "พักก่อน", UiKit.TITLE)
	_where = UiKit.label(left, "", UiKit.BODY, UiKit.MIST, true)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(space)
	_big_button(left, "เล่นต่อ", "Primary").pressed.connect(func(): _set_open(false))
	_big_button(left, "บันทึกแล้วออก", "").pressed.connect(_on_quit_pressed)

	# Right: settings, scrollable.
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	halves.add_child(scroll)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 18)
	scroll.add_child(pad)
	var inner := UiKit.stack(pad, 8)
	inner.mouse_filter = Control.MOUSE_FILTER_PASS

	UiKit.heading(inner, "ภาพ", UiKit.HEAD, UiKit.PINK)
	UiKit.label(inner, "คุณภาพกราฟิก")
	_preset_option = OptionButton.new()
	_preset_option.custom_minimum_size = Vector2(0, 60)
	_preset_option.focus_mode = Control.FOCUS_NONE
	var names := GraphicsManager.preset_names()
	for i in names.size():
		_preset_option.add_item(String(PRESET_LABELS.get(String(names[i]), names[i])))
		_preset_option.set_item_metadata(i, String(names[i]))
		if String(names[i]) == Settings.graphics_preset:
			_preset_option.select(i)
	_preset_option.item_selected.connect(_on_preset_selected)
	inner.add_child(_preset_option)
	_add_slider(inner, "มุมมองกว้าง", 60.0, 100.0, 1.0, "fov")

	UiKit.heading(inner, "เสียง", UiKit.HEAD, UiKit.PINK)
	_add_slider(inner, "ระดับเสียง", 0.0, 1.0, 0.05, "sound_volume")

	UiKit.heading(inner, "คุยสดกับ AI", UiKit.HEAD, UiKit.PINK)
	var ai := _big_button(inner, "ใส่คีย์และเลือกโมเดล", "")
	ai.pressed.connect(func(): WorldEvents.ai_settings_requested.emit())

	UiKit.heading(inner, "การบังคับ", UiKit.HEAD, UiKit.PINK)
	_add_slider(inner, "ความไวหันซ้ายขวา", 0.0005, 0.012, 0.0005, "look_sensitivity_x")
	_add_slider(inner, "ความไวเงยก้ม", 0.0005, 0.012, 0.0005, "look_sensitivity_y")
	_add_slider(inner, "ความนุ่มของกล้อง", 0.0, 1.0, 0.05, "camera_smoothing")
	_add_slider(inner, "กล้องไหวตอนเดิน", 0.0, 2.0, 0.1, "head_bob_strength")
	_add_slider(inner, "กล้องสั่น", 0.0, 2.0, 0.1, "camera_shake_strength")

	# Desktop preview of the touch UI (drive the widgets with the mouse via
	# emulate_touch_from_mouse). On a phone the touch UI is on automatically.
	var touch_toggle := CheckButton.new()
	touch_toggle.text = "ปุ่มบนหน้าจอ"
	touch_toggle.custom_minimum_size = Vector2(0, 60)
	touch_toggle.button_pressed = GameInput.touch_ui_enabled
	touch_toggle.focus_mode = Control.FOCUS_NONE
	touch_toggle.toggled.connect(_on_touch_toggle)
	inner.add_child(touch_toggle)

func _on_touch_toggle(pressed: bool) -> void:
	GameInput.set_touch_ui_enabled(pressed)

func _on_preset_selected(idx: int) -> void:
	Settings.graphics_preset = String(_preset_option.get_item_metadata(idx))
	Settings.commit("graphics_preset")

func _on_quit_pressed() -> void:
	AutosaveManager.request_autosave("quit_button", true)
	get_tree().quit()

func _on_slider_changed(value: float, key: String) -> void:
	Settings.set(key, value)
	Settings.commit(key)

func _big_button(parent: Node, text: String, kind: String) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = kind
	b.custom_minimum_size = Vector2(0, 72)
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	return b

## Labels ignore touches so a finger-drag over them scrolls the container.
func _add_slider(parent: Node, label_text: String, min_v: float, max_v: float,
		step: float, key: String) -> void:
	UiKit.label(parent, label_text)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = float(Settings.get(key))
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(0, 44)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(_on_slider_changed.bind(key))
	parent.add_child(slider)

func _apply_safe_area() -> void:
	var m := UiKit.safe_insets(get_viewport(), 22.0)
	var side := (get_viewport().get_visible_rect().size.x - 1240.0) * 0.5
	_root.add_theme_constant_override("margin_left", int(maxf(side, m.x)))
	_root.add_theme_constant_override("margin_top", int(m.y))
	_root.add_theme_constant_override("margin_right", int(maxf(side, m.z)))
	_root.add_theme_constant_override("margin_bottom", int(m.w))
