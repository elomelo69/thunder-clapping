class_name CombatFX
extends RefCounted
## Hit-stop, hit sparks, dust, damage numbers and floating text.

static var _frames_cache: Dictionary = {}


static func hitstop(duration: float = 0.055, slow: float = 0.08) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	Engine.time_scale = slow
	tree.create_timer(duration, true, false, true).timeout.connect(
		func() -> void: Engine.time_scale = 1.0)


static func _frames_for(path: String, count: int, size: int, fps: float) -> SpriteFrames:
	if _frames_cache.has(path):
		return _frames_cache[path]
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("fx")
	frames.set_animation_speed("fx", fps)
	frames.set_animation_loop("fx", false)
	var tex: Texture2D = load(path)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * size, 0, size, size)
		frames.add_frame("fx", at)
	_frames_cache[path] = frames
	return frames


static func effect(parent: Node, pos: Vector2, kind: String = "spark",
		flip: bool = false) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var sprite := AnimatedSprite2D.new()
	match kind:
		"spark":
			sprite.sprite_frames = _frames_for("res://assets/art/fx/hit_spark.png", 5, 32, 26.0)
			sprite.scale = Vector2(0.8, 0.8)
		"slash":
			sprite.sprite_frames = _frames_for("res://assets/art/fx/slash.png", 5, 40, 26.0)
		"dust":
			sprite.sprite_frames = _frames_for("res://assets/art/fx/dust.png", 5, 24, 16.0)
		_:
			return
	sprite.position = pos
	sprite.flip_h = flip
	sprite.z_index = 20
	parent.add_child(sprite)
	sprite.play("fx")
	sprite.animation_finished.connect(sprite.queue_free)


static func popup(parent: Node, pos: Vector2, text: String, color: Color = Color(0.98, 0.9, 0.6)) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var label := UITheme.label(text, 8, color)
	label.z_index = 40
	label.position = pos + Vector2(-10, -36)
	parent.add_child(label)
	var tw := label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "position:y", label.position.y - 18.0, 0.6)
	tw.tween_property(label, "modulate:a", 0.0, 0.6)
	tw.chain().tween_callback(label.queue_free)


static func toast_banner(parent: Node, text: String) -> void:
	if parent == null:
		return
	var label := UITheme.label(text, 16, UITheme.GOLD)
	label.position = Vector2(0, 96)
	label.size = Vector2(640, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	label.modulate.a = 0.0
	var tw := label.create_tween()
	tw.tween_property(label, "modulate:a", 1.0, 0.4)
	tw.tween_interval(2.2)
	tw.tween_property(label, "modulate:a", 0.0, 0.6)
	tw.tween_callback(label.queue_free)
