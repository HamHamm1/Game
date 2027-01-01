class_name ShopPanel
extends PagePanel
## Tetsu's counter: buying and selling. The rules are in Shop.

const TABS := ["ซื้อ", "ขาย"]

var player: Player
var _asked: bool = false         # open as soon as the talk is over
var _good: int = -1              # index into Shop.goods(), -1 = the piece of the day
var _chosen: ItemInstance

func _ready() -> void:
	build_page(TABS)
	WorldEvents.shop_requested.connect(func(): _asked = true)
	WorldEvents.game_loaded.connect(func(): _asked = false)

func _process(_delta: float) -> void:
	if _asked and player != null and not DialogueManager.is_open() and not GameInput.is_gameplay_locked():
		_asked = false
		_good = -1
		_chosen = null
		show_tab(0)
		set_open(true)

func show_tab(tab: int) -> void:
	turn_to(tab, "ร้านของ Tetsu" if tab == 0 else "ขายให้ Tetsu")
	_side.text = "มี %d เหรียญ" % Village.coins
	if tab == 0:
		_buying()
	else:
		_selling()

# --- buying ------------------------------------------------------------------

func _buying() -> void:
	var p := Shop.special()
	var day := choice_card(_list, _good == -1, _pick_good.bind(-1))
	var words := UiKit.stack(day, 2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.label(words, "ของแปลกวันนี้: " + String(p["label"])).clip_text = true
	UiKit.label(words, "ลดจาก %d" % int(p["price"]) if Shop.has_special() else "ขายไปแล้ว พรุ่งนี้มีชิ้นใหม่", UiKit.SMALL, UiKit.PINK)
	if Shop.has_special():
		UiKit.heading(day, "%d" % Shop.special_price(), UiKit.HEAD, UiKit.MOSS)
	var grid := make_grid(_list)
	for i in Shop.goods().size():
		var g: Dictionary = Shop.goods()[i]
		var on := Shop.on_sale(g)
		var row := choice_card(grid, _good == i, _pick_good.bind(i))
		var col := UiKit.stack(row, 2)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		UiKit.label(col, ItemRegistry.label_of(StringName(g["item"])) if on else "ยังไม่มีของ",
			UiKit.BODY, UiKit.THREAD if on else UiKit.MIST).clip_text = true
		if on:
			UiKit.label(col, "เหลือ %d" % Shop.left(g) if Shop.left(g) > 0 else "หมดแล้ววันนี้", UiKit.SMALL, UiKit.MIST)
			UiKit.heading(row, "%d" % Shop.price(g), UiKit.HEAD, UiKit.MOSS)
	_offer()

func _pick_good(i: int) -> void:
	_good = i
	show_tab(0)

func _offer() -> void:
	show_detail(true)
	if _good == -1:
		var p := Shop.special()
		UiKit.heading(_detail, String(p["label"]), 27)
		UiKit.label(_detail, "เฟอร์นิเจอร์หรือของแต่งชิ้นเดียว วันเดียว ถูกกว่าสั่งเอง ซื้อแล้วไปอยู่ในหน้าจัดวาง", 21, UiKit.MIST, true)
		if Village.owned(p["id"]) > 0:
			UiKit.label(_detail, "มีเก็บไว้แล้ว %d ชิ้น" % Village.owned(p["id"]), 21, UiKit.PINK)
		_buy_button(Shop.special_price(), Shop.has_special(), func(): return Shop.buy_special())
		return
	var g: Dictionary = Shop.goods()[_good]
	if not Shop.on_sale(g):
		UiKit.heading(_detail, "ชั้นยังว่าง", 27)
		UiKit.label(_detail, String(g["locked"]), 21, UiKit.MIST, true)
		return
	var id := StringName(g["item"])
	UiKit.heading(_detail, ItemRegistry.label_of(id), 27)
	UiKit.label(_detail, ItemRegistry.get_definition(id).text, 21, UiKit.MIST, true)
	var uses: Array[String] = []
	for r: Dictionary in Cooking.recipes():
		if Cooking.is_known(r["id"]) and r["ingredients"].any(func(n): return n["item"] == g["item"]):
			uses.append(ItemRegistry.label_of(StringName(r["id"])))
	if not uses.is_empty():
		UiKit.label(_detail, "ใช้ทำ: " + ", ".join(uses), 21, UiKit.THREAD, true)
	UiKit.label(_detail, "มีในกระเป๋า %d" % player.inventory.total_of(id), 21, UiKit.PINK)
	_buy_button(Shop.price(g), Shop.left(g) > 0, func(): return Shop.buy(g, player.inventory))

func _buy_button(cost: int, left: bool, buy: Callable) -> void:
	_push_down()
	var b := make_button(_detail, "ซื้อ (%d เหรียญ)" % cost, _pay.bind(buy), "Primary")
	if not left:
		b.text = "หมดแล้ววันนี้"
	elif Village.coins < cost:
		b.text = "ขาดอีก %d เหรียญ" % (cost - Village.coins)
	b.disabled = not left or Village.coins < cost

func _pay(buy: Callable) -> void:
	if buy.call():
		Sound.play("pickup")
	show_tab(0)

# --- selling -----------------------------------------------------------------

func _selling() -> void:
	var want := Shop.wanted()
	var c := UiKit.card(_list, UiKit.FOLD_LIT)
	UiKit.label(c, "วันนี้ Tetsu อยากได้ %s" % ItemRegistry.label_of(StringName(want)), UiKit.BODY, UiKit.PINK, true)
	UiKit.label(c, "ให้ราคาดีกว่าทุกวัน อีก %d ชิ้น" % Shop.wanted_left() if Shop.wanted_left() > 0 else "ได้ครบแล้ว ขอบใจมากน้อง", UiKit.SMALL, UiKit.MIST, true)
	var slots := player.inventory.slots()
	if _chosen not in slots:
		_chosen = slots[0] if not slots.is_empty() else null
	show_detail(_chosen != null)
	if _chosen == null:
		_empty("กระเป๋าว่างอยู่ ไม่มีอะไรจะขาย")
		return
	var grid := make_grid(_list)
	for inst in slots:
		var row := choice_card(grid, inst == _chosen, _pick_mine.bind(inst))
		var col := UiKit.stack(row, 2)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		UiKit.label(col, ItemRegistry.label_of(inst.definition_id), UiKit.BODY,
			UiKit.PINK if String(inst.definition_id) == want else UiKit.THREAD).clip_text = true
		if inst.quality > 0:
			col.add_child(QualityDots.new(inst.quality))
		UiKit.heading(row, "%d" % inst.quantity, UiKit.HEAD, UiKit.MIST)
	UiKit.heading(_detail, ItemRegistry.label_of(_chosen.definition_id), 27)
	if _chosen.quality > 0:
		_detail.add_child(QualityDots.new(_chosen.quality))
	UiKit.label(_detail, "ได้ชิ้นละ %d เหรียญ" % Shop.offer(_chosen, 1), 21, UiKit.MOSS)
	_push_down()
	make_button(_detail, "ขาย 1 ชิ้น", _sell.bind(1), "Primary")
	if _chosen.quantity > 1:
		make_button(_detail, "ขายทั้งหมด (%d เหรียญ)" % Shop.offer(_chosen, _chosen.quantity), _sell.bind(_chosen.quantity), "Inset")

func _pick_mine(inst: ItemInstance) -> void:
	_chosen = inst
	show_tab(1)

func _sell(qty: int) -> void:
	WorldEvents.notice_posted.emit("ได้ %d เหรียญ" % Shop.sell(_chosen, qty, player.inventory))
	Sound.play("pickup")
	show_tab(1)
