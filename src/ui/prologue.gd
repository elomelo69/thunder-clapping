extends Control
## Chapter I cinematic: the last night in the old world, the strike, and the
## dawn where Talukdar finds him.
##
## Every beat is skippable (Space / Esc / E) and skipping always lands on the
## same game state as watching it, so the opening can never softlock a run.

var _bg: TextureRect
var _shade: ColorRect
var _rain: CPUParticles2D
var _letter_top: ColorRect
var _letter_bottom: ColorRect
var _caption: Label
var _chapter: VBoxContainer
var _chapter_top: Label
var _chapter_sub: Label
var _flash: ColorRect
var _skip_hint: Label
var _fade: ColorRect
var _cutscene: Cutscene
var _finished := false
var _drift: Tween


func _ready() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Game.flags["prologue_done"] = false
	Audio.play_ambience("rain")
	Audio.play_music("storm", 1.6)
	_build()
	_run()
	if "--shot" in OS.get_cmdline_user_args():
		_take_shot()


## Documentation helper: captures the chapter card mid-cinematic, then exits.
func _take_shot() -> void:
	await get_tree().create_timer(2.4).timeout
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://.tools/shot_prologue.png")
	img.save_png(path)
	print("SCREENSHOT ", path)
	await get_tree().process_frame
	get_tree().quit()


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.02, 0.04, 1.0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_bg = TextureRect.new()
	_bg.position = Vector2(-24, -14)
	_bg.size = Vector2(688, 388)
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg.texture = load("res://assets/art/ui/prologue_city.png")
	add_child(_bg)

	_rain = CPUParticles2D.new()
	_rain.texture = load("res://assets/art/fx/rain.png")
	_rain.amount = 320
	_rain.lifetime = 0.9
	_rain.preprocess = 0.9
	_rain.position = Vector2(320, -20)
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.emission_rect_extents = Vector2(360, 10)
	_rain.direction = Vector2(0.18, 1)
	_rain.spread = 4.0
	_rain.gravity = Vector2(0, 150)
	_rain.initial_velocity_min = 300.0
	_rain.initial_velocity_max = 380.0
	_rain.scale_amount_min = 0.7
	_rain.scale_amount_max = 1.2
	_rain.modulate = Color(0.72, 0.8, 0.92, 0.85)
	add_child(_rain)

	_shade = ColorRect.new()
	_shade.color = Color(0.02, 0.03, 0.08, 0.35)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	_letter_top = ColorRect.new()
	_letter_top.color = Color(0.01, 0.01, 0.02, 1.0)
	_letter_top.position = Vector2(0, 0)
	_letter_top.size = Vector2(640, 26)
	_letter_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letter_top)

	_letter_bottom = ColorRect.new()
	_letter_bottom.color = Color(0.01, 0.01, 0.02, 1.0)
	_letter_bottom.position = Vector2(0, 334)
	_letter_bottom.size = Vector2(640, 26)
	_letter_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letter_bottom)

	_chapter = VBoxContainer.new()
	_chapter.position = Vector2(70, 150)
	_chapter.size = Vector2(500, 70)
	_chapter.alignment = BoxContainer.ALIGNMENT_CENTER
	_chapter.add_theme_constant_override("separation", 8)
	_chapter.modulate.a = 0.0
	add_child(_chapter)
	_chapter_top = UITheme.label("CHAPTER I", 24, UITheme.GOLD)
	_chapter_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter.add_child(_chapter_top)
	_chapter_sub = UITheme.label("The Man Who Fell from the Sky", 12, UITheme.INK)
	_chapter_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter.add_child(_chapter_sub)

	_caption = UITheme.label("", 8, UITheme.INK)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.position = Vector2(60, 282)
	_caption.size = Vector2(520, 46)
	_caption.modulate.a = 0.0
	add_child(_caption)

	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.98, 0.9, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	_skip_hint = UITheme.label("[Space] skip cinematic", 8, UITheme.MUTED)
	_skip_hint.position = Vector2(430, 24)
	_skip_hint.size = Vector2(198, 12)
	_skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_skip_hint)

	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.01, 0.02, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	_cutscene = Cutscene.new()
	add_child(_cutscene)


func _unhandled_input(event: InputEvent) -> void:
	if _finished:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") \
			or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("dodge"):
		get_viewport().set_input_as_handled()
		_skip()


func _skip() -> void:
	if _finished:
		return
	if _cutscene.is_playing():
		_cutscene.skip()
		return
	_finish(true)


func _run() -> void:
	await _fade_to(0.0, 1.2)
	await _wait(0.4)
	await _show_chapter("CHAPTER I", "The Man Who Fell from the Sky", 2.2)
	if _finished:
		return
	_drift_pan(Vector2(-26, -10), 1.04, 6.0, Callable())
	await _caption_for("Ashraful. Twenty-seven years old. Six feet tall. A master's degree in his bag.", 3.4)
	await _caption_for("Unemployment. Overpopulation. A city that sold its last honest job to a cousin.", 3.6)
	await _caption_for("He had been sleeping beside this road for one month.", 3.0)
	await _caption_for("That night the rain came down hard enough to hurt.", 2.6)
	await _strike()
	await _blackout()
	await _awaken()
	await _talukdar()
	_finish(false)


func _talukdar() -> void:
	_caption.text = ""
	_caption.modulate.a = 0.0
	_rain.emitting = false
	await _cutscene.play(StoryDB.beats_for(1), {})
	await _wait(0.2)


