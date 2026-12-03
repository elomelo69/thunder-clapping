class_name SettingsMenu
extends CanvasLayer

signal closed

var _music_slider: HSlider
var _sfx_slider: HSlider
var _music_label: Label
var _sfx_label: Label
var _fullscreen: CheckButton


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

	_music_label = UITheme.label("", 8)
	vbox.add_child(_music_label)
	_music_slider = HSlider.new()
	_music_slider.min_value = 0
	_music_slider.max_value = 100
	_music_slider.step = 5
	_music_slider.custom_minimum_size = Vector2(220, 12)
	_music_slider.value_changed.connect(func(v: float) -> void:
		Game.music_volume = clampf(v / 100.0, 0.0, 1.0)
		_music_label.text = "Music  %d%%" % int(v)
		Audio.apply_volumes())
	vbox.add_child(_music_slider)

	_sfx_label = UITheme.label("", 8)
	vbox.add_child(_sfx_label)
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0
	_sfx_slider.max_value = 100
	_sfx_slider.step = 5
	_sfx_slider.custom_minimum_size = Vector2(220, 12)
	_sfx_slider.value_changed.connect(func(v: float) -> void:
		Game.sfx_volume = clampf(v / 100.0, 0.0, 1.0)
		_sfx_label.text = "Effects  %d%%" % int(v)
		Audio.apply_volumes())
	vbox.add_child(_sfx_slider)

	_fullscreen = CheckButton.new()
	_fullscreen.text = "Fullscreen"
	_fullscreen.toggled.connect(func(on: bool) -> void:
		Game.fullscreen = on)
	vbox.add_child(_fullscreen)

	var back := UITheme.button("Back", 200)
	back.pressed.connect(close)
	vbox.add_child(back)
	vbox.add_child(UITheme.label("Press Esc to return", 8, UITheme.MUTED))
	_sync_controls()


func _sync_controls() -> void:
	var music := int(round(Game.music_volume * 100.0))
	var sfx := int(round(Game.sfx_volume * 100.0))
	_music_slider.set_value_no_signal(music)
	_sfx_slider.set_value_no_signal(sfx)
	_music_label.text = "Music  %d%%" % music
	_sfx_label.text = "Effects  %d%%" % sfx
	_fullscreen.set_pressed_no_signal(Game.fullscreen)


func open() -> void:
	_sync_controls()
	visible = true


func close() -> void:
	Game.save_settings()
	visible = false
	Audio.play_sfx("ui_back", 0.05, 0.6)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
