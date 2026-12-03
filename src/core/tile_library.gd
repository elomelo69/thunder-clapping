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
		var cols: int = int(texture.get_width() / TILE)
		var rows: int = int(texture.get_height() / TILE)
		for y in rows:
			for x in cols:
				source.create_tile(Vector2i(x, y))
		tileset.add_source(source, sid)
		sources[key] = sid
		variants[key] = int(info.get("variants", cols))
		sid += 1
	return {"tileset": tileset, "sources": sources, "variants": variants}
