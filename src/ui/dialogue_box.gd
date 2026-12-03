class_name DialogueBox
extends CanvasLayer
## Typewriter dialogue. `run()` is awaitable so story beats can be sequenced.

signal finished
signal advanced

var _panel: PanelContainer
var _speaker: Label
var _text: Label
var _hint: Label
var _active := false
var _revealing := false
var _char_timer := 0.0


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.get_theme()
	add_child(root)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.04, 0.25)
	shade.position = Vector2(0, 236)
	shade.size = Vector2(640, 124)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)

	_panel = PanelContainer.new()
	_panel.position = Vector2(28, 248)
	_panel.size = Vector2(584, 96)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_panel.add_child(vbox)
	_speaker = UITheme.label("", 8, UITheme.GOLD)
	vbox.add_child(_speaker)
	_text = UITheme.label("", 8, UITheme.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(560, 46)
	vbox.add_child(_text)
	_hint = UITheme.label("[E] continue", 8, UITheme.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vbox.add_child(_hint)


func _process(delta: float) -> void:
	if not _active or not _revealing:
		return
	_char_timer += delta
	var total := _text.get_total_character_count()
	_text.visible_characters = mini(total, int(_char_timer * 58.0))
	if _text.visible_characters >= total:
		_revealing = false
		_hint.visible = true


func run(speaker: String, lines: Array) -> void:
	if lines.is_empty():
		return
	_active = true
	visible = true
	_hint.visible = false
	for i in lines.size():
		_show_line(speaker, String(lines[i]))
		await advanced
	_speaker.text = ""
	_active = false
	visible = false
	finished.emit()


func _show_line(speaker: String, line: String) -> void:
	_speaker.text = speaker
	_speaker.visible = speaker != ""
	_text.text = line
	_text.visible_characters = 0
	_char_timer = 0.0
	_revealing = true
	_hint.visible = false
	Audio.play_sfx("ui_move", 0.1, 0.3)


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	var pressed := event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	var total := _text.get_total_character_count()
	if _revealing and _text.visible_characters < total:
		_text.visible_characters = total
		_revealing = false
		_hint.visible = true
		return
	advanced.emit()
