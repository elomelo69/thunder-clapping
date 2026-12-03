class_name CraftPanel
extends ModalPanel
## Workbench: upgrade tools and brew tonics from gathered materials.


func _build() -> void:
	_title.text = "Workbench"


func _refresh() -> void:
	_clear_content()
	_add_row(_content, "Turn gathered materials into something useful.", UITheme.MUTED)
	var box := _add_scroll()
	for recipe: Dictionary in ItemDB.RECIPES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		var icon := TextureRect.new()
		icon.texture = ItemDB.icon(String(recipe["id"]))
		icon.custom_minimum_size = Vector2(18, 18)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(icon)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)
		info.add_child(UITheme.label(String(recipe["name"]), 8, UITheme.GOLD))
		var cost: Dictionary = recipe["cost"]
		var parts: Array[String] = []
		var can := true
		for key: String in cost:
			var need := int(cost[key])
			var have := Game.item_count(key)
			parts.append("%s %d/%d" % [ItemDB.display_name(key), have, need])
			if have < need:
				can = false
		info.add_child(UITheme.label(", ".join(parts), 8,
			UITheme.GREEN if can else UITheme.RED))
		info.add_child(UITheme.label(String(recipe["desc"]), 8, UITheme.MUTED))
		var craft := UITheme.button("Craft", 64)
		craft.disabled = not can
		var recipe_copy: Dictionary = recipe
		craft.pressed.connect(func() -> void:
			_craft(recipe_copy))
		row.add_child(craft)
		var sep := ColorRect.new()
		sep.color = Color(0.3, 0.26, 0.24, 0.5)
		sep.custom_minimum_size = Vector2(0, 1)
		box.add_child(sep)

	_add_row(box, "Farm upgrades", UITheme.GOLD)
	var up := HBoxContainer.new()
	up.add_theme_constant_override("separation", 8)
	box.add_child(up)
	var up_info := VBoxContainer.new()
	up_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up.add_child(up_info)
	var owned: bool = Game.has_irrigation()
	up_info.add_child(UITheme.label("Irrigation channel", 8, UITheme.GOLD))
	up_info.add_child(UITheme.label(
		"Crops water themselves and grow twice as fast." if not owned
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


func _craft(recipe: Dictionary) -> void:
	var cost: Dictionary = recipe["cost"]
	for key: String in cost:
		if Game.item_count(key) < int(cost[key]):
			Audio.play_sfx("ui_back", 0.05, 0.6)
			return
	for key: String in cost:
		Game.remove_item(key, int(cost[key]))
	Game.add_item(String(recipe["id"]), 1)
	Game.add_xp(10)
	Audio.play_sfx("ui_confirm", 0.05, 0.8)
	Game.notify("Crafted %s" % String(recipe["name"]))
	_refresh()
