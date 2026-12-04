class_name SettingsMenu
extends CanvasLayer

signal closed

## key, panel label, Game volume property, Game mute property.
const ROWS := [
	["master", "Master", "master_volume", "master_muted"],
	["music", "Music", "music_volume", "music_muted"],
	["sfx", "Effects", "sfx_volume", "sfx_muted"],
	["ambience", "Environment", "ambience_volume", "ambience_muted"],
	["combat", "Combat", "combat_volume", "combat_muted"],
	["footsteps", "Footsteps", "footsteps_volume", "footsteps_muted"],
	["weather", "Weather", "weather_volume", "weather_muted"],
	["ui", "Interface", "ui_volume", "ui_muted"],
	["cinematics", "Cinematics", "cinematics_volume", "cinematics_muted"],
]

var _sliders: Dictionary = {}
var _labels: Dictionary = {}
var _mutes: Dictionary = {}
var _fullscreen: CheckButton
var _mute_all: CheckButton
var _night: CheckButton
var _reduce_shake: CheckButton
var _reduce_flashes: CheckButton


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
	panel.position = Vector2(146, 9)
	panel.custom_minimum_size = Vector2(348, 0)
	root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)
	var title := UITheme.label("SETTINGS", 16, UITheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	# Two compact columns keep all nine categories visible at 640x360 without
	# scrolling; each cell is a label plus slider plus its own mute toggle.
	var rows := GridContainer.new()
	rows.columns = 2
	rows.add_theme_constant_override("h_separation", 10)
	rows.add_theme_constant_override("v_separation", 3)
	vbox.add_child(rows)
	for row: Array in ROWS:
		_audio_row(rows, String(row[0]), String(row[1]), String(row[2]), String(row[3]))

	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 6)
	vbox.add_child(toggles)
	_mute_all = CheckButton.new()
	_mute_all.text = "Mute all"
	_mute_all.add_theme_font_size_override("font_size", 8)
	_mute_all.toggled.connect(func(on: bool) -> void:
		Game.set_mute_all(on)
		Audio.apply_volumes())
	toggles.add_child(_mute_all)
	_night = CheckButton.new()
	_night.text = "Night mode"
	_night.tooltip_text = "Reduced dynamic range for headphones or late-night play"
	_night.add_theme_font_size_override("font_size", 8)
	_night.toggled.connect(func(on: bool) -> void:
		Game.night_mode = on
		Audio.apply_volumes())
	toggles.add_child(_night)
	var reset := UITheme.button("Reset", 70)
	reset.add_theme_font_size_override("font_size", 8)
	reset.pressed.connect(func() -> void:
		Game.reset_audio_defaults()
		Audio.apply_volumes()
		_sync_controls()
		Audio.play_sfx("ui_confirm", 0.05, 0.6))
	toggles.add_child(reset)

	# Accessibility row. Both options are saved with the rest of the settings and
	# only scale feedback; they never change damage, timing or content.
	var access := HBoxContainer.new()
	access.add_theme_constant_override("separation", 6)
	vbox.add_child(access)
	_reduce_shake = CheckButton.new()
	_reduce_shake.text = "Less shake"
	_reduce_shake.tooltip_text = "Reduce camera shake to a third"
	_reduce_shake.add_theme_font_size_override("font_size", 8)
	_reduce_shake.toggled.connect(func(on: bool) -> void:
		Game.reduce_shake = on
		Game.save_settings())
	access.add_child(_reduce_shake)
	_reduce_flashes = CheckButton.new()
	_reduce_flashes.text = "Fewer flashes"
	_reduce_flashes.tooltip_text = "Dim lightning and screen flashes"
	_reduce_flashes.add_theme_font_size_override("font_size", 8)
	_reduce_flashes.toggled.connect(func(on: bool) -> void:
		Game.reduce_flashes = on
		Game.save_settings())
	access.add_child(_reduce_flashes)
	_fullscreen = CheckButton.new()
	_fullscreen.text = "Fullscreen"
	_fullscreen.add_theme_font_size_override("font_size", 8)
	_fullscreen.toggled.connect(func(on: bool) -> void:
		Game.fullscreen = on)
	access.add_child(_fullscreen)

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
func _audio_row(parent: GridContainer, key: String, title: String,
		volume_property: String, mute_property: String) -> void:
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 0)
	cell.custom_minimum_size = Vector2(158, 0)
	parent.add_child(cell)
	var label := UITheme.label("", 8, UITheme.INK)
	cell.add_child(label)
	_labels[key] = label
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	cell.add_child(row)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.custom_minimum_size = Vector2(112, 12)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		Game.set(volume_property, clampf(v / 100.0, 0.0, 1.0))
		Game.set(mute_property, false)
		Audio.apply_volumes()
		_sync_row(key, title, volume_property, mute_property))
	row.add_child(slider)
	_sliders[key] = slider
	var mute := CheckButton.new()
	mute.text = ""
	mute.custom_minimum_size = Vector2(20, 12)
	mute.tooltip_text = "Mute %s" % title
	mute.toggled.connect(func(on: bool) -> void:
		Game.set(mute_property, on)
		Audio.apply_volumes()
		_sync_row(key, title, volume_property, mute_property)
		_sync_mute_all())
	row.add_child(mute)
	_mutes[key] = mute
	_sync_row(key, title, volume_property, mute_property)


func _sync_row(key: String, title: String, volume_property: String,
		mute_property: String) -> void:
	var value: float = float(Game.get(volume_property))
	var muted: bool = bool(Game.get(mute_property))
	var label: Label = _labels.get(key)
	if label == null:
		return
	label.text = "%s %d%%%s" % [title, int(round(value * 100.0)),
		"  (muted)" if muted else ""]
	label.add_theme_color_override("font_color", UITheme.MUTED if muted else UITheme.INK)


func _sync_mute_all() -> void:
	if _mute_all == null:
		return
	_mute_all.set_pressed_no_signal(Game.master_muted)


func _sync_controls() -> void:
	for row: Array in ROWS:
		var key := String(row[0])
		var volume_property := String(row[2])
		var mute_property := String(row[3])
		var slider: HSlider = _sliders[key]
		slider.set_value_no_signal(round(float(Game.get(volume_property)) * 100.0))
		var mute: CheckButton = _mutes[key]
		mute.set_pressed_no_signal(bool(Game.get(mute_property)))
		_sync_row(key, String(row[1]), volume_property, mute_property)
	_mute_all.set_pressed_no_signal(Game.master_muted)
	_night.set_pressed_no_signal(Game.night_mode)
	_reduce_shake.set_pressed_no_signal(Game.reduce_shake)
	_reduce_flashes.set_pressed_no_signal(Game.reduce_flashes)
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
