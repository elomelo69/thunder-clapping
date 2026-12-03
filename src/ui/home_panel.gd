class_name HomePanel
extends ModalPanel
## Ashraful's house: property upgrades, farmland, livestock, storage and the
## day's books. Everything here is paid for with coins earned in the world.

var _notice := ""


func _build() -> void:
	_title.text = "Your Home"


func _refresh() -> void:
	_title.text = "%s  -  %s" % [Game.house_name(), Game.season_name()]
	_clear_content()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_content.add_child(row)
	row.add_child(UITheme.label("Coins %d" % Game.coins, 8, UITheme.GOLD))
	row.add_child(UITheme.label("Storage %d/%d" % [Game.storage_used(),
		Game.storage_capacity()], 8))
	row.add_child(UITheme.label("Farm plots %d" % (14 if Game.farm_expansion == 0 else 28),
		8, UITheme.MUTED))
	if _notice != "":
		_add_row(_content, _notice, UITheme.GREEN)
		_notice = ""

	var box := _add_scroll()
	_add_section(box, "House")
	var house: Dictionary = Game.HOUSES[Game.house_level]
	_add_row(box, "%s: %s" % [String(house["name"]), String(house["desc"])], UITheme.MUTED)
	if Game.house_upgrade_cost() > 0:
		var next: Dictionary = Game.HOUSES[Game.house_level + 1]
		_add_action_row(box, "Upgrade to %s" % String(next["name"]),
			String(next["desc"]), int(next["cost"]), Game.upgrade_house)
	else:
		_add_row(box, "The manor is complete. Nothing left to build.", UITheme.GREEN)

	_add_section(box, "Land and buildings")
	if Game.farm_expansion == 0:
		_add_action_row(box, "Buy the south field",
			"Fourteen more plots, doubling the farm.", Game.FARM_EXPANSION_COST,
			Game.buy_farmland)
	else:
		_add_row(box, "South field: owned and workable.", UITheme.GREEN)
	for kind: String in ["coop", "barn"]:
		if Game.has_building(kind):
			_add_row(box, "%s: built." % String(Game.BUILDING_NAMES[kind]), UITheme.GREEN)
		else:
			_add_action_row(box, "Build %s" % String(Game.BUILDING_NAMES[kind]),
				"Required before you can keep %s." % ("chickens" if kind == "coop"
					else "cows and goats"), int(Game.BUILDING_COSTS[kind]),
				func() -> bool: return Game.buy_building(kind))

	_add_section(box, "Livestock")
	if not Game.has_building("coop") and not Game.has_building("barn"):
		_add_row(box, "Build a coop or barn to keep animals.", UITheme.MUTED)
	for kind: String in Game.ANIMALS:
		var data: Dictionary = Game.ANIMALS[kind]
		var count := Game.animal_count(kind)
		var cap := Game.animal_capacity(kind)
		var stable := Game.has_building(String(data["building"]))
		var animal_row := HBoxContainer.new()
		animal_row.add_theme_constant_override("separation", 6)
		box.add_child(animal_row)
		var animal_info := UITheme.label("%s  %d/%d   produces %s" % [
			String(data["name"]), count, cap,
			ItemDB.display_name(Game.animal_product(kind))], 8,
			UITheme.INK if stable else UITheme.MUTED)
		animal_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		animal_row.add_child(animal_info)
		if stable and count < cap:
			var buy := UITheme.button("Buy %d c" % int(data["cost"]), 88)
			buy.disabled = Game.coins < int(data["cost"])
			buy.pressed.connect(func() -> void:
				if Game.buy_animal(kind):
					Audio.play_sfx("ui_confirm", 0.05, 0.8)
					_notice = "Bought a %s." % String(Game.ANIMALS[kind]["name"])
					_refresh()
				else:
					Audio.play_sfx("ui_back", 0.05, 0.6))
			animal_row.add_child(buy)
	var hungry := Game.hungry_animals()
	var ready := Game.animals_ready()
	_add_row(box, "Hungry %d   Produce ready %d   Feed in bag %d" % [
		hungry, ready, Game.item_count("feed")], UITheme.MUTED)
	var animal_actions := HBoxContainer.new()
	animal_actions.add_theme_constant_override("separation", 8)
	box.add_child(animal_actions)
	var feed := UITheme.button("Feed all", 74)
	feed.disabled = hungry <= 0 or Game.item_count("feed") < hungry
	feed.pressed.connect(func() -> void:
		var fed := Game.feed_animals()
		_notice = "Fed %d animal(s)." % fed
		_refresh())
	animal_actions.add_child(feed)
	var collect := UITheme.button("Collect all", 84)
	collect.disabled = ready <= 0
	collect.pressed.connect(func() -> void:
		var gained := Game.collect_animal_produce()
		var parts: Array[String] = []
		for item: String in gained:
			parts.append("+%d %s" % [int(gained[item]), ItemDB.display_name(item)])
		_notice = "Collected " + ", ".join(parts) if not parts.is_empty() else "Nothing ready."
		_refresh())
	animal_actions.add_child(collect)

	_add_section(box, "Storage")
	_add_row(box, "Capacity %d/%d. Store goods to free satchel space." % [
		Game.storage_used(), Game.storage_capacity()], UITheme.MUTED)
	var stored: Array = Game.storage.keys()
	stored.sort()
	if stored.is_empty():
		_add_row(box, "The chest is empty.", UITheme.MUTED)
	for id: String in stored:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 5)
		box.add_child(line)
		var icon := TextureRect.new()
		icon.texture = ItemDB.icon(id)
		icon.custom_minimum_size = Vector2(16, 16)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		line.add_child(icon)
		var label := UITheme.label("%s x%d" % [ItemDB.display_name(id),
			Game.storage_count(id)], 8)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(label)
		var take := UITheme.button("Take", 50)
		take.pressed.connect(func() -> void:
			Game.withdraw_item(id, 1)
			_refresh())
		line.add_child(take)
	var ids: Array = Game.inventory.keys()
	ids.sort()
	for id: String in ids:
		if Game.item_count(id) <= 0:
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 5)
		box.add_child(line)
		var icon2 := TextureRect.new()
		icon2.texture = ItemDB.icon(id)
		icon2.custom_minimum_size = Vector2(16, 16)
		icon2.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		line.add_child(icon2)
		var label2 := UITheme.label("%s x%d" % [ItemDB.display_name(id),
			Game.item_count(id)], 8, UITheme.MUTED)
		label2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(label2)
		var store := UITheme.button("Store", 56)
		store.disabled = Game.storage_used() >= Game.storage_capacity()
		store.pressed.connect(func() -> void:
			if Game.deposit_item(id, 1):
				Audio.play_sfx("pickup", 0.05, 0.5)
				_refresh()
			else:
				Audio.play_sfx("ui_back", 0.05, 0.6))
		line.add_child(store)

	_add_section(box, "Today's books")
	_add_row(box, "Earned %d c   Spent %d c   Net %+d c" % [
		Game.ledger_income(), Game.ledger_expenses(), Game.ledger_net()],
		UITheme.GOLD if Game.ledger_net() >= 0 else UITheme.RED)
	_add_row(box, "Yesterday: earned %d c, spent %d c." % [
		Game.yesterday_income(), Game.yesterday_expenses()], UITheme.MUTED)


func _add_section(box: VBoxContainer, title: String) -> void:
	box.add_child(UITheme.label(title, 8, UITheme.GOLD))


func _add_action_row(box: VBoxContainer, title: String, detail: String,
		cost: int, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	info.add_child(UITheme.label(title, 8))
	info.add_child(UITheme.label(detail, 8, UITheme.MUTED))
	var buy := UITheme.button("%d c" % cost, 74)
	buy.disabled = Game.coins < cost
	buy.pressed.connect(func() -> void:
		var ok: bool = action.call()
		if ok:
			Audio.play_sfx("ui_confirm", 0.05, 0.9)
			_notice = "%s done." % title
			_refresh()
		else:
			Audio.play_sfx("ui_back", 0.05, 0.6))
	row.add_child(buy)
