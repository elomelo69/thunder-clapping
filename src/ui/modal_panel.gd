class_name ModalPanel
extends CanvasLayer
## Base class for equippable, pause-style panels (shop, crafting, guild...).

signal closed

var _frame: PanelContainer
var _title: Label
var _content: VBoxContainer
var _hint: Label


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.get_theme()
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.05, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	_frame = PanelContainer.new()
	_frame.position = Vector2(70, 26)
	_frame.size = Vector2(500, 308)
	root.add_child(_frame)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_frame.add_child(vbox)
	_title = UITheme.label("", 16, UITheme.GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_title)
	var sep := ColorRect.new()
	sep.color = Color(0.5, 0.42, 0.34, 0.7)
	sep.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(sep)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 4)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_content)
	_hint = UITheme.label("[Esc] close", 8, UITheme.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vbox.add_child(_hint)
	_build()


func _build() -> void:
	pass


func open() -> void:
	visible = true
	get_tree().paused = true
	_refresh()


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _refresh() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_sfx("ui_back", 0.05, 0.6)
		close()


func _clear_content() -> void:
	for child in _content.get_children():
		child.queue_free()
		_content.remove_child(child)


func _add_row(parent: Node, text: String, color: Color = UITheme.INK) -> Label:
	var l := UITheme.label(text, 8, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func _add_scroll() -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box
