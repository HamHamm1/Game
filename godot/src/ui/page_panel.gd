class_name PagePanel
extends ModalPanel
## A whole page with tabs down the left, a title, a scrolling list and, where wanted, a
## card beside it about the thing chosen (notebook, shop, book house).

var _tabs: BoxContainer
var _title: Label
var _side: Label          # beside the title
var _body: BoxContainer
var _list: VBoxContainer
var _detail: BoxContainer
var _tab: int = 0

func build_page(tabs: Array) -> void:
	build_frame(true)
	var halves := UiKit.stack(_col, 24, true)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL

	_tabs = UiKit.stack(halves, 6)
	_tabs.size_flags_horizontal = Control.SIZE_FILL
	_tabs.custom_minimum_size = Vector2(170, 0)
	for i in tabs.size():
		make_button(_tabs, tabs[i], show_tab.bind(i), "Tab").alignment = HORIZONTAL_ALIGNMENT_LEFT
	_gap(_tabs)
	make_button(_tabs, "ปิด", set_open.bind(false))

	var page := UiKit.stack(halves, 12)
	var top := UiKit.stack(page, 16, true)
	_title = UiKit.heading(top, "", UiKit.TITLE)
	_side = UiKit.label(top, "", UiKit.SMALL, UiKit.MIST)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_side.size_flags_vertical = Control.SIZE_SHRINK_END
	_body = UiKit.stack(page, 18, true)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list = make_scroll(_body)
	_detail = UiKit.card(_body)
	(_detail.get_parent() as Control).custom_minimum_size = Vector2(330, 0)
	(_detail.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	WorldEvents.game_loaded.connect(set_open.bind(false))

func show_tab(_to: int) -> void:
	pass

## Turn to a tab: an empty list under its title.
func turn_to(tab: int, title: String) -> void:
	var same := tab == _tab
	_tab = tab
	for i in _tabs.get_child_count() - 2:
		(_tabs.get_child(i) as Button).disabled = i == tab
	_title.text = title
	_side.text = ""
	clear(_list)
	if not same:
		(_list.get_parent().get_parent() as ScrollContainer).scroll_vertical = 0

func show_detail(on: bool) -> void:
	(_detail.get_parent() as Control).visible = on
	(_detail.get_parent() as Control).custom_minimum_size.x = 330
	clear(_detail)

## A card in a grid that stays pressed while it is the chosen one.
func choice_card(grid: Control, chosen: bool, on_pressed: Callable) -> BoxContainer:
	var b := make_button(grid, "", on_pressed, "Card")
	b.toggle_mode = true
	b.button_pressed = chosen
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(0, 78)
	var row := UiKit.stack(b, 8, true)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	return row

func _empty(text: String) -> void:
	UiKit.label(_list, text, UiKit.BODY, UiKit.MIST, true)

func _push_down() -> void:
	_gap(_detail)

func _gap(parent: Control) -> void:
	var s := Control.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(s)

func _on_tap() -> void:
	set_open(false)

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo():
		set_open(false)
		get_viewport().set_input_as_handled()
