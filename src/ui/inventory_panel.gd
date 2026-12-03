class_name InventoryPanel
extends ModalPanel
## Satchel, stats, skills, consumables and item values.

var _notice := ""


func _build() -> void:
	_title.text = "Satchel & Character"


func _total_kills() -> int:
	var total := 0
	for kind: String in Game.killed:
		total += int(Game.killed[kind])
	return total


func _equipped_name(slot: String) -> String:
	var id := String(Game.equipment.get(slot, ""))
	return ItemDB.display_name(id) if id != "" else "none"


func _satchel_value() -> int:
	var total := 0
	for id: String in Game.inventory:
		total += ItemDB.sell_price(id) * Game.item_count(id)
	return total


func _slot_button(slot: String) -> Button:
	var current := String(Game.equipment.get(slot, ""))
	var btn := UITheme.button("Unequip" if current != "" else "Equip best", 92)
	btn.pressed.connect(func() -> void:
		if current != "":
			Game.unequip_slot(slot)
			Audio.play_sfx("ui_back", 0.05, 0.6)
		else:
			for id: String in Game.inventory:
				var item := ItemDB.get_item(id)
				if String(item.get("slot", "")) == slot and Game.item_count(id) > 0:
					Game.equip_item(id)
					Audio.play_sfx("ui_confirm", 0.05, 0.7)
					break
		_refresh())
	return btn


func _attribute_blurb(key: String) -> String:
	match key:
		"strength":
			return "+0.9 attack per point"
		"agility":
			return "+2.2% speed, +1.2% crit"
		"vitality":
			return "+5 max health"
		"endurance":
			return "+8 stamina"
		"intelligence":
			return "+4% experience"
	return ""


func _use_item(id: String) -> void:
	var item := ItemDB.get_item(id)
	if String(item.get("kind", "")) != "consumable":
		return
	if not Game.remove_item(id, 1):
		return
	var heal := float(item.get("heal", 0.0))
	var stamina := float(item.get("stamina", 0.0))
	if heal > 0.0:
		Game.player_health = minf(Game.player_max_health, Game.player_health + heal)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		if heal > 0.0:
			p.heal(heal)
		if stamina > 0.0:
			p.stamina = minf(Game.stamina_max(), p.stamina + stamina)
	Audio.play_sfx("heal", 0.05, 0.8)
	Game.notify("Used %s" % ItemDB.display_name(id))
	_refresh()


func _refresh() -> void:
	_clear_content()
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	_content.add_child(stats)
	stats.add_child(UITheme.label("Level %d" % Game.level, 8, UITheme.GOLD))
	stats.add_child(UITheme.label("ATK %d" % int(Game.attack_damage()
		+ Game.weapon_bonus()), 8))
	stats.add_child(UITheme.label("DEF %d" % int(Game.defense()), 8))
	stats.add_child(UITheme.label("HP %d" % int(Game.player_max_health), 8))
	stats.add_child(UITheme.label("%d c" % Game.coins, 8, UITheme.GOLD))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 12)
	_content.add_child(meta)
	meta.add_child(UITheme.label("Guild %s %s" % [Game.rank_name(), Game.rank_title()],
		8, UITheme.GOLD))
	meta.add_child(UITheme.label("%s, day %d" % [Game.season_name(), Game.season_day()],
		8, UITheme.MUTED))
	meta.add_child(UITheme.label("Kills %d" % _total_kills(), 8, UITheme.MUTED))
	meta.add_child(UITheme.label("Deaths %d" % Game.deaths, 8, UITheme.MUTED))
	_add_row(_content, "Title: %s    Quests %d    Gear %d    Reputation %d" % [
		Game.active_title_name(), int(Game.stats.get("quests_done", 0)),
		Game.gear_score(), Game.total_reputation()], UITheme.MUTED)
	_add_row(_content, "Weapon: %s    Armour: %s" % [
		_equipped_name("weapon"), _equipped_name("armor")], UITheme.INK)
	_add_row(_content, "Satchel value %d c   Storage %d/%d   Home %s" % [
		_satchel_value(), Game.storage_used(), Game.storage_capacity(),
		Game.house_name()], UITheme.MUTED)
	if _notice != "":
		_add_row(_content, _notice, UITheme.GREEN)
		_notice = ""

	var box := _add_scroll()
	if Game.inventory.is_empty():
		_add_row(box, "Your satchel is empty.", UITheme.MUTED)
	var ids: Array = Game.inventory.keys()
	ids.sort()
	for id: String in ids:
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
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(UITheme.label("%s x%d" % [ItemDB.display_name(id), count], 8))
		var value := ItemDB.sell_price(id)
		info.add_child(UITheme.label("value %d c each" % value if value > 0
			else "not sold", 8, UITheme.MUTED))
		if String(ItemDB.get_item(id).get("kind", "")) == "consumable":
			var use := UITheme.button("Use", 56)
			use.pressed.connect(func() -> void: _use_item(id))
			row.add_child(use)

	var gear_row := HBoxContainer.new()
	gear_row.add_theme_constant_override("separation", 8)
	_content.add_child(gear_row)
	gear_row.add_child(UITheme.label("Equipment", 8, UITheme.GOLD))
	for slot: String in ["weapon", "armor"]:
		gear_row.add_child(_slot_button(slot))

	var attr_head := HBoxContainer.new()
	attr_head.add_theme_constant_override("separation", 10)
	_content.add_child(attr_head)
	attr_head.add_child(UITheme.label("Attributes", 8, UITheme.GOLD))
	attr_head.add_child(UITheme.label(
		("%d skill point(s) to spend" % Game.skill_points) if Game.skill_points > 0
		else "Skill points come from levelling", 8, UITheme.MUTED))
	for key: String in Game.ATTRIBUTES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_content.add_child(row)
		var label_text := "%s  %d" % [Game.ATTRIBUTE_NAMES.get(key, key), Game.attribute(key)]
		var info := UITheme.label(label_text, 8)
		info.custom_minimum_size = Vector2(150, 10)
		row.add_child(info)
		row.add_child(UITheme.label(_attribute_blurb(key), 8, UITheme.MUTED))
		if Game.skill_points > 0:
			var plus := UITheme.button("+", 26)
			plus.pressed.connect(func() -> void:
				if Game.spend_skill_point(key):
					Audio.play_sfx("ui_confirm", 0.05, 0.9)
					_refresh())
			row.add_child(plus)

	_add_row(_content, "Skills", UITheme.GOLD)
	if Game.skills.is_empty():
		_add_row(_content, "No skills yet. Level up to learn them.", UITheme.MUTED)
	else:
		_add_row(_content, ", ".join(Game.skills), UITheme.GREEN)
