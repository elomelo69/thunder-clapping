class_name HUD
extends CanvasLayer
## In-game HUD: vitals, wallet, clock, objective, prompts, boss bar and toasts.

var _hp_fill: ColorRect
var _st_fill: ColorRect
var _xp_fill: ColorRect
var _level_label: Label
var _coin_label: Label
var _clock_label: Label
var _objective_label: Label
var _objective_panel: PanelContainer
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_fill: ColorRect
var _toast_box: VBoxContainer
var _flash: ColorRect
var _weather_label: Label
var _chapter_label: Label
var _power_label: Label
var _quest_panel: PanelContainer
var _quest_label: Label
var _guide_arrow: Node2D
var _player: Player

var boss_max := 1.0


func _ready() -> void:
	layer = 10
	_build()
	Game.objective_changed.connect(_on_objective)
	Game.coins_changed.connect(_on_coins)
	Game.xp_changed.connect(_update_xp)
	Game.notified.connect(toast)
	_on_objective(Game.objective)
	_on_coins()
	_update_xp()


## On-screen directional hint for the escorted guide. When Talukdar is inside
## the camera the marker above his head is enough; when he is off-screen the
## HUD puts an arrow on the edge of the view pointing at him.
func set_guide_hint(screen_pos: Vector2, on_screen: bool, active: bool) -> void:
	if _guide_arrow == null:
		return
	if not active or on_screen:
		_guide_arrow.visible = false
		return
	var vp := get_viewport().get_visible_rect().size
	var center := vp * 0.5
	var dir := screen_pos - center
	if dir.length() < 1.0:
		dir = Vector2.DOWN
	var margin := 34.0
	var scale_x := (vp.x * 0.5 - margin) / maxf(1.0, absf(dir.x))
	var scale_y := (vp.y * 0.5 - margin) / maxf(1.0, absf(dir.y))
	var edge := center + dir * minf(scale_x, scale_y)
	_guide_arrow.position = edge
	_guide_arrow.rotation = dir.angle()
	_guide_arrow.visible = true


