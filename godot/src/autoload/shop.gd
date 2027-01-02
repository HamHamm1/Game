extends Node
## Shop — Tetsu's shop: what stands on the shelves, what is left of it today, one piece of
## furniture a day for less, and one thing Tetsu pays more for (data/village/shop.json).
## Pure state and rules; ShopPanel shows it.

const FILE := "res://data/village/shop.json"
const KEEPER := "tetsu"
const SPECIAL := 0.75        # of the usual price
const WANTED := 1.4
const WANTED_A_DAY := 5      # pieces at the better price
const HAGGLE := 0.85         # after miso soup

var _goods: Array = []
var _specials: Array = []
var _wanted: Array = []
var _day: int = -1           # the day the numbers below belong to
var _bought: Dictionary = {} # item -> how many today
var _special_gone: bool = false
var _wanted_sold: int = 0

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_goods = d["goods"]
	_specials = d["specials"]
	_wanted = d["wanted"]
	SaveManager.register_savable("shop", self)

## Tetsu is behind the counter.
func is_open() -> bool:
	return StoryState.is_doing(KEEPER, ["in_shop"])

func goods() -> Array:
	return _goods

func on_sale(g: Dictionary) -> bool:
	return StoryState.matches(g.get("when", {}))

func price(g: Dictionary) -> int:
	return _haggled(int(g["price"]))

func left(g: Dictionary) -> int:
	_today()
	return maxi(int(g["stock"]) - int(_bought.get(g["item"], 0)), 0) if on_sale(g) else 0

func buy(g: Dictionary, inv: PlayerInventory) -> bool:
	if left(g) < 1 or Village.coins < price(g):
		return false
	var cost := price(g)
	_bought[g["item"]] = int(_bought.get(g["item"], 0)) + 1
	inv.add_item(StringName(g["item"]), 1)
	_paid(cost)
	return true

# --- the piece of the day ----------------------------------------------------

func special() -> Dictionary:
	return Village.piece(_specials[posmod(TimeManager.day_index, _specials.size())])

func special_price() -> int:
	return _haggled(roundi(float(special()["price"]) * SPECIAL))

func has_special() -> bool:
	_today()
	return not _special_gone

func buy_special() -> bool:
	if not has_special() or Village.coins < special_price():
		return false
	var cost := special_price()
	_special_gone = true
	Village.give(special()["id"])
	_paid(cost)
	return true

# --- what Tetsu buys -----------------------------------------------------------

func wanted() -> String:
	return _wanted[posmod(TimeManager.day_index, _wanted.size())]

func wanted_left() -> int:
	_today()
	return WANTED_A_DAY - _wanted_sold

## Coins for `qty` of it.
func offer(inst: ItemInstance, qty: int) -> int:
	var each := Village.price_of(inst)
	var more := mini(qty, wanted_left()) if String(inst.definition_id) == wanted() else 0
	return each * (qty - more) + roundi(each * WANTED) * more

func sell(inst: ItemInstance, qty: int, inv: PlayerInventory) -> int:
	if inst not in inv.slots():
		return 0
	var n := clampi(qty, 0, inst.quantity)
	var total := offer(inst, n)
	if String(inst.definition_id) == wanted():
		_wanted_sold += mini(n, wanted_left())
	var extra := total - Village.price_of(inst) * n
	Village.sell(inst, n, inv)
	if extra > 0:
		Village.earned += extra
		Village.add_coins(extra)
	return total

func _haggled(coins: int) -> int:
	return maxi(roundi(coins * (HAGGLE if Meals.is_active("haggler") else 1.0)), 1)

func _paid(cost: int) -> void:
	Goals.count("bought")
	Village.add_coins(-cost)   # also saves

## New goods every morning.
func _today() -> void:
	if _day != TimeManager.day_index:
		_day = TimeManager.day_index
		_bought.clear()
		_special_gone = false
		_wanted_sold = 0

func get_save_data() -> Dictionary:
	return {"day": _day, "bought": _bought.duplicate(), "special_gone": _special_gone, "wanted_sold": _wanted_sold}

func load_save_data(data: Dictionary) -> void:
	_day = int(data.get("day", -1))
	_bought = (data.get("bought", {}) as Dictionary).duplicate()
	_special_gone = bool(data.get("special_gone", false))
	_wanted_sold = int(data.get("wanted_sold", 0))
