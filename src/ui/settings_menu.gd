class_name SettingsMenu
extends CanvasLayer

signal closed


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.get_theme()
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.05, 0.8)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)

	var panel := PanelContainer.new()
	panel.position = Vector2(190, 66)
	panel.size = Vector2(260, 236)
	root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)
	var title := UITheme.label("SETTINGS", 16, UITheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var music_label := UITheme.label("Music  %d%%" % int(Game.music_volume * 100.0), 8)
	vbox.add_child(music_label)
	var music := HSlider.new()
	music.min_value = 0
	music.max_value = 100
	music.step = 5
	music.value = Game.music_volume * 100.0
	music.custom_minimum_size = Vector2(220, 12)
	music.value_changed.connect(func(v: float) -> void:
		Game.music_volume = v / 100.0
		music_label.text = "Music  %d%%" % int(v)
		Audio.apply_volumes())
	vbox.add_child(music)

	var sfx_label := UITheme.label("Effects  %d%%" % int(Game.sfx_volume * 100.0), 8)
	vbox.add_child(sfx_label)
	var sfx := HSlider.new()
	sfx.min_value = 0
	sfx.max_value = 100
	sfx.step = 5
	sfx.value = Game.sfx_volume * 100.0
	sfx.custom_minimum_size = Vector2(220, 12)
	sfx.value_changed.connect(func(v: float) -> void:
		Game.sfx_volume = v / 100.0
		sfx_label.text = "Effects  %d%%" % int(v)
		Audio.apply_volumes())
	vbox.add_child(sfx)

	var full := CheckButton.new()
	full.text = "Fullscreen"
	full.button_pressed = Game.fullscreen
	full.toggled.connect(func(on: bool) -> void:
		Game.fullscreen = on)
	vbox.add_child(full)

	var back := UITheme.button("Back", 200)
	back.pressed.connect(close)
	vbox.add_child(back)
	vbox.add_child(UITheme.label("Press Esc to return", 8, UITheme.MUTED))


func open() -> void:
	visible = true
	Game.save_settings()


func close() -> void:
	Game.save_settings()
	visible = false
	Audio.play_sfx("ui_back", 0.05, 0.6)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