func _strike() -> void:
	if not _alive():
		return
	Audio.play_sfx("thunder", 0.0, 1.0)
	_flash.color.a = 0.95
	_shake(9.0)
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.5)
	await tw.finished
	if not _alive():
		return
	await _wait(0.35)
	if not _alive():
		return
	Audio.play_sfx("thunder", 0.02, 0.7)
	_flash.color.a = 0.5
	var tw2 := create_tween()
	tw2.tween_property(_flash, "color:a", 0.0, 0.6)
	await tw2.finished


func _blackout() -> void:
	if not _alive():
		return
	_stop_drift()
	_rain.emitting = false
	_caption.modulate.a = 0.0
	await _fade_to(1.0, 0.35)
	_bg.texture = null
	_shade.color = Color(0, 0, 0, 1.0)
	Audio.stop_ambience()
	Audio.play_music("storm", 0.6)
	await _wait(0.6)
	Audio.play_sfx("heartbeat", 0.0, 0.9)
	await _wait(1.4)
	Audio.play_sfx("heartbeat", 0.0, 0.7)
	await _wait(1.6)
	_caption.text = "Thunder. Then heartbeat. Then silence."
	await _fade_caption(1.0, 0.8)
	await _wait(1.8)


func _awaken() -> void:
	if not _alive():
		return
	await _fade_caption(0.0, 0.6)
	_shade.color = Color(0.02, 0.03, 0.08, 0.2)
	_bg.modulate = Color(0.78, 0.86, 0.8)
	_bg.texture = load("res://assets/art/ui/prologue_forest.png")
	_bg.position = Vector2(-26, -18)
	Audio.play_music("explore", 2.0)
	Audio.play_ambience("forest")
	await _fade_to(0.0, 1.6)
	if _finished:
		return
	_drift_pan(Vector2(-14, -8), 1.06, 8.0, Callable())
	await _caption_for("Wet grass. Birdsong. A sky he did not recognise.", 3.2)
	await _caption_for("He could not tell whether he had survived, or died and been given somewhere else to be.", 3.6)


func _finish(skipped: bool) -> void:
	if _finished:
		return
	_finished = true
	_stop_drift()
	if skipped:
		Audio.stop_ambience()
	# The prologue owns the city, the strike and the awakening. The forest
	# scene owns Talukdar: it must still greet the player and walk them in, so
	# the intro is deliberately not marked done here. Marking it done was what
	# left the player alone with an objective pointing at a stationary farmer.
	Game.flags["prologue_done"] = true
	Game.flags["intro_done"] = false
	Game.flags["met_farmer"] = false
	Game.flags["tutorial_step"] = 0
	Game.mark_story_seen("ch1")
	if Game.chapter < 1:
		Game.start_chapter(1)
	Game.set_objective("Wake up. Someone is calling your name.")
	Game.time_of_day = 8.0 * 60.0
	Game.weather = "clear"
	Audio.play_music("village", 1.5)
	await _fade_to(1.0, 0.8)
	Router.change_scene("res://src/world/world.tscn", 0.5)


# ------------------------------------------------------------------ helpers
func _alive() -> bool:
	return not _finished and is_inside_tree()


func _wait(seconds: float) -> void:
	if not _alive():
		return
	await get_tree().create_timer(seconds).timeout


func _fade_to(alpha: float, seconds: float) -> void:
	if not _alive():
		return
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", alpha, maxf(0.05, seconds))
	await tw.finished


func _fade_caption(alpha: float, seconds: float) -> void:
	if not _alive():
		return
	var tw := create_tween()
	tw.tween_property(_caption, "modulate:a", alpha, maxf(0.05, seconds))
	await tw.finished


func _caption_for(text: String, hold: float) -> void:
	if not _alive():
		return
	_caption.text = text
	var tw := create_tween()
	tw.tween_property(_caption, "modulate:a", 1.0, 0.6)
	await tw.finished
	if not _alive():
		return
	await _wait(hold)
	if not _alive():
		return
	var out := create_tween()
	out.tween_property(_caption, "modulate:a", 0.0, 0.5)
	await out.finished


func _show_chapter(top: String, sub: String, hold: float) -> void:
	if not _alive():
		return
	_chapter_top.text = top
	_chapter_sub.text = sub
	var tw := create_tween()
	tw.tween_property(_chapter, "modulate:a", 1.0, 0.8)
	await tw.finished
	if not _alive():
		return
	await _wait(hold)
	if not _alive():
		return
	var out := create_tween()
	out.tween_property(_chapter, "modulate:a", 0.0, 0.7)
	await out.finished


## Slow push-in on the backdrop, the cheapest honest way to get camera motion
## out of a static painted card.
func _drift_pan(from_offset: Vector2, zoom: float, seconds: float, on_done: Callable) -> void:
	if not _alive():
		return
	_stop_drift()
	_drift = create_tween()
	_drift.set_parallel(true)
	_drift.tween_property(_bg, "position", from_offset - Vector2(8, 4), seconds)
	var target := 688.0 * zoom
	_drift.tween_property(_bg, "size", Vector2(target, target * 0.564), seconds)
	if on_done.is_valid():
		_drift.chain().tween_callback(on_done)


func _stop_drift() -> void:
	if _drift != null and _drift.is_valid():
		_drift.kill()
	_drift = null


func _shake(strength: float) -> void:
	var offsets := [Vector2(-strength, strength * 0.4), Vector2(strength, -strength * 0.6),
		Vector2(-strength * 0.5, -strength * 0.3), Vector2.ZERO]
	var tw := create_tween()
	for offset: Vector2 in offsets:
		tw.tween_property(_bg, "position", _bg.position + offset, 0.06)