func bind_player(player: Player) -> void:
	_player = player
	player.health_changed.connect(_on_health)
	player.stamina_changed.connect(_on_stamina)
	player.prompt_changed.connect(set_prompt)
	_on_health(player.health, Game.player_max_health)
	_on_stamina(player.stamina, Game.stamina_max())


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.get_theme()
	add_child(root)

	_guide_arrow = Node2D.new()
	_guide_arrow.name = "GuideArrow"
	_guide_arrow.visible = false
	add_child(_guide_arrow)
	var chevron := Polygon2D.new()
	chevron.polygon = PackedVector2Array([
		Vector2(-7, -8), Vector2(9, 0), Vector2(-7, 8), Vector2(-3, 0),
	])
	chevron.color = UITheme.GOLD
	_guide_arrow.add_child(chevron)
	var rim := Polygon2D.new()
	rim.polygon = PackedVector2Array([
		Vector2(-8, -9), Vector2(10, 0), Vector2(-8, 9), Vector2(-8, -9),
	])
	rim.color = Color(0.12, 0.09, 0.12, 0.85)
	rim.z_index = -1
	_guide_arrow.add_child(rim)

	_flash = ColorRect.new()
	_flash.color = Color(0.7, 0.08, 0.08, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash)

	var vitals := PanelContainer.new()
	vitals.position = Vector2(8, 8)
	vitals.size = Vector2(186, 54)
	vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vitals)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vitals.add_child(vbox)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 5)
	vbox.add_child(top)
	var heart := TextureRect.new()
	heart.texture = load("res://assets/art/ui/heart.png")
	heart.custom_minimum_size = Vector2(14, 13)
	heart.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	top.add_child(heart)
	var hp_wrap := _bar_wrap(Vector2(104, 10), Color(0.2, 0.1, 0.12), Color(0.76, 0.22, 0.2))
	top.add_child(hp_wrap["root"])
	_hp_fill = hp_wrap["fill"]
	_level_label = UITheme.label("Lv 1", 8, UITheme.GOLD)
	_level_label.custom_minimum_size = Vector2(32, 10)
	top.add_child(_level_label)

	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 5)
	vbox.add_child(st_row)
	var bolt := TextureRect.new()
	bolt.texture = load("res://assets/art/ui/bolt.png")
	bolt.custom_minimum_size = Vector2(10, 14)
	bolt.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	st_row.add_child(bolt)
	var st_wrap := _bar_wrap(Vector2(126, 8), Color(0.2, 0.17, 0.09), Color(0.86, 0.66, 0.28))
	st_row.add_child(st_wrap["root"])
	_st_fill = st_wrap["fill"]

	var xp_wrap := _bar_wrap(Vector2(176, 3), Color(0.1, 0.12, 0.16), Color(0.4, 0.66, 0.86))
	vbox.add_child(xp_wrap["root"])
	_xp_fill = xp_wrap["fill"]

	var wallet := PanelContainer.new()
	# Anchored to the top-right edge: the chapter line is longer than the old
	# coin-only box, and a fixed x position pushed it off screen.
	wallet.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	wallet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	wallet.offset_left = -196.0
	wallet.offset_right = -8.0
	wallet.offset_top = 8.0
	wallet.offset_bottom = 72.0
	wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wallet)
	var wbox := VBoxContainer.new()
	wbox.add_theme_constant_override("separation", 2)
	wallet.add_child(wbox)
	var coin_row := HBoxContainer.new()
	coin_row.alignment = BoxContainer.ALIGNMENT_END
	coin_row.add_theme_constant_override("separation", 5)
	wbox.add_child(coin_row)
	var coin_icon := TextureRect.new()
	coin_icon.texture = load("res://assets/art/ui/items/coin.png")
	coin_icon.custom_minimum_size = Vector2(14, 14)
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	coin_row.add_child(coin_icon)
	_coin_label = UITheme.label("0", 8, UITheme.GOLD)
	coin_row.add_child(_coin_label)
	_clock_label = UITheme.label("Day 1  07:00", 8, UITheme.MUTED)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wbox.add_child(_clock_label)
	_weather_label = UITheme.label("clear", 8, UITheme.MUTED)
	_weather_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wbox.add_child(_weather_label)
	# Campaign status stays visible: the chapter name, and whether the storm
	# power is ready, cooling down, or still locked.
	_chapter_label = UITheme.label("", 8, UITheme.GOLD)
	_chapter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wbox.add_child(_chapter_label)
	_power_label = UITheme.label("", 8, UITheme.MUTED)
	_power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wbox.add_child(_power_label)

	var obj_panel := PanelContainer.new()
	obj_panel.position = Vector2(356, 76)
	obj_panel.size = Vector2(276, 34)
	obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_panel.visible = false
	_objective_panel = obj_panel
	root.add_child(obj_panel)
	_objective_label = UITheme.label("", 8, UITheme.INK)
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj_panel.add_child(_objective_label)

	_boss_panel = PanelContainer.new()
	_boss_panel.position = Vector2(190, 8)
	_boss_panel.size = Vector2(260, 34)
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.visible = false
	root.add_child(_boss_panel)
	var bbox := VBoxContainer.new()
	bbox.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(bbox)
	_boss_name = UITheme.label("", 8, UITheme.RED)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bbox.add_child(_boss_name)
	var boss_wrap := _bar_wrap(Vector2(240, 9), Color(0.16, 0.08, 0.1), Color(0.78, 0.2, 0.22))
	bbox.add_child(boss_wrap["root"])
	_boss_fill = boss_wrap["fill"]

	_prompt_panel = PanelContainer.new()
	_prompt_panel.position = Vector2(210, 320)
	_prompt_panel.custom_minimum_size = Vector2(220, 24)
	_prompt_panel.visible = false
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_prompt_panel)
	_prompt_label = UITheme.label("", 8, UITheme.GOLD)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt_label)

	_quest_panel = PanelContainer.new()
	_quest_panel.position = Vector2(8, 68)
	_quest_panel.custom_minimum_size = Vector2(216, 0)
	_quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_panel.visible = false
	root.add_child(_quest_panel)
	_quest_label = UITheme.label("", 8, UITheme.INK)
	_quest_label.custom_minimum_size = Vector2(204, 0)
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_panel.add_child(_quest_label)

	_toast_box = VBoxContainer.new()
	_toast_box.position = Vector2(180, 96)
	_toast_box.size = Vector2(280, 80)
	_toast_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_toast_box.add_theme_constant_override("separation", 3)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_box)


func _bar_wrap(size: Vector2, bg: Color, fill: Color) -> Dictionary:
	var holder := Control.new()
	holder.custom_minimum_size = size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := ColorRect.new()
	back.color = bg
	back.size = size
	holder.add_child(back)
	var f := ColorRect.new()
	f.color = fill
	f.size = Vector2(size.x, size.y - 2)
	f.position = Vector2(1, 1)
	holder.add_child(f)
	var shine := ColorRect.new()
	shine.color = Color(1, 1, 1, 0.14)
	shine.size = Vector2(size.x, 1)
	holder.add_child(shine)
	return {"root": holder, "fill": f, "back": back}


