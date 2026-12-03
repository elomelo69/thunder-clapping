extends Control
## Opening cinematic: Ashraful's last night in the old world, then the strike.
## Deliberately short, skippable, and asset-light so it can never block the run.

var _card: Label
var _flash: ColorRect
var _rain: CPUParticles2D
var _hint: Label
var _finished := false


func _ready() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Game.flags["prologue_done"] = false
	Audio.play_ambience("rain")
	_build()
	if "--shot" in OS.get_cmdline_user_args():
		_card.text = "The city had no work for a master's degree."
		_card.modulate.a = 1.0
		await get_tree().create_timer(1.0).timeout
		var img := get_viewport().get_texture().get_image()
		var path := ProjectSettings.globalize_path("res://.tools/shot_prologue.png")
		img.save_png(path)
		print("SCREENSHOT ", path)
		get_tree().quit()
		return
	_run()


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/ui/title_bg.png")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.34, 0.38, 0.52)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.07, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	_rain = CPUParticles2D.new()
	_rain.texture = load("res://assets/art/fx/rain.png")
	_rain.amount = 220
	_rain.lifetime = 0.8
	_rain.preprocess = 0.8
	_rain.position = Vector2(320, -20)
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.emission_rect_extents = Vector2(360, 10)
	_rain.direction = Vector2(0.18, 1)
	_rain.spread = 4.0
	_rain.gravity = Vector2(0, 120)
	_rain.initial_velocity_min = 320.0
	_rain.initial_velocity_max = 400.0
	_rain.scale_amount_min = 0.7
	_rain.scale_amount_max = 1.2
	add_child(_rain)

	var title := UITheme.label("THUNDER CLAPPING", 16, UITheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(80, 26)
	title.size = Vector2(480, 20)
	add_child(title)

	var rule := ColorRect.new()
	rule.color = Color(0.72, 0.58, 0.34, 0.5)
	rule.position = Vector2(200, 50)
	rule.size = Vector2(240, 1)
	add_child(rule)

	_card = UITheme.label("", 12, UITheme.INK)
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.position = Vector2(70, 130)
	_card.size = Vector2(500, 80)
	_card.modulate.a = 0.0
	add_child(_card)

	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.98, 0.9, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	_hint = UITheme.label("[Space] skip", 8, UITheme.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(240, 336)
	_hint.size = Vector2(160, 12)
	add_child(_hint)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()


func _say(text: String, hold: float = 2.6) -> void:
	if _finished:
		return
	_card.text = text
	var tw := create_tween()
	tw.tween_property(_card, "modulate:a", 1.0, 0.45)
	await tw.finished
	await get_tree().create_timer(hold).timeout
	if _finished:
		return
	var out := create_tween()
	out.tween_property(_card, "modulate:a", 0.0, 0.4)
	await out.finished


func _strike() -> void:
	if _finished:
		return
	Audio.play_sfx("thunder", 0.0, 1.0)
	_flash.color.a = 0.95
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.45)
	await tw.finished
	await get_tree().create_timer(0.5).timeout


func _run() -> void:
	await get_tree().create_timer(0.5).timeout
	await _say("The city had no work for a master's degree.", 2.4)
	await _say("No rent. No roof. Only the road.", 2.3)
	await _say("That night, the storm found him first.", 2.1)
	await _strike()
	await _say("Lightning took Ashraful somewhere else.", 2.6)
	_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	Game.flags["prologue_done"] = true
	Audio.stop_ambience()
	Audio.play_music("village", 1.2)
	Router.change_scene("res://src/world/world.tscn")
