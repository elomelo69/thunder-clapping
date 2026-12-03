class_name CraftPanel
extends ModalPanel
## A station with its own recipes. The workbench processes materials and makes
## tools, the kitchen cooks, the forge smelts and forges advanced gear.

var station := "workbench"


func _build() -> void:
	_title.text = "Workbench"


func _refresh() -> void:
	_title.text = String(ItemDB.STATION_NAMES.get(station, "Workbench"))
	_clear_content()
	_coins_row()
	_add_row(_content, "Crafting level %d   (%d/40 xp to next)" % [
		Game.craft_level(), Game.craft_xp_into_level()], UITheme.GOLD)
	var hint_text: String = String({
		"workbench": "Saw timber, mill flour, mix feed and make tools.",
		"kitchen": "Turn crops, fish and flour into meals that heal.",
		"forge": "Smelt ingots, then forge steel tools and blades.",
	}.get(station, ""))
	_add_row(_content, hint_text, UITheme.MUTED)

	var box := _add_scroll()
	for recipe: Dictionary in ItemDB.recipes_for(station):
		_add_recipe_row(box, recipe)

	if station == "workbench":
		_add_row(box, "Farm upgrades", UITheme.GOLD)
		_add_irrigation_row(box)


func _coins_row() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	_content.add_child(row)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/ui/items/coin.png")
	icon.custom_minimum_size = Vector2(14, 14)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	row.add_child(UITheme.label(str(Game.coins), 8, UITheme.GOLD))


func _add_recipe_row(box: VBoxContainer, recipe: Dictionary) -> void:
	var unlocked := Game.recipe_unlocked(recipe)
	var can := Game.can_craft(recipe)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	box.add_child(row)
	var icon := TextureRect.new()
	icon.texture = ItemDB.icon(String(recipe["id"]))
	icon.custom_minimum_size = Vector2(18, 18)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var name_text := "%s%s" % [String(recipe["name"]),
		("  x%d" % int(recipe.get("out", 1))) if int(recipe.get("out", 1)) > 1 else ""]
	info.add_child(UITheme.label(name_text, 8,
		UITheme.GOLD if unlocked else UITheme.MUTED))
	var parts: Array[String] = []
	var cost: Dictionary = recipe["cost"]
	for key: String in cost:
		parts.append("%s %d/%d" % [ItemDB.display_name(key), Game.item_count(key),
			int(cost[key])])
	info.add_child(UITheme.label(", ".join(parts), 8,
		UITheme.GREEN if can else UITheme.RED))
	info.add_child(UITheme.label(
		String(recipe["desc"]) if unlocked
		else "Unlocks at crafting level %d." % int(recipe.get("level", 1)),
		8, UITheme.MUTED))
	var craft := UITheme.button("Craft", 54)
	craft.disabled = not can
	craft.pressed.connect(func() -> void:
		if Game.craft(String(recipe["id"]), 1) > 0:
			Audio.play_sfx("craft", 0.05, 0.9)
			_refresh()
		else:
			Audio.play_sfx("ui_back", 0.05, 0.6))
	row.add_child(craft)
	var craft_five := UITheme.button("x5", 38)
	craft_five.disabled = not Game.can_craft(recipe, 5)
	craft_five.pressed.connect(func() -> void:
		if Game.craft(String(recipe["id"]), 5) > 0:
			Audio.play_sfx("ui_confirm", 0.05, 1.0)
			_refresh()
		else:
			Audio.play_sfx("ui_back", 0.05, 0.6))
	row.add_child(craft_five)
	var sep := ColorRect.new()
	sep.color = Color(0.3, 0.26, 0.24, 0.45)
	sep.custom_minimum_size = Vector2(0, 1)
	box.add_child(sep)


func _add_irrigation_row(box: VBoxContainer) -> void:
	var up := HBoxContainer.new()
	up.add_theme_constant_override("separation", 8)
	box.add_child(up)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up.add_child(info)
	var owned: bool = Game.has_irrigation()
	info.add_child(UITheme.label("Irrigation channel", 8, UITheme.GOLD))
	info.add_child(UITheme.label(
		"Crops water themselves and grow 15% faster." if not owned
		else "Installed. The field waters itself.", 8, UITheme.MUTED))
	var buy := UITheme.button("Installed" if owned else "300 c", 82)
	buy.disabled = owned or Game.coins < 300
	buy.pressed.connect(func() -> void:
		if Game.buy_irrigation():
			Audio.play_sfx("ui_confirm", 0.05, 0.9)
			_refresh()
		else:
			Audio.play_sfx("ui_back", 0.05, 0.6))
	up.add_child(buy)
