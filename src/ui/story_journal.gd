class_name StoryJournal
extends CanvasLayer
## Ashraful's journal: campaign chapters, collected lore, storm powers and the
## people of Ashmara. This is the reader's map of what the story has revealed;
## it deliberately never shows a beat the player has not reached.

signal closed

var _panel: PanelContainer
var _body: VBoxContainer
var _scroll: ScrollContainer


func _ready() -> void:
	layer = 17
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.get_theme()
	add_child(root)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.05, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(shade)

	_panel = PanelContainer.new()
	_panel.position = Vector2(48, 20)
	_panel.size = Vector2(544, 320)
	root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/ui/journal.png")
	icon.custom_minimum_size = Vector2(16, 16)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(icon)
	var title := _line("Ashraful's Journal", 12, UITheme.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := UITheme.button("Close", 62)
	close.pressed.connect(close_journal)
	header.add_child(close)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(516, 268)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 5)
	_scroll.add_child(_body)


func open() -> void:
	visible = true
	Audio.play_sfx("ui_move", 0.05, 0.5)
	_refresh()


func close_journal() -> void:
	if not visible:
		return
	visible = false
	Audio.play_sfx("ui_back", 0.05, 0.5)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") \
			or event.is_action_pressed("journal"):
		get_viewport().set_input_as_handled()
		close_journal()


func _refresh() -> void:
	for child in _body.get_children():
		child.queue_free()
	_section("The campaign")
	for c: Dictionary in StoryDB.CHAPTERS:
		var num := int(c["num"])
		var state := "locked"
		if num < Game.chapter:
			state = "complete"
		elif num == Game.chapter:
			state = "current"
		var line := "Chapter %d - %s" % [num, String(c["title"])]
		var tone := UITheme.GOLD if state == "current" else UITheme.INK
		if state == "locked":
			tone = UITheme.MUTED
		_body.add_child(_line(line, 8, tone))
		if state == "locked":
			_body.add_child(_line("     Not yet told.", 8, UITheme.MUTED))
			continue
		_body.add_child(_line("     " + String(c["blurb"]), 8, UITheme.MUTED))
		if state == "current":
			_body.add_child(_line("     Objective: " + String(c["objective"]),
				8, UITheme.INK))

	_section("Storm powers")
	if Game.abilities.is_empty():
		_body.add_child(_line("His hands are still only hands.", 8, UITheme.MUTED))
	for id: String in StoryDB.power_ids():
		var info := StoryDB.power(id)
		var known := Game.power_unlocked(id)
		var label := "%s - %s" % [String(info.get("name", id)),
			"unlocked" if known else "dormant (chapter %d)" % int(info.get("chapter", 0))]
		_body.add_child(_line(label, 8, UITheme.GOLD if known else UITheme.MUTED))
		if known:
			_body.add_child(_line("     " + String(info.get("blurb", "")) +
				"   Cost %d stamina." % int(info.get("stamina", 0)), 8, UITheme.MUTED))

	_section("Lore collected  (%d / %d)" % [Game.lore_count(), StoryDB.lore_ids().size()])
	if Game.lore_found.is_empty():
		_body.add_child(_line("Nothing written down yet.", 8, UITheme.MUTED))
	for id: String in StoryDB.lore_ids():
		if not Game.lore_known(id):
			continue
		var entry := StoryDB.lore(id)
		_body.add_child(_line("%s  [%s]" % [String(entry.get("title", id)),
			String(entry.get("kind", "notes"))], 8, UITheme.GOLD))
		for line: String in String(entry.get("text", "")).split("\n"):
			_body.add_child(_line("     " + line, 8, UITheme.MUTED))
	var inscriptions := "%d / %d storm inscriptions read" % [
		Game.inscriptions_read(), StoryDB.inscription_count()]
	_body.add_child(_line(inscriptions, 8, UITheme.INK))

	_section("People of Ashmara")
	for id: String in StoryDB.person_ids():
		var profile := StoryDB.person(id)
		var points := Game.relationship_points(id)
		var label := "%s - %s  (%d/100)" % [String(profile.get("name", id)),
			Game.relationship_name(id), points]
		_body.add_child(_line(label, 8, UITheme.INK))
		_body.add_child(_line("     " + String(profile.get("role", "")), 8,
			UITheme.MUTED))
		if Game.relationship_level(id) >= 2 and bool(profile.get("discount", false)):
			_body.add_child(_line("     Rafi's discount: %d%%" % int(
				round((1.0 - Game.shop_discount()) * 100.0)), 8, UITheme.GOLD))

	_section("Regions charted")
	for id: String in StoryDB.region_ids():
		var data := StoryDB.region(id)
		var known := Game.region_known(id)
		_body.add_child(_line("%s%s" % [
			String(data.get("name", id)) if known else "Uncharted road",
			"   - waystone found" if Game.travel_point_unlocked(
				String(data.get("travel_point", ""))) else ""],
			8, UITheme.INK if known else UITheme.MUTED))


## Journal text is long prose, so every line wraps inside the panel instead of
## stretching it past the screen edge.
func _line(text: String, size: int, color: Color) -> Label:
	var label := UITheme.label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(0, 0)
	return label


func _section(title: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	_body.add_child(gap)
	var label := _line(title.to_upper(), 8, UITheme.GOLD)
	_body.add_child(label)
	var rule := ColorRect.new()
	rule.color = Color(0.72, 0.58, 0.34, 0.35)
	rule.custom_minimum_size = Vector2(0, 1)
	_body.add_child(rule)
