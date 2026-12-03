class_name InventoryPanel
extends ModalPanel
## Satchel, stats, skills and consumables.


func _build() -> void:
	_title.text = "Satchel"


func _refresh() -> void:
	_clear_content()
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	_content.add_child(stats)
	stats.add_child(UITheme.label("Level %d" % Game.level, 8, UITheme.GOLD))
	stats.add_child(UITheme.label("ATK %d" % int(Game.attack_damage()), 8))
	stats.add_child(UITheme.label("HP %d" % int(Game.player_max_health), 8))
	stats.add_child(UITheme.label("%d coins" % Game.coins, 8, UITheme.GOLD))

	var box := _add_scroll()
	if Game.inventory.is_empty():
		_add_row(box, "Your satchel is empty.", UITheme.MUTED)
	for id: String in Game.inventory.keys():
		var count := Game.item_count(id)
		if count <= 0:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		var icon := TextureRect.new()
		icon.texture = ItemDB.icon(id)
		icon.custom_minimum_size = Vector2(18, 18)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(icon)
		var info := UITheme.label("%s x%d" % [ItemDB.display_name(id), count], 8)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		if id == "potion":
			var use := UITheme.button("Use", 56)
			use.pressed.connect(func() -> void:
				if Game.remove_item("potion", 1):
					Game.player_health = minf(Game.player_max_health,
						Game.player_health + float(ItemDB.get_item("potion").get("heal", 40)))
					var p := get_tree().get_first_node_in_group("player") as Player
					if p:
						p.heal(float(ItemDB.get_item("potion").get("heal", 40)))
					Audio.play_sfx("heal", 0.05, 0.8)
					_refresh())
			row.add_child(use)

	_add_row(_content, "Skills", UITheme.GOLD)
	if Game.skills.is_empty():
		_add_row(_content, "No skills yet. Level up to learn them.", UITheme.MUTED)
	else:
		_add_row(_content, ", ".join(Game.skills), UITheme.GREEN)
