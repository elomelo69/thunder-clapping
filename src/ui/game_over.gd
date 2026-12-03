class_name GameOverScreen
extends CanvasLayer

signal retry_requested
signal menu_requested


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.get_theme()
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.01, 0.03, 0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var title := UITheme.label("YOU COLLAPSED", 24, UITheme.RED)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 92)
	title.size = Vector2(640, 32)
	root.add_child(title)
	var sub := UITheme.label("The storm is not finished with you yet.", 8, UITheme.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 132)
	sub.size = Vector2(640, 12)
	root.add_child(sub)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(236, 168)
	vbox.size = Vector2(168, 90)
	vbox.add_theme_constant_override("separation", 8)
	root.add_child(vbox)
	var retry := UITheme.button("Return to Village", 164)
	retry.pressed.connect(func() -> void:
		visible = false
		get_tree().paused = false
		Audio.play_sfx("ui_confirm", 0.05, 0.8)
		retry_requested.emit())
	vbox.add_child(retry)
	var menu := UITheme.button("Main Menu", 164)
	menu.pressed.connect(func() -> void:
		visible = false
		get_tree().paused = false
		Audio.play_sfx("ui_back", 0.05, 0.7)
		menu_requested.emit())
	vbox.add_child(menu)


func show_screen() -> void:
	visible = true
	get_tree().paused = true
	for child in get_children():
		if child is Control:
			_grab(child)


func _grab(node: Node) -> void:
	if node is Button:
		(node as Button).grab_focus()
		return
	for c in node.get_children():
		_grab(c)
