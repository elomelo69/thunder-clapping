extends Control
## Title screen: begins a new run or continues the saved one.

var _settings: SettingsMenu
var _continue_button: Button
var _new_button: Button
var _status: Label


func _ready() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Audio.play_music("village", 1.4)
	Game.run_active = false

	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/ui/title_bg.png")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	var vignette := ColorRect.new()
	vignette.color = Color(0.03, 0.04, 0.08, 0.45)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	var title := UITheme.label("THUNDER\nCLAPPING", 32, UITheme.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(120, 44)
	title.size = Vector2(400, 90)
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.05, 0.1, 1))
	add_child(title)

	var sub := UITheme.label("Ashmara's Harvest  -  a storm-touched tale", 8, UITheme.GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(120, 136)
	sub.size = Vector2(400, 12)
	add_child(sub)

	var panel := PanelContainer.new()
	panel.position = Vector2(240, 166)
	panel.size = Vector2(160, 156)
	add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	_new_button = UITheme.button("New Game", 140)
	_new_button.pressed.connect(_start_new)
	vbox.add_child(_new_button)
	_continue_button = UITheme.button("Continue", 140)
	_continue_button.disabled = not SaveManager.has_save()
	_continue_button.pressed.connect(_continue_game)
	vbox.add_child(_continue_button)
	var settings := UITheme.button("Settings", 140)
	settings.pressed.connect(func() -> void:
		Audio.play_sfx("ui_confirm", 0.05, 0.7)
		_settings.open())
	vbox.add_child(settings)
	var quit := UITheme.button("Quit", 140)
	quit.pressed.connect(func() -> void: Router.quit_game())
	vbox.add_child(quit)

	_status = UITheme.label("v0.8 - Ashmara  -  free & original assets", 8, UITheme.MUTED)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.position = Vector2(120, 336)
	_status.size = Vector2(400, 12)
	add_child(_status)

	_settings = SettingsMenu.new()
	add_child(_settings)
	_new_button.grab_focus()


func _start_new() -> void:
	Audio.play_sfx("ui_confirm", 0.05, 0.8)
	Game.start_new_run()
	Router.change_scene("res://src/ui/prologue.tscn")


func _continue_game() -> void:
	Audio.play_sfx("ui_confirm", 0.05, 0.8)
	if SaveManager.load_game():
		Game.continue_run()
		Router.change_scene("res://src/world/world.tscn")
	else:
		_status.text = "Save data could not be read."
		_continue_button.disabled = true
