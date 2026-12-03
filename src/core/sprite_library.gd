class_name SpriteLibrary
extends RefCounted
## Builds SpriteFrames from the generated sprite sheets + JSON metadata.

static var _cache: Dictionary = {}


static func build(sheet_name: String) -> SpriteFrames:
	if _cache.has(sheet_name):
		return _cache[sheet_name]
	var base := "res://assets/sprites/" + sheet_name
	var texture: Texture2D = load(base + ".png")
	var meta: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(base + ".json"))
	var frame_size := int(meta.get("size", 48))
	var directions: Array = meta["directions"]
	var animations: Array = meta["animations"]

	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for ai in animations.size():
		var anim: Dictionary = animations[ai]
		var anim_name := String(anim["name"])
		for di in directions.size():
			var key := "%s_%s" % [anim_name, String(directions[di])]
			frames.add_animation(key)
			frames.set_animation_speed(key, float(anim["fps"]))
			frames.set_animation_loop(key, bool(anim["loop"]))
			var row := di * animations.size() + ai
			for f in int(anim["frames"]):
				var atlas := AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = Rect2(f * frame_size, row * frame_size,
					frame_size, frame_size)
				frames.add_frame(key, atlas)
	_cache[sheet_name] = frames
	return frames


static func frame_size(sheet_name: String) -> int:
	var base := "res://assets/sprites/" + sheet_name
	if not FileAccess.file_exists(base + ".json"):
		return 48
	var meta: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(base + ".json"))
	return int(meta.get("size", 48))


static func sprite_offset(sheet_name: String) -> Vector2:
	var size := frame_size(sheet_name)
	return Vector2(0.0, float(size) * 0.5 - float(size - 5))


static func dir_name(v: Vector2) -> String:
	if v.length() < 0.01:
		return "s"
	var ang := rad_to_deg(v.angle())
	var idx := int(round(ang / 45.0))
	match idx:
		0:
			return "e"
		1:
			return "se"
		2:
			return "s"
		3:
			return "sw"
		4, -4:
			return "w"
		-3:
			return "nw"
		-2:
			return "n"
		-1:
			return "ne"
	return "s"
