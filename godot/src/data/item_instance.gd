class_name ItemInstance
extends RefCounted
## Mutable per-object item state (GAME_SYSTEMS.md §9). References a static
## ItemDefinition by id and carries state that varies per instance.
##
## `quality` is 1..5 for cooked dishes (Cooking), 0 for everything else. Freshness is intentionally reserved by the design (GAME_SYSTEMS.md §9)
## and will be added here without reshaping the save format (AI_RULES.md
## Rule 10). They are not implemented yet — do not fake them.

var definition_id: StringName
var quantity: int = 1
var quality: int = 0

func _init(id: StringName = &"", qty: int = 1, q: int = 0) -> void:
	definition_id = id
	quantity = qty
	quality = q

func definition() -> ItemDefinition:
	return ItemRegistry.get_definition(definition_id)

func to_dict() -> Dictionary:
	var d := {"id": String(definition_id), "qty": quantity}
	if quality > 0:
		d["quality"] = quality
	return d

static func from_dict(d: Dictionary) -> ItemInstance:
	return ItemInstance.new(StringName(String(d.get("id", ""))), int(d.get("qty", 1)),
		clampi(int(d.get("quality", 0)), 0, 5))
