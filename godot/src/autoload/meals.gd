extends Node
## Meals — eating a dish the player cooked. Each recipe has an `effect`; one works at
## a time (a new meal replaces it), and a better dish lasts longer. The systems an
## effect touches ask `is_active(kind)`.

var _dish: String = ""      # recipe id of the meal at work
var _until: int = 0         # absolute game minute

func _ready() -> void:
	SaveManager.register_savable("meals", self)
	WorldEvents.minute_passed.connect(_on_minute)

static func _now() -> int:
	return TimeManager.day_index * TimeManager.MINUTES_PER_DAY + TimeManager.minutes_into_day

func effect_of(dish: String) -> Dictionary:
	return Cooking.recipe(dish).get("effect", {})

## Game minutes a dish of this quality lasts.
func minutes_for(dish: String, quality: int) -> int:
	return roundi(float(effect_of(dish).get("minutes", 0)) * (0.55 + 0.15 * quality))

func eat(inst: ItemInstance, inv: PlayerInventory) -> bool:
	var dish := String(inst.definition_id)
	if inst.quality <= 0 or inst not in inv.slots() or effect_of(dish).is_empty():
		return false
	var quality := inst.quality
	inv.take_one(inst)
	share(dish, quality)
	return true

## Eat from a dish that was not taken from the bag here (a shared table).
func share(dish: String, quality: int) -> void:
	if effect_of(dish).is_empty():
		return
	_dish = dish
	_until = _now() + minutes_for(dish, quality)
	if effect_of(dish)["kind"] == "surprise":   # a stew does what some other dish does
		_dish = Cooking.recipes().filter(func(r): return r["id"] != dish).pick_random()["id"]
	Goals.count("eaten")
	WorldEvents.notice_posted.emit("กิน%s: %s" % [ItemRegistry.label_of(StringName(dish)), effect_of(_dish)["text"]])
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("meal", true)

## Tea on top of a meal.
func extend(minutes: int) -> void:
	if minutes_left() > 0:
		_until += minutes
		WorldEvents.story_changed.emit()

func is_active(kind: String) -> bool:
	return minutes_left() > 0 and String(effect_of(_dish).get("kind", "")) == kind

func minutes_left() -> int:
	return maxi(_until - _now(), 0) if _dish != "" else 0

## "" when nothing is at work, else what it does.
func active_text() -> String:
	return String(effect_of(_dish)["text"]) if minutes_left() > 0 else ""

func _on_minute(_day: int, _minute: int) -> void:
	if _dish != "" and minutes_left() == 0:
		_dish = ""
		WorldEvents.story_changed.emit()

func get_save_data() -> Dictionary:
	return {"dish": _dish, "until": _until}

func load_save_data(data: Dictionary) -> void:
	_dish = String(data.get("dish", ""))
	if effect_of(_dish).is_empty():
		_dish = ""
	_until = int(data.get("until", 0))
