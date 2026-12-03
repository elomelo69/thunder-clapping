class_name PropArt
extends RefCounted
## Loads props.json and creates correctly anchored sprites for world props.

static var _meta: Dictionary = {}
static var _frame_cache: Dictionary = {}


static func meta() -> Dictionary:
	if _meta.is_empty():
		_meta = JSON.parse_string(
			FileAccess.get_file_as_string("res://assets/art/props.json"))
	return _meta


static func info(prop: String) -> Dictionary:
	return meta().get(prop, {})


static func make_node(prop: String, variant: int = 0) -> Node2D:
	var data := info(prop)
	if data.is_empty():
		var fallback := Sprite2D.new()
		return fallback
	var frames := int(data.get("frames", 1))
	var size: Array = data.get("size", [32, 32])
	var origin: Array = data.get("origin", [size[0] / 2, size[1]])
	var node: Node2D
	if frames > 1:
		var anim := AnimatedSprite2D.new()
		anim.sprite_frames = _frames(prop, frames)
		anim.centered = false
		anim.offset = Vector2(-float(origin[0]), -float(origin[1]))
		anim.animation = "anim"
		anim.play()
		anim.speed_scale = 1.0
		node = anim
	else:
		var spr := Sprite2D.new()
		spr.texture = load("res://assets/art/props/%s_%d.png" % [prop, variant]) \
			if frames == 1 and ResourceLoader.exists("res://assets/art/props/%s_%d.png" % [prop, variant]) \
			else load("res://assets/art/props/%s.png" % prop)
		spr.centered = false
		spr.position = Vector2(-float(origin[0]), -float(origin[1]))
		node = spr
	node.name = "Art"
	return node


static func _frames(prop: String, count: int) -> SpriteFrames:
	var key := "%s|%d" % [prop, count]
	if _frame_cache.has(key):
		return _frame_cache[key]
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("anim")
	frames.set_animation_speed("anim", 3.0)
	frames.set_animation_loop("anim", true)
	for i in count:
		var path := "res://assets/art/props/%s_%d.png" % [prop, i]
		if ResourceLoader.exists(path):
			frames.add_frame("anim", load(path))
	_frame_cache[key] = frames
	return frames
