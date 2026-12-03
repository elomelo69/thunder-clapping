class_name ShopPanel
extends ModalPanel
## Merchant supply stall: buy seeds and tonics, sell crops and resources.

const BUY_LIST := ["seed_rice", "seed_carrot", "seed_cabbage", "potion", "wood"]


func _build() -> void:
	_title.text = "Rafi's Market"


func _refresh() -> void:
	_clear_content()
	var coin_row := HBoxContainer.new()
	coin_row.alignment = BoxContainer.ALIGNMENT_END
	_content.add_child(coin_row)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/ui/items/coin.png")
	icon.custom_minimum_size = Vector2(14, 14)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	coin_row.add_child(icon)
	coin_row.add_child(UITheme.label(str(Game.coins), 8, UITheme.GOLD))

	var box := _add_scroll()
	_add_section(box, "Buy")
	for id: String in BUY_LIST:
		_add_buy_row(box, id)
	_add_section(box, "Sell")
	var any := false
	for id: String in Game.inventory.keys():
		if ItemDB.sell_price(id) > 0:
			any = true
			_add_sell_row(box, id)
	if not any:
		_add_row(box, "Nothing to sell yet.", UITheme.MUTED)


func _add_section(box: VBoxContainer, title: String) -> void:
	var l := UITheme.label(title, 8, UITheme.GOLD)
	box.add_child(l)


func _add_buy_row(box: VBoxContainer, id: String) -> void:
	var price := ItemDB.buy_price(id)
	if price <= 0:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var icon := TextureRect.new()
	icon.texture = ItemDB.icon(id)
	icon.custom_minimum_size = Vector2(18, 18)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var name_label := UITheme.label("%s  (%d held)" % [ItemDB.display_name(id), Game.item_count(id)], 8)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(UITheme.label("%d c" % price, 8, UITheme.GOLD))
	var buy := UITheme.button("Buy", 62)
	buy.disabled = Game.coins < price
	buy.pressed.connect(func() -> void:
		if Game.spend_coins(price):
			Game.add_item(id, 1)
			Audio.play_sfx("pickup", 0.05, 0.7)
			Game.notify("Bought %s" % ItemDB.display_name(id))
			_refresh()
		else:
			Audio.play_sfx("ui_back", 0.05, 0.6))
	row.add_child(buy)


func _add_sell_row(box: VBoxContainer, id: String) -> void:
	var price := ItemDB.sell_price(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var icon := TextureRect.new()
	icon.texture = ItemDB.icon(id)
	icon.custom_minimum_size = Vector2(18, 18)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var name_label := UITheme.label("%s x%d" % [ItemDB.display_name(id), Game.item_count(id)], 8)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(UITheme.label("%d c" % price, 8, UITheme.GOLD))
	var sell := UITheme.button("Sell", 62)
	sell.pressed.connect(func() -> void:
		if Game.remove_item(id, 1):
			Game.add_coins(price)
			Audio.play_sfx("pickup", 0.05, 0.7)
			_refresh())
	row.add_child(sell)
