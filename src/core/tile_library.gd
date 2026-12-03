class_name TileLibrary
extends RefCounted
## Builds the TileSet used by the terrain layers from the generated atlas PNGs.

const TILE := 32

static func build() -> Dictionary:
	var meta: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://assets/art/tiles.json"))
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(TILE, TILE)
	var sources: Dictionary = {}
	var variants: Dictionary = {}
	var sid := 0
	for key: String in ["grass", "dirt", "stone", "water", "foam", "fringe", "cliff", "planks"]:
		if not meta.has(key):
			continue
		var info: Dictionary = meta[key]
		var texture: Texture2D = load("res://assets/art/" + String(info["file"]))
		var source := TileSetAtlasSource.new()
		source.texture = texture
		source.texture_region_size = Vector2i(TILE, TILE)
		var cols: int = floori(float(texture.get_width()) / float(TILE))
		var rows: int = floori(float(texture.get_height()) / float(TILE))
		for y in rows:
			for x in cols:
				if key == "water" and cols >= 2 and y == 0 and x > 0:
					continue
				source.create_tile(Vector2i(x, y))
		if key == "water" and cols >= 2:
			var coords := Vector2i(0, 0)
			source.set_tile_animation_frames_count(coords, cols)
			for frame in cols:
				source.set_tile_animation_frame_duration(coords, frame, 0.32)
			source.set_tile_animation_speed(coords, 1.0)
		tileset.add_source(source, sid)
		sources[key] = sid
		variants[key] = int(info.get("variants", cols))
		sid += 1
	return {"tileset": tileset, "sources": sources, "variants": variants}
