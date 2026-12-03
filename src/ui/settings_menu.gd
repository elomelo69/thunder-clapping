class_name SettingsMenu
extends CanvasLayer

signal closed

var _sliders: Dictionary = {}
var _labels: Dictionary = {}
var _mutes: Dictionary = {}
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
	panel.position = Vector2(150, 26)
	panel.custom_minimum_size = Vector2(340, 0)
	root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)
	var title := UITheme.label("SETTINGS", 16, UITheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_audio_row(vbox, "master", "Master", Game.master_volume, Game.master_muted)
	_audio_row(vbox, "music", "Music", Game.music_volume, Game.music_muted)
	_audio_row(vbox, "sfx", "Effects", Game.sfx_volume, Game.sfx_muted)
	_audio_row(vbox, "ambience", "Ambience", Game.ambience_volume, Game.ambience_muted)
	_audio_row(vbox, "ui", "Interface", Game.ui_volume, Game.ui_muted)

	_fullscreen = CheckButton.new()
	_fullscreen.text = "Fullscreen"
	_fullscreen.toggled.connect(func(on: bool) -> void:
		Game.fullscreen = on)
	vbox.add_child(_fullscreen)

	var back := UITheme.button("Back", 320)
	back.pressed.connect(close)
	vbox.add_child(back)
	var hint := UITheme.label("Press Esc to return", 8, UITheme.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)
	_sync_controls()


## One row per bus: name + percentage, a slider, and an independent mute
## checkbox. Muting leaves the slider value untouched, so unmuting restores the
## player's chosen level instead of snapping to zero.
func _audio_row(parent: VBoxContainer, key: String, title: String,
		value: float, muted: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var label := UITheme.label("", 8, UITheme.INK)
	label.custom_minimum_size = Vector2(116, 12)
	row.add_child(label)
	_labels[key] = label
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.custom_minimum_size = Vector2(120, 12)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		var property := key + "_volume"
		Game.set(property, clampf(v / 100.0, 0.0, 1.0))
		_sync_label(key, title)
		Audio.apply_volumes())
	row.add_child(slider)
	_sliders[key] = slider
	var mute := CheckButton.new()
	mute.text = ""
	mute.custom_minimum_size = Vector2(24, 12)
	mute.tooltip_text = "Mute %s" % title
	mute.button_pressed = muted
	mute.toggled.connect(func(on: bool) -> void:
		Game.set(key + "_muted", on)
		Audio.apply_volumes())
	row.add_child(mute)
	_mutes[key] = mute
	_sync_label(key, title)


func _sync_label(key: String, title: String) -> void:
	var value: float = float(Game.get(key + "_volume"))
	var muted: bool = bool(Game.get(key + "_muted"))
	var label: Label = _labels.get(key)
	if label == null:
		return
	label.text = "%s %d%%%s" % [title, int(round(value * 100.0)), "  (muted)" if muted else ""]
	var tone := UITheme.MUTED if muted else UITheme.INK
	label.add_theme_color_override("font_color", tone)


func _sync_controls() -> void:
	for key: String in _sliders:
		var slider: HSlider = _sliders[key]
		slider.set_value_no_signal(round(float(Game.get(key + "_volume")) * 100.0))
		var mute: CheckButton = _mutes[key]
		mute.set_pressed_no_signal(bool(Game.get(key + "_muted")))
	_sync_label("master", "Master")
	_sync_label("music", "Music")
	_sync_label("sfx", "Effects")
	_sync_label("ambience", "Ambience")
	_sync_label("ui", "Interface")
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
