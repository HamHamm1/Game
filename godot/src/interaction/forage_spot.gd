class_name ForageSpot
extends Interactable
## Any tree, flower or rock pile: something small to take, once a day each.

const FINDS := {"sakura_large": &"petals", "sakura_small": &"petals", "pine": &"pinecone",
	"flowers": &"flower", "river_rocks": &"stone"}

var _item: StringName
var _key: String

## A spot for this model standing at (x, z), or null if it offers nothing.
static func for_model(path: String, x: float, z: float) -> ForageSpot:
	var species := path.get_file().get_basename()
	if not FINDS.has(species):
		return null
	var s := ForageSpot.new()
	s._item = FINDS[species]
	s._key = "%d,%d" % [roundi(x * 2.0), roundi(z * 2.0)]
	return s

## Under one pine in four, on any given day, there is a mushroom instead; in autumn
## under two more a chestnut. What the cherries give follows the season.
func item() -> StringName:
	if _item == &"pinecone":
		var roll := hash(_key + str(TimeManager.day_index)) % 4
		if roll == 0 or (roll == 3 and Meals.is_active("finder")):
			return &"mushroom"
		return StringName(Seasons.season().get("under_pine", "pinecone")) if roll < 3 else _item
	return StringName(Seasons.find(String(_item)))

func can_interact(_player: Player) -> bool:
	return Village.can_forage(_key)

func get_interaction_prompt(_player: Player) -> String:
	return "เก็บ" + ItemRegistry.label_of(item())

func get_interaction_verb(_player: Player) -> String:
	return "เก็บ"

func interact(player: Player) -> void:
	Sound.play("pickup")
	Village.forage(_key, item(), player.inventory)
	WorldEvents.interacted.emit(self)
