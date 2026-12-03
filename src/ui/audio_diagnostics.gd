extends CanvasLayer
## Development-only audio diagnostics overlay (F10, or launch with --audio-diag).
##
## It never exists in a release export: Audio only spawns it in debug builds or
## when the flag is passed. It shows the live mixer graph and offers short,
## guarded previews so a developer can hear one category in isolation.

const UPDATE_SECONDS := 0.2

var _text: Label
var _timer := 0.0


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Hidden until F10 (or --audio-diag asks for it explicitly).
	visible = "--audio-diag" in OS.get_cmdline_user_args()

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.get_theme()
	add_child(root)

	var panel := PanelContainer.new()
	panel.position = Vector2(8, 8)
	panel.custom_minimum_size = Vector2(300, 0)
	root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	panel.add_child(vbox)

	var title := UITheme.label("AUDIO DIAGNOSTICS  [F10]", 8, UITheme.GOLD)
	vbox.add_child(title)
	_text = UITheme.label("", 8, UITheme.INK)
	vbox.add_child(_text)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	vbox.add_child(row)
	for preview: Array in [
		["Combat", _preview_combat],
		["Weather", _preview_weather],
		["Steps", _preview_steps],
		["Ambience", _preview_ambience],
		["Music", _preview_music],
		["Cine", _preview_cinematics],
	]:
		var button := UITheme.button(String(preview[0]), 52)
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(preview[1])
		row.add_child(button)

	var isolate := HBoxContainer.new()
	isolate.add_theme_constant_override("separation", 3)
	vbox.add_child(isolate)
	for pair: Array in [["Music only", "Music"], ["Ambience only", "Ambience"],
			["SFX only", "SFX"]]:
		var button := UITheme.button(String(pair[0]), 94)
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(func() -> void: _isolate(String(pair[1])))
		isolate.add_child(button)
	var all := UITheme.button("Un-isolate", 94)
	all.add_theme_font_size_override("font_size", 8)
	all.pressed.connect(_unisolate)
	isolate.add_child(all)
	_refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = UPDATE_SECONDS
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == KEY_F10:
		visible = not visible
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	if _text == null:
		return
	var info := Audio.audio_summary()
	var peaks: Dictionary = info.get("peaks", {})
	var lines: Array[String] = []
	lines.append("driver %s  %d Hz  buses %d" % [
		String(info.get("driver", "?")), int(info.get("mix_rate", 0)),
		int(info.get("buses", 0))])
	lines.append("music %s (%s)  ambience %s" % [
		String(info.get("music", "-")), String(info.get("transition", "?")),
		String(info.get("ambience", "-"))])
	lines.append("voices %d  positional %d  master %6.1f dBFS" % [
		int(info.get("voices", 0)), int(info.get("positional", 0)),
		float(info.get("master", -200.0))])
	var pools: Dictionary = info.get("pools", {})
	lines.append("pools sfx %d/%d ui %d/%d steps %d/%d" % [
		int(pools.get("sfx", 0)), Audio.SFX_VOICES, int(pools.get("ui", 0)),
		Audio.UI_VOICES, int(pools.get("footsteps", 0)), Audio.STEP_VOICES])
	for bus_name: String in Audio.BUS_ORDER:
		lines.append("%-10s %6.1f dB  %s" % [bus_name, float(peaks.get(bus_name, -200.0)),
			"muted" if AudioServer.is_bus_mute(AudioServer.get_bus_index(bus_name))
			else "%.0f%%" % (db_to_linear(AudioServer.get_bus_volume_db(
				AudioServer.get_bus_index(bus_name))) * 100.0)])
	_text.text = "\n".join(lines)


func _preview_combat() -> void:
	Audio.play_sfx("hit_flesh", 0.03, 0.8)


func _preview_weather() -> void:
	Audio.play_sfx("thunder", 0.03, 0.55)


func _preview_steps() -> void:
	Audio.play_footstep(0, 0.7)


func _preview_ambience() -> void:
	Audio.loop_positional("diag_fire", "campfire", Vector2.ZERO, 400.0, 0.0)


func _preview_music() -> void:
	Audio.play_music("village", 0.4, 5, true)


func _preview_cinematics() -> void:
	Audio.play_sfx("heartbeat", 0.0, 0.8, "Cinematics")


func _isolate(bus_name: String) -> void:
	for other: String in Audio.BUS_ORDER:
		var idx := AudioServer.get_bus_index(other)
		if idx == -1:
			continue
		if not AudioServer.is_bus_mute(idx):
			AudioServer.set_bus_mute(idx, other != bus_name)
	_refresh()


func _unisolate() -> void:
	Audio.apply_volumes()
	_refresh()
