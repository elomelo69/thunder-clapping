class_name WorldMap
extends CanvasLayer
## Regional map and fast-travel board.
##
## Travel is only offered for a region that has been found (its waystone
## touched), whose story gate is open and whose travel point is unlocked, so a
## clicked row can never strand the player in an unbuilt map.

signal closed

var _panel: PanelContainer
var _rows: VBoxContainer
var _title: Label
var _summary: Label
var _notice: Label


func _ready() -> void:
	layer = 16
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
	_panel.position = Vector2(64, 24)
	_panel.size = Vector2(512, 312)
	root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/ui/map.png")
	icon.custom_minimum_size = Vector2(16, 16)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(icon)
	_title = UITheme.label("Ashmara and the wider world", 12, UITheme.GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var close := UITheme.button("Close", 62)
	close.pressed.connect(close_map)
	header.add_child(close)

	_summary = _wrap("", 8, UITheme.MUTED)
	box.add_child(_summary)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(488, 214)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 4)
	scroll.add_child(_rows)

	_notice = UITheme.label("", 8, UITheme.GOLD)
	box.add_child(_notice)

	var hint := UITheme.label("M opens this map. Waystones unlock fast travel. Esc closes.",
		8, UITheme.MUTED)
	box.add_child(hint)


func open() -> void:
	visible = true
	_notice.text = ""
	_refresh()
	Audio.play_sfx("ui_move", 0.05, 0.5)


func close_map() -> void:
	if not visible:
		return
	visible = false
	Audio.play_sfx("ui_back", 0.05, 0.5)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") \
			or event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		close_map()


func _refresh() -> void:
	for child in _rows.get_children():
		child.queue_free()
	var found := 0
	for id: String in StoryDB.region_ids():
		if Game.region_known(id):
			found += 1
	_summary.text = "Chapter %d: %s     Regions charted: %d / %d     Waystones: %d" % [
		Game.chapter, Game.chapter_title(), found, StoryDB.region_ids().size(),
		Game.travel_points.size()]
	for id: String in StoryDB.region_ids():
		_rows.add_child(_region_row(id))


func _region_row(id: String) -> Control:
	var data := StoryDB.region(id)
	var row := PanelContainer.new()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	row.add_child(line)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	line.add_child(info)

	var known := Game.region_known(id)
	var name_text := String(data.get("name", id)) if known else "Uncharted"
	var title := _wrap("%s   (%s)" % [name_text,
		"Lv %d+" % int(data.get("level", 1))], 8,
		UITheme.GOLD if known else UITheme.MUTED)
	info.add_child(title)
	var blurb := String(data.get("blurb", "")) if known \
		else "No chart shows this road yet."
	info.add_child(_wrap(blurb, 8, UITheme.MUTED))

	var status := ""
	var can_travel := true
	if not known:
		status = "Undiscovered"
		can_travel = false
	elif id == Game.current_region:
		status = "You are here"
		can_travel = false
	elif not bool(data.get("playable", false)):
		status = "Home region"
		can_travel = id == "ashmara" and Game.current_region != "ashmara"
	elif not Game.region_gate_open(id):
		status = Game.region_gate_reason(id)
		can_travel = false
	elif not Game.travel_point_unlocked(String(data.get("travel_point", ""))):
		status = "Waystone not found"
		can_travel = false
	else:
		status = "Fast travel ready"

	var travel := UITheme.button("Travel", 58)
	travel.disabled = not can_travel and id != "ashmara"
	if id == "ashmara":
		travel.disabled = Game.current_region == "ashmara"
		status = "Ashmara Village" if status == "" else status
	travel.pressed.connect(func() -> void: _travel(id))
	line.add_child(travel)

	info.add_child(_wrap(status, 8,
		UITheme.GOLD if can_travel else UITheme.MUTED))
	return row


## Long region blurbs wrap inside the panel; without this their minimum width
## pushes the whole board off the right edge of the screen.
func _wrap(text: String, size: int, color: Color) -> Label:
	var label := UITheme.label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(0, 0)
	return label


func _travel(id: String) -> void:
	if id == "ashmara":
		Game.current_region = "ashmara"
		Game.pending_region = ""
		SaveManager.loaded_position = Vector2(30.0 * 32, 33.0 * 32)
		close_map()
		Router.change_scene("res://src/world/world.tscn")
		return
	if not Game.fast_travel(id):
		_notice.text = Game.region_gate_reason(id)
		Audio.play_sfx("ui_back", 0.05, 0.6)
		return
	Audio.play_sfx("ui_confirm", 0.05, 0.8)
	close_map()
	Router.change_scene("res://src/world/region.tscn")
