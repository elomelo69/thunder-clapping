class_name PauseMenu
extends CanvasLayer

signal resumed
signal save_requested
signal settings_requested
signal menu_requested

var _settings: SettingsMenu


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.get_theme()
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.05, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)

	var panel := PanelContainer.new()
	panel.position = Vector2(200, 52)
	panel.size = Vector2(240, 262)
	root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	panel.add_child(vbox)
	var title := UITheme.label("PAUSED", 16, UITheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var resume := UITheme.button("Resume", 200)
	resume.pressed.connect(_resume)
	vbox.add_child(resume)
	var save := UITheme.button("Save Game", 200)
	save.pressed.connect(func() -> void:
		Audio.play_sfx("ui_confirm", 0.05, 0.7)
		save_requested.emit())
	vbox.add_child(save)
	var settings := UITheme.button("Settings", 200)
	settings.pressed.connect(func() -> void:
		Audio.play_sfx("ui_confirm", 0.05, 0.7)
		settings_requested.emit())
	vbox.add_child(settings)
	var menu := UITheme.button("Save & Main Menu", 200)
	menu.pressed.connect(func() -> void:
		Audio.play_sfx("ui_back", 0.05, 0.7)
		menu_requested.emit())
	vbox.add_child(menu)
	var controls := UITheme.label("WASD move  Shift run\nJ light  K heavy  Space dodge\nE interact  I satchel  Esc pause", 8, UITheme.MUTED)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(controls)

	_settings = SettingsMenu.new()
	add_child(_settings)


func open() -> void:
	visible = true
	get_tree().paused = true
	var first := _find_first_button()
	if first:
		first.grab_focus()


func _find_first_button() -> Button:
	for child in get_children():
		if child is Control:
			var found := _recursive_button(child)
			if found:
				return found
	return null


func _recursive_button(node: Node) -> Button:
	if node is Button:
		return node as Button
	for child in node.get_children():
		var b := _recursive_button(child)
		if b:
			return b
	return null


func _resume() -> void:
	visible = false
	get_tree().paused = false
	Audio.play_sfx("ui_back", 0.05, 0.6)
	resumed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _settings != null and _settings.visible:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_resume()


func show_settings() -> void:
	_settings.open()
