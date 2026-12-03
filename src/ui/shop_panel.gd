class_name ShopPanel
extends ModalPanel
## Merchant stall: limited stock, live supply/demand prices, daily orders and a
## running ledger of the day's trade.

var _notice := ""


func _build() -> void:
	_title.text = "Rafi's Market"


func _refresh() -> void:
	_clear_content()
	_coins_row()
	_add_row(_content, "%s, day %d. Prices move with what you buy and sell." % [
		Game.season_name(), Game.day], UITheme.MUTED)
	if _notice != "":
		_add_row(_content, _notice, UITheme.GREEN)
		_notice = ""

	var box := _add_scroll()
	_add_section(box, "Buy")
	for id: String in VillageMarket.shop_items():
		if ItemDB.buy_price(id) <= 0:
			continue
		_add_buy_row(box, id)

	_add_section(box, "Sell")
	var any := false
	var ids: Array = Game.inventory.keys()
	ids.sort()
	for id: String in ids:
		if ItemDB.sell_price(id) > 0 and Game.item_count(id) > 0:
			any = true
			_add_sell_row(box, id)
	if not any:
		_add_row(box, "Nothing to sell yet. Harvest or gather first.", UITheme.MUTED)

	_add_section(box, "Daily orders")
	var orders: Array = []
	if not Game.contract.is_empty() and not bool(Game.contract.get("done", false)):
		orders.append({"contract": true, "item": Game.contract["item"],
			"amount": Game.contract["amount"], "coins": Game.contract["coins"]})
	for order: Dictionary in Game.daily_orders:
		if not bool(order.get("done", false)):
			orders.append(order)
	if orders.is_empty():
		_add_row(box, "All orders delivered. New ones arrive tomorrow.", UITheme.MUTED)
	for order: Dictionary in orders:
		_add_order_row(box, order)

	_add_section(box, "Today's books")
	_add_row(box, "Earned %d c   Spent %d c   Net %+d c" % [
		Game.ledger_income(), Game.ledger_expenses(), Game.ledger_net()],
		UITheme.GOLD if Game.ledger_net() >= 0 else UITheme.RED)
	_add_row(box, "Yesterday: earned %d c, spent %d c." % [
		Game.yesterday_income(), Game.yesterday_expenses()], UITheme.MUTED)


func _coins_row() -> void:
	var coin_row := HBoxContainer.new()
	coin_row.alignment = BoxContainer.ALIGNMENT_END
	_content.add_child(coin_row)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/ui/items/coin.png")
	icon.custom_minimum_size = Vector2(14, 14)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	coin_row.add_child(icon)
	coin_row.add_child(UITheme.label(str(Game.coins), 8, UITheme.GOLD))


func _add_section(box: VBoxContainer, title: String) -> void:
	var l := UITheme.label(title, 8, UITheme.GOLD)
	box.add_child(l)


func _add_trade_row(box: VBoxContainer, id: String,
		buttons: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	var icon := TextureRect.new()
	icon.texture = ItemDB.icon(id)
	icon.custom_minimum_size = Vector2(18, 18)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var name_label := UITheme.label(ItemDB.display_name(id), 8)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	for button: Button in buttons:
		row.add_child(button)
	return row


func _add_buy_row(box: VBoxContainer, id: String) -> void:
	var price := Game.market_price_buy(id)
	var stock := Game.market_stock(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	var icon := TextureRect.new()
	icon.texture = ItemDB.icon(id)
	icon.custom_minimum_size = Vector2(18, 18)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UITheme.label("%s  (%d held, %d in stock)" % [
		ItemDB.display_name(id), Game.item_count(id), stock], 8))
	info.add_child(UITheme.label("%d c each   sells for %d c" % [
		price, Game.market_price_sell(id)], 8, UITheme.MUTED))
	for qty: int in [1, 5]:
		var buy := UITheme.button("Buy %d" % qty, 58)
		buy.disabled = stock < qty or Game.coins < price * qty
		buy.pressed.connect(func() -> void:
			if Game.buy_item(id, qty):
				Audio.play_sfx("pickup", 0.05, 0.7)
				_notice = "Bought %d %s." % [qty, ItemDB.display_name(id)]
				_refresh()
			else:
				Audio.play_sfx("ui_back", 0.05, 0.6))
		row.add_child(buy)


func _add_sell_row(box: VBoxContainer, id: String) -> void:
	var price := Game.market_price_sell(id)
	var count := Game.item_count(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	var icon := TextureRect.new()
	icon.texture = ItemDB.icon(id)
	icon.custom_minimum_size = Vector2(18, 18)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UITheme.label("%s x%d" % [ItemDB.display_name(id), count], 8))
	info.add_child(UITheme.label("%d c each   stack %d c" % [price, price * count],
		8, UITheme.GOLD))
	var sell_one := UITheme.button("Sell", 50)
	sell_one.pressed.connect(func() -> void:
		if Game.sell_item(id, 1):
			Audio.play_sfx("pickup", 0.05, 0.7)
			_notice = "Sold 1 %s for %d c." % [ItemDB.display_name(id), price]
			_refresh())
	row.add_child(sell_one)
	var sell_all := UITheme.button("All", 44)
	sell_all.pressed.connect(func() -> void:
		var sold := Game.sell_all(id)
		if sold > 0:
			Audio.play_sfx("pickup", 0.05, 0.8)
			_notice = "Sold %d %s." % [sold, ItemDB.display_name(id)]
			_refresh())
	row.add_child(sell_all)


func _add_order_row(box: VBoxContainer, order: Dictionary) -> void:
	var item := String(order["item"])
	var amount := int(order["amount"])
	var have := Game.item_count(item)
	var is_contract := bool(order.get("contract", false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	box.add_child(row)
	var icon := TextureRect.new()
	icon.texture = ItemDB.icon(item)
	icon.custom_minimum_size = Vector2(18, 18)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var title := "Supply contract" if is_contract else String(order.get("title", "Daily order"))
	info.add_child(UITheme.label(title, 8, UITheme.GOLD))
	info.add_child(UITheme.label("%d %s  (%d/%d)   %d c" % [
		amount, ItemDB.display_name(item), mini(have, amount), amount,
		int(order["coins"])], 8, UITheme.GREEN if have >= amount else UITheme.RED))
	var deliver := UITheme.button("Deliver", 62)
	deliver.disabled = have < amount
	deliver.pressed.connect(func() -> void:
		var ok := Game.fulfil_contract() if is_contract \
			else Game.fulfil_order(String(order.get("id", "")))
		if ok:
			Audio.play_sfx("ui_confirm", 0.05, 0.8)
			_notice = "Order delivered."
			_refresh()
		else:
			Audio.play_sfx("ui_back", 0.05, 0.6))
	row.add_child(deliver)
