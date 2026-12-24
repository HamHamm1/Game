class_name BagPanel
extends ModalPanel
## What the player carries. Tap anywhere to close.

var player: Player
var _grid: GridContainer

func _ready() -> void:
	build_frame()
	make_label(_col, 26, Color(0.95, 0.76, 0.62)).text = "กระเป๋า"
	_grid = make_grid(_col)
	var hint := make_label(_col, 20, Color(1, 1, 1, 0.55))
	hint.text = "แตะเพื่อปิด"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	WorldEvents.game_loaded.connect(func(): set_open(false))

func _process(_delta: float) -> void:
	if GameInput.consume_action("bag") and player != null:
		clear(_grid)
		for inst in player.inventory.slots():
			var l := make_label(_grid, 26)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.text = "%s x%d" % [ItemRegistry.label_of(inst.definition_id), inst.quantity]
			if inst.quality > 0:
				l.text += "  (%s)" % Cooking.QUALITY_NAMES[inst.quality]
		if _grid.get_child_count() == 0:
			make_label(_grid, 26).text = "ยังไม่มีอะไรเลย"
		set_open(true)

func _on_tap() -> void:
	set_open(false)

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and not event.is_echo():
		set_open(false)
		get_viewport().set_input_as_handled()
