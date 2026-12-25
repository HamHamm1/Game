extends Node
## Village — what the player owns and has put down in the village: coins, pieces in
## store, and every placed piece. Pieces are the owner's models (data/village/pieces.json).
## Pure state and rules; PlacedPieces draws them, Builder lets the player move them.

const FILE := "res://data/village/pieces.json"
const FIRST_COINS := 60
const MAX_PLACED := 60
const MAX_ROOM := 40            # inside the player's house
## How pleasant the house has to be for each step up: a morning's reward grows with it.
const COMFORT_STEPS: Array[int] = [8, 16, 24]
const COMFORT_NAMES: Array[String] = ["ยังโล่งอยู่", "เริ่มน่าอยู่", "อบอุ่น", "ใครมาก็ไม่อยากกลับ"]
## Already there the first time the player opens the door: [piece, x, z, yaw].
const MOVE_IN := [["futon", -1.6, -1.8, 0.0], ["low_table", 0.6, -0.5, 0.0], ["cushion", 0.6, 0.35, 0.0], ["andon", -0.4, -2.6, 0.0]]
const SIZE_MIN := 0.7
const SIZE_MAX := 1.4
const DRY_MINUTES := 480
const TEA_MINUTES := 120
const RAW_FISH: Array[StringName] = [&"ayu", &"masu", &"namazu"]

var coins: int = FIRST_COINS
var earned: int = 0

var _pieces: Array = []
var _by_id: Dictionary = {}
var _owned: Dictionary = {}     # id -> how many in store
var _placed: Dictionary = {}    # uid -> {id, x, z, yaw, size, day, ...}
var _next: int = 1
var _moved_in: bool = false
var _slept: int = -1            # the last day begun in the own bed
var _foraged: Dictionary = {}   # place -> day last picked

func _ready() -> void:
	_pieces = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for p: Dictionary in _pieces:
		_by_id[p["id"]] = p
	SaveManager.register_savable("village", self)

func pieces() -> Array:
	return _pieces

func piece(id: String) -> Dictionary:
	return _by_id.get(id, {})

func owned(id: String) -> int:
	return int(_owned.get(id, 0))

## A present: into the store, ready to place.
func give(id: String) -> void:
	_owned[id] = owned(id) + 1
	WorldEvents.notice_posted.emit("ได้รับ %s (อยู่ในหน้าจัดวาง)" % piece(id)["label"])
	WorldEvents.story_changed.emit()

func placed() -> Dictionary:
	return _placed

## The pieces inside the player's house, or those out in the village.
func placed_in(room: bool) -> Dictionary:
	var out := {}
	for uid: String in _placed:
		if is_indoor(_placed[uid]["id"]) == room:
			out[uid] = _placed[uid]
	return out

func is_indoor(id: String) -> bool:
	return bool(piece(id).get("room", false))

## How many of `id` stand somewhere; without one, how many things are out in the village.
func count_placed(id: String = "") -> int:
	if id == "":
		return placed_in(false).size()
	return _placed.values().filter(func(e): return e["id"] == id).size()

## Why another `id` cannot be put down, or "".
func refusal(id: String) -> String:
	var most := MAX_ROOM if is_indoor(id) else MAX_PLACED
	if placed_in(is_indoor(id)).size() >= most:
		return "วางครบ %d ชิ้นแล้ว เก็บบางชิ้นก่อน" % most
	if count_placed(id) >= int(piece(id).get("max", MAX_PLACED)):
		return "%sวางได้แค่ %d ชิ้น" % [piece(id)["label"], int(piece(id)["max"])]
	if owned(id) == 0 and coins < int(piece(id)["price"]):
		return "เหรียญไม่พอ"
	return ""

## Put a piece down, from the store or else bought. Returns its uid, "" if refused.
func place(id: String, x: float, z: float, yaw: float, size: float) -> String:
	if not _by_id.has(id) or refusal(id) != "":
		return ""
	if owned(id) > 0:
		_owned[id] = owned(id) - 1
	else:
		coins -= int(piece(id)["price"])
	var uid := str(_next)
	_next += 1
	_placed[uid] = {"id": id, "x": x, "z": z, "yaw": yaw,
		"size": clampf(size, SIZE_MIN, SIZE_MAX), "day": TimeManager.day_index}
	_touched(uid)
	return uid

func move(uid: String, x: float, z: float, yaw: float, size: float) -> void:
	if _placed.has(uid):
		_placed[uid].merge({"x": x, "z": z, "yaw": yaw, "size": clampf(size, SIZE_MIN, SIZE_MAX)}, true)
		_touched(uid)

