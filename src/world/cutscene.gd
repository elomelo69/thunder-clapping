class_name Cutscene
extends CanvasLayer
## Reusable cinematic player for story chapters.
##
## Beats are plain dictionaries from StoryDB.CHAPTER_BEATS, so a new scene is
## data rather than code. Everything is skippable, and `finish()` always gives
## control back: a cutscene must never be able to lock the player in place.
##
## Beat kinds: line, narrator, fade, wait, sfx, flash, shake, camera, banner,
## weather, music, power, heal, chapter, heartbeat.

signal finished

var _root: Control
var _letter_top: ColorRect
var _letter_bottom: ColorRect
var _panel: PanelContainer
var _portrait: TextureRect
var _speaker: Label
var _body: Label
var _hint: Label
var _banner_box: VBoxContainer
var _banner_top: Label
var _banner_sub: Label
var _fade: ColorRect
var _flash: ColorRect
var _skip_hint: Label

var _active := false
var _skipped := false
var _aborted := false
var _advance := false
var _revealing := false
var _reveal_time := 0.0
var _ctx: Dictionary = {}


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.get_theme()
	add_child(_root)

	_letter_top = ColorRect.new()
	_letter_top.color = Color(0.02, 0.02, 0.04, 1.0)
	_letter_top.position = Vector2(0, -34)
	_letter_top.size = Vector2(640, 34)
	_letter_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_letter_top)

	_letter_bottom = ColorRect.new()
	_letter_bottom.color = Color(0.02, 0.02, 0.04, 1.0)
	_letter_bottom.position = Vector2(0, 360)
	_letter_bottom.size = Vector2(640, 34)
	_letter_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_letter_bottom)

	_banner_box = VBoxContainer.new()
	_banner_box.position = Vector2(80, 132)
	_banner_box.size = Vector2(480, 80)
	_banner_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_box.add_theme_constant_override("separation", 6)
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_box.modulate.a = 0.0
	_root.add_child(_banner_box)
	_banner_top = UITheme.label("", 24, UITheme.GOLD)
	_banner_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_box.add_child(_banner_top)
	_banner_sub = UITheme.label("", 12, UITheme.INK)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_box.add_child(_banner_sub)

	_panel = PanelContainer.new()
	_panel.position = Vector2(24, 236)
	_panel.size = Vector2(592, 108)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	_root.add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_panel.add_child(row)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(76, 76)
	row.add_child(frame)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(64, 64)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(_portrait)

	var text_box := VBoxContainer.new()
	text_box.add_theme_constant_override("separation", 4)
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_box)
	_speaker = UITheme.label("", 8, UITheme.GOLD)
	text_box.add_child(_speaker)
	_body = UITheme.label("", 8, UITheme.INK)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(470, 56)
	text_box.add_child(_body)
	_hint = UITheme.label("[E] continue   [Space] skip scene", 8, UITheme.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	text_box.add_child(_hint)

	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.02, 0.04, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)

	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.98, 0.9, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)

	_skip_hint = UITheme.label("[Space] skip", 8, UITheme.MUTED)
	_skip_hint.position = Vector2(548, 330)
	_skip_hint.size = Vector2(80, 12)
	_skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_skip_hint)


func is_playing() -> bool:
	return _active


## Plays a beat list. `ctx` may carry {"player", "camera", "weather"}.
func play(beats: Array, ctx: Dictionary = {}) -> void:
	if _active:
		return
	_ctx = ctx
	_active = true
	_skipped = false
	_aborted = false
	_advance = false
	visible = true
	_root.modulate.a = 1.0
	_fade.color.a = 1.0
	_banner_box.modulate.a = 0.0
	_panel.modulate.a = 0.0
	var player: Node = _ctx.get("player", null)
	if player != null and is_instance_valid(player):
		player.set("controllable", false)
	_show_letters(true)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.5)
	await tw.finished
	if _aborted:
		return
	for beat: Variant in beats:
		if _skipped or _aborted:
			break
		if typeof(beat) != TYPE_DICTIONARY:
			continue
		await _play_beat(beat as Dictionary)
		if _aborted:
			return
	finish()


## Skipping ends the scene immediately rather than waiting for the current
## beat's timer, so a long hold never traps the player behind the overlay.
func skip() -> void:
	if not _active:
		return
	_skipped = true
	_advance = true
	finish()


func finish() -> void:
	_aborted = true
	if not _active:
		return
	_active = false
	if _skipped:
		# Skipping must not leave the cinematic heartbeat ringing over gameplay.
		Audio.stop_bus_sounds("Cinematics")
	Audio.release_music_priority()
	_skipped = false
	visible = false
	_panel.modulate.a = 0.0
	_banner_box.modulate.a = 0.0
	_fade.color.a = 0.0
	_flash.color.a = 0.0
	_show_letters(false)
	var player: Node = _ctx.get("player", null)
	if player != null and is_instance_valid(player):
		player.set("controllable", true)
		player.set("facing", player.get("facing"))
	_ctx = {}
	finished.emit()


func _show_letters(on: bool) -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_letter_top, "position:y", -34.0 if not on else 0.0, 0.4)
	tw.tween_property(_letter_bottom, "position:y", 360.0 if not on else 326.0, 0.4)