func _process(delta: float) -> void:
	_clock_label.text = "Day %d  %s  %s" % [Game.day, Game.clock_text(), Game.season_name()]
	_weather_label.text = Game.weather.capitalize()
	_chapter_label.text = "Ch.%d  %s" % [Game.chapter, Game.chapter_title()]
	_power_label.text = _power_status()
	_update_quest_tracker()
	if _player != null and is_instance_valid(_player):
		_st_fill.size.x = 126.0 * clampf(_player.stamina / maxf(1.0, Game.stamina_max()), 0.0, 1.0)
		var hp_ratio := clampf(_player.health / maxf(1.0, Game.player_max_health), 0.0, 1.0)
		_hp_fill.size.x = 102.0 * hp_ratio
	if _toast_box.get_child_count() > 0:
		for child in _toast_box.get_children():
			if child is Label:
				child.modulate.a = minf(1.0, child.modulate.a + delta)


func _on_health(current: float, maximum: float) -> void:
	_hp_fill.size.x = 102.0 * clampf(current / maxf(1.0, maximum), 0.0, 1.0)


func _on_stamina(current: float, maximum: float) -> void:
	_st_fill.size.x = 124.0 * clampf(current / maxf(1.0, maximum), 0.0, 1.0)


func _update_xp() -> void:
	if _xp_fill == null:
		return
	_xp_fill.size.x = 174.0 * clampf(float(Game.xp) / float(Game.xp_needed()), 0.0, 1.0)
	_level_label.text = "Lv%d" % Game.level


func _on_coins() -> void:
	_coin_label.text = "%d" % Game.coins


func _power_status() -> String:
	if Game.abilities.is_empty():
		return "Q  -  no storm power"
	var id := Game.current_power
	if id == "" or not Game.power_unlocked(id):
		id = str(Game.abilities[0])
	var data := StoryDB.power(id)
	var name := String(data.get("name", id.capitalize()))
	if Game.power_cooling(id):
		return "Q  %s  (cooling)" % name
	return "Q  %s  ready" % name


func _on_objective(text: String) -> void:
	_objective_label.text = text
	_objective_panel.visible = text.strip_edges() != "" and Game.quests.is_empty()


## The tracker mirrors the quest log: up to three contracts plus an active
## promotion trial, each with live progress rather than a static objective.
func _update_quest_tracker() -> void:
	if _quest_label == null:
		return
	var lines: Array[String] = []
	for q: Dictionary in Game.quests:
		lines.append("%s\n  %s" % [String(q.get("title", "Quest")),
			QuestDB.objective_text(q, Game.quest_progress(q))])
	if not Game.exam.is_empty():
		lines.append("PROMOTION TRIAL\n  %s %d/%d" % [
			Game.exam_kind().capitalize(), Game.exam_progress(), Game.exam_target()])
	_quest_label.text = "\n".join(lines)
	_quest_panel.visible = not lines.is_empty()
	# The contract tracker already carries the live objective text; hiding the
	# legacy banner avoids showing the same instruction twice on screen.
	if not lines.is_empty():
		_objective_panel.visible = false


func set_prompt(text: String) -> void:
	_prompt_label.text = text
	_prompt_panel.visible = text != ""
	var width := clampf(40.0 + float(text.length()) * 7.0, 120.0, 380.0)
	_prompt_panel.size = Vector2(width, 24)
	_prompt_panel.position.x = (640.0 - width) * 0.5


func toast(text: String) -> void:
	if text == "":
		return
	var l := UITheme.label(text, 8, UITheme.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(280, 0)
	_toast_box.add_child(l)
	while _toast_box.get_child_count() > 4:
		var first := _toast_box.get_child(0)
		first.queue_free()
		_toast_box.remove_child(first)
	var tw := l.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func flash_damage() -> void:
	_flash.color.a = 0.3
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.4)


func set_boss_phase(phase: int) -> void:
	if phase <= 1:
		_boss_name.text = String(_boss_name.text).split("  [")[0]
	else:
		var base := String(_boss_name.text).split("  [")[0]
		_boss_name.text = "%s  [PHASE %d]" % [base, phase]


func show_boss(title: String, max_hp: float) -> void:
	boss_max = maxf(1.0, max_hp)
	_boss_name.text = title
	_boss_panel.visible = true
	_boss_fill.size.x = 238.0


func update_boss(current: float, _maximum: float) -> void:
	_boss_fill.size.x = 238.0 * clampf(current / boss_max, 0.0, 1.0)


func hide_boss() -> void:
	_boss_panel.visible = false