## Take a piece back into store. Fish left on a rack come along.
func lift(uid: String, inv: PlayerInventory) -> void:
	if not _placed.has(uid):
		return
	var e: Dictionary = _placed[uid]
	if int(e.get("fish", 0)) > 0 and inv != null:
		inv.add_item(&"fish", int(e["fish"]))
	_owned[e["id"]] = owned(e["id"]) + 1
	_placed.erase(uid)
	_touched(uid)

func _touched(uid: String) -> void:
	WorldEvents.placed_changed.emit(uid)
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("village", true)

# --- the player's house -----------------------------------------------------

## The first time in: a bed, a table and a lamp are waiting.
func move_in() -> bool:
	if _moved_in:
		return false
	_moved_in = true
	for m: Array in MOVE_IN:
		_placed[str(_next)] = {"id": m[0], "x": m[1], "z": m[2], "yaw": m[3], "size": 1.0, "day": TimeManager.day_index}
		_next += 1
	_touched("")
	return true

## Each kind of furniture counts once: a varied room is a pleasant one.
func comfort() -> int:
	var kinds := {}
	for e: Dictionary in placed_in(true).values():
		kinds[e["id"]] = int(piece(e["id"]).get("comfort", 0))
	return kinds.values().reduce(func(a, b): return a + b, 0)

func comfort_level() -> int:
	return COMFORT_STEPS.filter(func(s): return comfort() >= s).size()

func comfort_text() -> String:
	var l := comfort_level()
	return "ความน่าอยู่ %d  %s" % [comfort(), COMFORT_NAMES[l]] \
		+ ("  (อีก %d ถึงขั้นต่อไป)" % (COMFORT_STEPS[l] - comfort()) if l < COMFORT_STEPS.size() else "")

## A night in the own bed: a pleasant room makes for a good morning, once a day.
func woke_at_home() -> void:
	if _slept == TimeManager.day_index or comfort_level() == 0:
		return
	_slept = TimeManager.day_index
	for id: String in Skills.ids():
		Skills.gain(id, 2 * comfort_level())
	WorldEvents.notice_posted.emit("หลับสบาย: ประสบการณ์ทุกอย่าง +%d" % (2 * comfort_level()))

func used_today(uid: String) -> bool:
	return int(_placed.get(uid, {}).get("used", -1)) == TimeManager.day_index

## Tea keeps a meal going; a book teaches a little. Once a day each. Returns what to say.
func use(uid: String) -> String:
	if not _placed.has(uid):
		return ""
	var kind := String(piece(_placed[uid]["id"]).get("use", ""))
	if used_today(uid):
		return "วันนี้ชงไปแล้ว ไว้พรุ่งนี้" if kind == "tea" else "วันนี้อ่านไปแล้ว ไว้พรุ่งนี้"
	if kind == "tea" and Meals.minutes_left() == 0:
		return "ยังไม่ได้กินอะไรเลย กินข้าวก่อนแล้วค่อยชงชา"
	_placed[uid]["used"] = TimeManager.day_index
	AutosaveManager.request_autosave("home", true)
	if kind == "tea":
		Meals.extend(TEA_MINUTES)
		return "จิบชาอุ่น ๆ: %s นานขึ้น 2 ชั่วโมง" % Meals.active_text()
	var id: String = Skills.ids()[TimeManager.day_index % Skills.ids().size()]
	Skills.gain(id, 4)
	return "อ่านเรื่อง%s: ประสบการณ์ +4" % Skills.label_of(id)

# --- what placed pieces do --------------------------------------------------

## 0..1: how grown a planted piece is (1 for everything that does not grow).
func grown(uid: String) -> float:
	var e: Dictionary = _placed.get(uid, {})
	var days := int(piece(e.get("id", "")).get("grow_days", 0))
	return 1.0 if days == 0 else clampf(float(TimeManager.day_index - int(e["day"])) / days, 0.0, 1.0)

## What can be taken from a piece today: {"item", "qty"} or {}.
func crop(uid: String) -> Dictionary:
	var e: Dictionary = _placed.get(uid, {})
	var y: Dictionary = piece(e.get("id", "")).get("yield", {})
	if y.is_empty() or grown(uid) < 1.0 or int(e.get("taken", -1)) == TimeManager.day_index \
			or int(e["day"]) == TimeManager.day_index:
		return {}
	return {"item": Seasons.find(String(y["item"])), "qty": y["qty"]}