func _exit_tree() -> void:
	# Scene changes during a cutscene must not leave the player frozen.
	if _active:
		_active = false
		var player: Node = _ctx.get("player", null)
		if player != null and is_instance_valid(player):
			player.set("controllable", true)


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("dodge"):
		get_viewport().set_input_as_handled()
		if _revealing:
			_revealing = false
			_body.visible_characters = -1
			return
		_advance = true


func _play_beat(beat: Dictionary) -> void:
	match String(beat.get("kind", "")):
		"line":
			await _line(String(beat.get("speaker", "")), String(beat.get("text", "")),
				String(beat.get("portrait", "")), String(beat.get("expr", "neutral")), false)
		"narrator":
			await _line("", String(beat.get("text", "")), "", "neutral", true)
		"banner":
			await _banner(String(beat.get("text", "")), String(beat.get("sub", "")))
		"fade":
			await _fade_to(String(beat.get("to", "black")), float(beat.get("time", 0.6)))
		"flash":
			await _flash_white(float(beat.get("time", 0.4)))
		"wait":
			await _wait(float(beat.get("time", 0.8)))
		"sfx":
			Audio.play_sfx(String(beat.get("name", "ui_confirm")), 0.03, 0.9, "Cinematics")
		"shake":
			_shake(float(beat.get("strength", 6.0)), float(beat.get("time", 0.6)))
		"camera":
			await _camera(float(beat.get("zoom", 1.0)),
				Vector2(float(beat.get("offset_x", 0)), float(beat.get("offset_y", 0))),
				float(beat.get("time", 1.0)))
		"weather":
			var weather: Node = _ctx.get("weather", null)
			if weather != null and is_instance_valid(weather):
				weather.set_weather(String(beat.get("value", "clear")))
		"music":
			Audio.play_music(String(beat.get("name", "explore")), 1.2, 1)
		"power":
			Game.unlock_power(String(beat.get("id", "")))
			Audio.play_sfx("spark", 0.03, 0.9, "Cinematics")
		"heal":
			Game.player_health = Game.player_max_health
		"chapter":
			Game.start_chapter(int(beat.get("num", Game.chapter)))
		"heartbeat":
			await _heartbeat(float(beat.get("time", 3.0)))
		_:
			pass


func _line(speaker: String, text: String, portrait: String, expr: String,
		narrator: bool) -> void:
	_panel.modulate.a = 1.0
	_speaker.text = speaker
	_speaker.visible = speaker != ""
	_body.text = text
	_body.modulate = Color(0.86, 0.88, 0.94) if narrator else Color(1, 1, 1)
	_body.visible_characters = 0
	_reveal_time = 0.0
	_revealing = true
	_advance = false
	_hint.visible = false
	_portrait.visible = portrait != ""
	if portrait != "":
		var path := "res://assets/art/portraits/%s_%s.png" % [portrait, expr]
		if not ResourceLoader.exists(path):
			path = "res://assets/art/portraits/%s_neutral.png" % portrait
		_portrait.texture = load(path) if ResourceLoader.exists(path) else null
	var tw := create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, 0.18)
	await tw.finished
	while _revealing and not _skipped:
		await get_tree().process_frame
		_reveal_time += get_process_delta_time()
		var total := _body.get_total_character_count()
		_body.visible_characters = mini(total, int(_reveal_time * 52.0))
		if _body.visible_characters >= total:
			_revealing = false
	_body.visible_characters = -1
	_hint.visible = true
	while not _advance and not _skipped:
		await get_tree().process_frame
	_advance = false
	_hint.visible = false


func _banner(title: String, sub: String) -> void:
	_banner_top.text = title
	_banner_sub.text = sub
	var tw := create_tween()
	tw.tween_property(_banner_box, "modulate:a", 1.0, 0.5)
	await tw.finished
	await _wait(1.5)
	var out := create_tween()
	out.tween_property(_banner_box, "modulate:a", 0.0, 0.6)
	await out.finished


func _fade_to(mode: String, time: float) -> void:
	var target := 1.0 if mode == "black" else 0.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", target, maxf(0.05, time))
	await tw.finished


func _flash_white(time: float) -> void:
	var reduce := false
	var game := get_node_or_null("/root/Game")
	if game != null:
		reduce = bool(game.get("reduce_flashes"))
	_flash.color.a = 0.33 if reduce else 0.95
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, maxf(0.05, time))
	await tw.finished


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not _skipped:
		await get_tree().process_frame
		t += get_process_delta_time()


func _shiver(strength: float) -> void:
	var camera: Node = _ctx.get("camera", null)
	if camera != null and is_instance_valid(camera) and camera.has_method("shake"):
		camera.call("shake", strength, 0.4)


func _shake(strength: float, time: float) -> void:
	_shiver(strength)
	await _wait(time)


func _camera(zoom: float, offset: Vector2, time: float) -> void:
	var camera: Node = _ctx.get("camera", null)
	if camera == null or not is_instance_valid(camera):
		await _wait(time)
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(camera, "zoom", Vector2(zoom, zoom), time)
	tw.tween_property(camera, "offset", offset, time)
	await tw.finished


func _heartbeat(seconds: float) -> void:
	Audio.play_music("storm", 0.6, 1)
	var elapsed := 0.0
	while elapsed < seconds and not _skipped:
		Audio.play_sfx("heartbeat", 0.0, 0.8, "Cinematics")
		_shiver(1.4)
		await _wait(1.1)
		elapsed += 1.1