func take_crop(uid: String, inv: PlayerInventory) -> bool:
	var y := crop(uid)
	if y.is_empty():
		return false
	_placed[uid]["taken"] = TimeManager.day_index
	_gather(StringName(y["item"]), int(y["qty"]), inv)
	return true

func set_text(uid: String, text: String) -> void:
	if _placed.has(uid):
		_placed[uid]["text"] = text.strip_edges().left(28)
		_touched(uid)

## Hang up to four raw fish. Returns how many.
func hang_fish(uid: String, inv: PlayerInventory) -> int:
	if not _placed.has(uid) or int(_placed[uid].get("fish", 0)) > 0:
		return 0
	var n := 0
	for id in RAW_FISH:
		while n < 4 and inv.total_of(id) > 0:
			inv.remove_item(id, 1)
			n += 1
	if n > 0:
		_placed[uid]["fish"] = n
		_placed[uid]["dry_at"] = _now() + DRY_MINUTES
		AutosaveManager.request_autosave("village", true)
	return n

## Minutes until the fish on a rack are dry; -1 when it is empty.
func drying_left(uid: String) -> int:
	var e: Dictionary = _placed.get(uid, {})
	return maxi(int(e["dry_at"]) - _now(), 0) if int(e.get("fish", 0)) > 0 else -1

func take_fish(uid: String, inv: PlayerInventory) -> int:
	if drying_left(uid) != 0:
		return 0
	var n := int(_placed[uid]["fish"])
	_placed[uid].erase("fish")
	inv.add_item(&"fish", n)
	AutosaveManager.request_autosave("village", true)
	return n

static func _now() -> int:
	return TimeManager.day_index * TimeManager.MINUTES_PER_DAY + TimeManager.minutes_into_day

# --- gathering and selling --------------------------------------------------

func can_forage(place_key: String) -> bool:
	return int(_foraged.get(place_key, -1)) != TimeManager.day_index

func forage(place_key: String, item: StringName, inv: PlayerInventory) -> void:
	if not can_forage(place_key):
		return
	for k in _foraged.keys():   # only today matters
		if int(_foraged[k]) != TimeManager.day_index:
			_foraged.erase(k)
	_foraged[place_key] = TimeManager.day_index
	_gather(item, 1, inv)

func _gather(item: StringName, qty: int, inv: PlayerInventory) -> void:
	var n := qty * (2 if Meals.is_active("gatherer") else 1)
	inv.add_item(item, n)
	Skills.gain("gathering", 2)
	Goals.count("foraged")
	WorldEvents.notice_posted.emit("ได้%s x%d" % [ItemRegistry.label_of(item), n])

## What one of this stack sells for.
func price_of(inst: ItemInstance) -> int:
	var def := inst.definition()
	if def == null:
		return 0
	var each := float(def.base_value) * (0.5 + 0.25 * inst.quality if inst.quality > 0 else 1.0)
	return maxi(roundi(each * (1.25 if Meals.is_active("merchant") else 1.0)), 1)

func sell(inst: ItemInstance, qty: int, inv: PlayerInventory) -> int:
	if inst not in inv.slots():
		return 0
	var n := clampi(qty, 0, inst.quantity)
	var got := price_of(inst) * n
	for _i in n:
		inv.take_one(inst)
	earned += got
	add_coins(got)
	return got

func add_coins(n: int) -> void:
	coins += n
	WorldEvents.story_changed.emit()
	AutosaveManager.request_autosave("coins", true)

# --- save -------------------------------------------------------------------

func get_save_data() -> Dictionary:
	return {"coins": coins, "earned": earned, "owned": _owned.duplicate(), "next": _next,
		"placed": _placed.duplicate(true), "foraged": _foraged.duplicate(),
		"moved_in": _moved_in, "slept": _slept}

func load_save_data(data: Dictionary) -> void:
	coins = int(data.get("coins", FIRST_COINS))
	earned = int(data.get("earned", 0))
	_owned = (data.get("owned", {}) as Dictionary).duplicate()
	_foraged = (data.get("foraged", {}) as Dictionary).duplicate()
	_next = int(data.get("next", 1))
	_moved_in = bool(data.get("moved_in", false))
	_slept = int(data.get("slept", -1))
	_placed.clear()
	var saved: Dictionary = data.get("placed", {})
	for uid: String in saved:
		if _by_id.has(saved[uid].get("id", "")):
			_placed[uid] = (saved[uid] as Dictionary).duplicate()
	WorldEvents.placed_changed.emit("")
