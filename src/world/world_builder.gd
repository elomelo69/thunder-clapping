class_name WorldBuilder
extends RefCounted
## Builds the Ashmara region: village plaza, farm field, forest and pond.
## Data-driven so new regions can reuse the same builder with other layouts.

const W := 80
const H := 56
const TILE := 32

const GRASS := 0
const DIRT := 1
const STONE := 2
const WATER := 3
const FOREST := 4

const PLOT_SCENE := preload("res://src/world/farm_plot.tscn")
const RESOURCE_SCENE := preload("res://src/world/resource_node.tscn")

var ground: TileMapLayer
var overlay: TileMapLayer
var entities: Node2D
var rng := RandomNumberGenerator.new()
var terrain: PackedByteArray
var blocked: PackedByteArray
var path_cells: PackedByteArray
## Cells kept clear of scenery: spawn clearings, the opening escort corridor
## and every mandatory interaction. Reserved before vegetation is scattered,
## so a protected route can never grow a tree after the fact.
var reserved: PackedByteArray
var tileset_data: Dictionary
var plots: Array[FarmPlot] = []
var anchors: Dictionary = {}
var buildings: Array[Node2D] = []


func _idx(x: int, y: int) -> int:
	return y * W + x


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H


func build(ground_layer: TileMapLayer, overlay_layer: TileMapLayer, entity_root: Node2D) -> void:
	ground = ground_layer
	overlay = overlay_layer
	entities = entity_root
	rng.seed = 20261203
	terrain = PackedByteArray()
	terrain.resize(W * H)
	blocked = PackedByteArray()
	blocked.resize(W * H)
	path_cells = PackedByteArray()
	path_cells.resize(W * H)
	reserved = PackedByteArray()
	reserved.resize(W * H)

	tileset_data = TileLibrary.build()
	ground.tile_set = tileset_data["tileset"]
	overlay.tile_set = tileset_data["tileset"]

	_paint_base()
	_paint_forest()
	_paint_village()
	_paint_paths()
	_paint_pond(58, 19, 4.6)
	_draw_ground()
	_draw_edges()
	_build_water_collision()
	_build_borders()
	_place_landmarks()
	_build_farm()
	_reserve_pens()
	_decorate_village()
	_decorate_pond()
	# Reserve every protected cell before the vegetation pass runs. The old
	# order scattered trees first and only then marked the spawn clearings,
	# which is why canopies could swallow the awakening spot and the road.
	_reserve_spawn_clearings()
	_reserve_escort_corridor()
	_scatter_vegetation()
	_clear_reserved()


# ------------------------------------------------------------------ terrain
func _paint_base() -> void:
	for y in H:
		for x in W:
			terrain[_idx(x, y)] = GRASS


func _paint_forest() -> void:
	for y in H:
		for x in W:
			if x > 43:
				var n := sin(x * 0.42) * cos(y * 0.31) + sin((x + y) * 0.17)
				if n > -0.35:
					terrain[_idx(x, y)] = FOREST
			if y < 3:
				terrain[_idx(x, y)] = FOREST


func _paint_village() -> void:
	# packed-earth around the well and market, grass everywhere else
	_stamp_disc(27.5, 33.5, 2.9, DIRT)
	_stamp_disc(24, 31, 1.8, DIRT)
	_stamp_disc(30, 35, 1.9, DIRT)
	_stamp_disc(34.5, 26, 2.1, DIRT)
	_stamp_disc(27, 33, 1.9, STONE)
	for y in range(21, 25):
		for x in range(33, 37):
			terrain[_idx(x, y)] = STONE
	# farm track down the west side
	for y in range(35, 45):
		for x in range(18 + int(sin(y * 0.5) * 1.0), 21):
			terrain[_idx(x, y)] = DIRT
	_worn_edges()


func _stamp_disc(cx: float, cy: float, radius: float, kind: int) -> void:
	var r := int(ceil(radius))
	for y in range(int(cy) - r, int(cy) + r + 1):
		for x in range(int(cx) - r, int(cx) + r + 1):
			if not in_bounds(x, y):
				continue
			var d := Vector2(x - cx, y - cy).length()
			if d <= radius:
				if terrain[_idx(x, y)] != WATER:
					terrain[_idx(x, y)] = kind


func _paint_paths() -> void:
	var pts := [
		Vector2(31, 32), Vector2(40, 32), Vector2(47, 33), Vector2(53, 36),
		Vector2(60, 40), Vector2(66, 43), Vector2(69, 45),
	]
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var steps := int(a.distance_to(b) * 3.0)
		for s in steps + 1:
			var p := a.lerp(b, float(s) / float(maxi(1, steps)))
			_stamp_disc(p.x, p.y, 1.45, DIRT)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var xx := int(p.x) + dx
					var yy := int(p.y) + dy
					if in_bounds(xx, yy):
						path_cells[_idx(xx, yy)] = 1
	# farm path from the plaza
	for i in 12:
		var t := i / 11.0
		var p := Vector2(24, 35).lerp(Vector2(19, 44), t)
		_stamp_disc(p.x, p.y, 1.25, DIRT)
		path_cells[_idx(int(p.x), int(p.y))] = 1
	# A light second pass roughens the road edges once every path exists.
	_worn_edges(0.26, 0.12, 0.1)
	# Paved forecourt and processional way up to the guild steps. Stamped last
	# so the laid stone stays solid instead of eroding into scattered mounds.
	_stamp_disc(34.5, 26.6, 3.6, STONE)
	_stamp_disc(34.5, 27.8, 2.4, STONE)
	for i in 11:
		var t2 := i / 10.0
		var q := Vector2(28.5, 32.5).lerp(Vector2(34.5, 27.6), t2)
		_stamp_disc(q.x, q.y, 1.9, STONE)
		path_cells[_idx(int(q.x), int(q.y))] = 1


func _worn_edges(p_high: float = 0.4, p_low: float = 0.2, p_diag: float = 0.18) -> void:
	# break up straight tile boundaries so paths read as worn earth
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var idx := _idx(x, y)
			if terrain[idx] != DIRT and terrain[idx] != STONE:
				continue
			var grass_neighbours := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dy == 0:
						continue
					if terrain[_idx(x + dx, y + dy)] == GRASS \
							or terrain[_idx(x + dx, y + dy)] == FOREST:
						grass_neighbours += 1
			# A corner-only check erodes the harsh 90-degree steps where a path
			# meets the field; without it the road reads as pasted rectangles.
			var diagonal := false
			for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				if in_bounds(x + d.x, y + d.y) \
						and terrain[_idx(x + d.x, y + d.y)] in [GRASS, FOREST]:
					diagonal = true
					break
			if grass_neighbours >= 2 and rng.randf() < p_high:
				terrain[idx] = GRASS
			elif grass_neighbours >= 1 and rng.randf() < p_low:
				terrain[idx] = GRASS
			elif diagonal and rng.randf() < p_diag:
				terrain[idx] = GRASS


func _paint_pond(cx: int, cy: int, radius: float) -> void:
	for y in range(cy - 7, cy + 8):
		for x in range(cx - 8, cx + 9):
			if not in_bounds(x, y):
				continue
			var d := Vector2(x - cx, (y - cy) * 1.25).length()
			if d <= radius:
				terrain[_idx(x, y)] = WATER
				path_cells[_idx(x, y)] = 1
			elif d <= radius + 0.9:
				path_cells[_idx(x, y)] = 1


func _draw_ground() -> void:
	var src: Dictionary = tileset_data["sources"]
	var variants: Dictionary = tileset_data["variants"]
	for y in H:
		for x in W:
			var t := terrain[_idx(x, y)]
			match t:
				GRASS:
					ground.set_cell(Vector2i(x, y), int(src["grass"]),
						Vector2i(rng.randi_range(0, 5), 0))
				FOREST:
					ground.set_cell(Vector2i(x, y), int(src["grass"]),
						Vector2i(rng.randi_range(0, 1) if rng.randf() < 0.25 else rng.randi_range(6, 7), 0))
				DIRT:
					ground.set_cell(Vector2i(x, y), int(src["dirt"]),
						Vector2i(rng.randi_range(0, int(variants["dirt"]) - 1), 0))
				STONE:
					ground.set_cell(Vector2i(x, y), int(src["stone"]),
						Vector2i(rng.randi_range(0, int(variants["stone"]) - 1), 0))
				WATER:
					ground.set_cell(Vector2i(x, y), int(src["water"]),
						Vector2i(0, 0))


func _draw_edges() -> void:
	var src: Dictionary = tileset_data["sources"]
	for y in H:
		for x in W:
			var t := terrain[_idx(x, y)]
			if t == WATER:
				# foam on the side facing land
				if in_bounds(x, y - 1) and terrain[_idx(x, y - 1)] != WATER:
					overlay.set_cell(Vector2i(x, y), int(src["foam"]), Vector2i(0, 0))
				elif in_bounds(x, y + 1) and terrain[_idx(x, y + 1)] != WATER:
					overlay.set_cell(Vector2i(x, y), int(src["foam"]), Vector2i(1, 0))
				elif in_bounds(x - 1, y) and terrain[_idx(x - 1, y)] != WATER:
					overlay.set_cell(Vector2i(x, y), int(src["foam"]), Vector2i(2, 0))
				elif in_bounds(x + 1, y) and terrain[_idx(x + 1, y)] != WATER:
					overlay.set_cell(Vector2i(x, y), int(src["foam"]), Vector2i(3, 0))
			elif t == GRASS or t == FOREST:
				# grass overhang onto neighbouring dirt cells
				var side := -1
				if in_bounds(x, y + 1) and terrain[_idx(x, y + 1)] in [DIRT, STONE]:
					side = 1
				elif in_bounds(x, y - 1) and terrain[_idx(x, y - 1)] in [DIRT, STONE]:
					side = 0
				elif in_bounds(x + 1, y) and terrain[_idx(x + 1, y)] in [DIRT, STONE]:
					side = 3
				elif in_bounds(x - 1, y) and terrain[_idx(x - 1, y)] in [DIRT, STONE]:
					side = 2
				if side >= 0 and rng.randf() < 0.95:
					overlay.set_cell(Vector2i(x, y), int(src["fringe"]), Vector2i(side, 0))


func _build_water_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "WaterCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	entities.add_child(body)
	for y in H:
		var run_start := -1
		for x in W + 1:
			var is_water := x < W and terrain[_idx(x, y)] == WATER
			if is_water and run_start < 0:
				run_start = x
			elif not is_water and run_start >= 0:
				var width := x - run_start
				var shape := CollisionShape2D.new()
				var rect := RectangleShape2D.new()
				rect.size = Vector2(width * TILE, TILE)
				shape.shape = rect
				shape.position = Vector2((run_start + width * 0.5) * TILE, (y + 0.5) * TILE)
				body.add_child(shape)
				run_start = -1


func _build_borders() -> void:
	var body := StaticBody2D.new()
	body.name = "WorldBounds"
	body.collision_layer = 1
	body.collision_mask = 0
	entities.add_child(body)
	var thin := 8.0
	var dims := [
		Vector2(W * TILE * 0.5, -thin * 0.5), Vector2(W * TILE, thin),
		Vector2(W * TILE * 0.5, H * TILE + thin * 0.5), Vector2(W * TILE, thin),
		Vector2(-thin * 0.5, H * TILE * 0.5), Vector2(thin, H * TILE),
		Vector2(W * TILE + thin * 0.5, H * TILE * 0.5), Vector2(thin, H * TILE),
	]
	for i in range(0, dims.size(), 2):
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = dims[i + 1]
		shape.shape = rect
		shape.position = dims[i]
		body.add_child(shape)


# -------------------------------------------------------------------- props
func tile_pos(tx: float, ty: float) -> Vector2:
	return Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)


func _mark_blocked(name: String, tx: float, ty: float) -> void:
	var data := PropArt.info(name)
	if data.is_empty():
		return
	var size: Array = data.get("size", [32, 32])
	var origin: Array = data.get("origin", [16, 32])
	var left := int((tx * TILE + TILE * 0.5 - float(origin[0])) / TILE)
	var right := int((tx * TILE + TILE * 0.5 - float(origin[0]) + float(size[0])) / TILE)
	var bottom := int(ty)
	var top := int((ty * TILE + TILE * 0.5 - float(origin[1])) / TILE)
	for yy in range(top, bottom + 1):
		for xx in range(left, right + 1):
			if in_bounds(xx, yy):
				blocked[_idx(xx, yy)] = 1


func add_prop(name: String, tx: float, ty: float, variant: int = 0,
		collide: bool = true) -> Node2D:
	var data := PropArt.info(name)
	if data.is_empty():
		return null
	var node := Node2D.new()
	node.name = name.capitalize()
	node.position = tile_pos(tx, ty)
	entities.add_child(node)

	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/art/fx/shadow.png")
	shadow.modulate = Color(1, 1, 1, 0.5)
	shadow.scale = Vector2(0.9, 0.9)
	if data.has("collision"):
		var col: Array = data["collision"]
		shadow.scale = Vector2(maxf(0.5, float(col[0]) / 26.0), 0.8)
	node.add_child(shadow)

	var art := PropArt.make_node(name, variant)
	node.add_child(art)

	if collide and data.has("collision"):
		var col: Array = data["collision"]
		var w := float(col[0])
		var h := float(col[1])
		if w > 0 and h > 0:
			var body := StaticBody2D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(w, h)
			shape.shape = rect
			shape.position = Vector2(float(col[2]), float(col[3]))
			body.add_child(shape)
			node.add_child(body)
		_mark_blocked(name, tx, ty)

	if bool(data.get("occluder", false)):
		var occ := LightOccluder2D.new()
		var poly := OccluderPolygon2D.new()
		var s: Array = data.get("size", [32, 32])
		var o: Array = data.get("origin", [16, 32])
		var half := float(s[0]) * 0.28
		var top_y := -float(o[1]) + float(s[1]) * 0.35
		poly.polygon = PackedVector2Array([
			Vector2(-half, top_y), Vector2(half, top_y),
			Vector2(half, -2), Vector2(-half, -2)])
		occ.occluder = poly
		node.add_child(occ)

	if data.has("light"):
		var l: Array = data["light"]
		var light := PointLight2D.new()
		light.texture = load("res://assets/art/fx/light.png")
		light.color = Color(float(l[0]), float(l[1]), float(l[2]))
		light.energy = float(l[3])
		light.texture_scale = 1.6
		light.position = Vector2(0, -30)
		node.add_child(light)

	if name.begins_with("hut") or name == "guild_hall":
		buildings.append(node)
	return node


func _place_landmarks() -> void:
	anchors["farm_house"] = tile_pos(17, 36)
	add_prop("hut_0", 19, 34)
	add_prop("hut_1", 24, 30)
	add_prop("hut_2", 33, 39)
	var guild := add_prop("guild_hall", 34, 23)
	anchors["guild"] = tile_pos(34, 23)
	anchors["guild_door"] = tile_pos(34, 23) + Vector2(0, -54)
	add_prop("market_stall", 29, 34)
	anchors["market"] = tile_pos(29, 34) + Vector2(0, -24)
	add_prop("notice_board", 25, 36)
	anchors["board"] = tile_pos(25, 36) + Vector2(0, -18)
	add_prop("workbench", 21, 39)
	anchors["workbench"] = tile_pos(21, 39) + Vector2(0, -10)
	add_prop("kitchen", 31, 41)
	anchors["kitchen"] = tile_pos(31, 41) + Vector2(0, -12)
	add_prop("forge", 37, 41)
	anchors["forge"] = tile_pos(37, 41) + Vector2(0, -12)
	anchors["home_door"] = tile_pos(19.6, 37.2)
	add_prop("well", 25.6, 32.6)
	add_prop("campfire", 35, 34)
	add_prop("banner", 31, 22)
	add_prop("banner", 38, 23)
	add_prop("scarecrow", 15, 43)
	add_prop("fence", 12, 40, 0, false)
	add_prop("fence", 12, 41, 0, false)
	add_prop("crate", 30, 34)
	add_prop("barrel", 31, 35)
	add_prop("lantern", 22, 32)
	add_prop("lantern", 37, 36)
	add_prop("fence", 18, 41, 0, false)
	add_prop("flowers", 29, 36, 0, false)
	add_prop("bush", 33, 36, 1)
	add_prop("grass", 22, 36, 2, false)
	anchors["player_house"] = tile_pos(25, 35)
	if guild != null:
		guild.name = "GuildHall"
	# Phase 6 expedition entrances. Anchors are set even if the prop art is
	# missing so an interaction can never silently disappear from the map.
	add_prop("cave_mouth", 48, 13)
	anchors["cave_mouth"] = tile_pos(48, 14.8)
	add_prop("ruin_arch", 74, 25)
	anchors["ruin_arch"] = tile_pos(74, 26.6)
	add_prop("barrow_gate", 8, 20)
	anchors["barrow_gate"] = tile_pos(8, 21.6)
	add_prop("shrine", 52, 27)
	anchors["shrine"] = tile_pos(52, 28.2)
	anchors["pond_reeds"] = tile_pos(61.6, 16.4)
	add_prop("sign", 45, 14, 0, false)
	add_prop("sign", 71, 26, 0, false)
	add_prop("lantern", 47, 16)
	add_prop("lantern", 74, 28)


func _decorate_village() -> void:
	# Seating and planters make the plaza somewhere people linger.
	add_prop("bench", 26, 31, 0, false)
	add_prop("bench", 32, 37, 0, false)
	add_prop("bench", 37, 27, 0, false)
	add_prop("flowerbox", 21, 34, 0, false)
	add_prop("flowerbox", 31, 40, 0, false)
	add_prop("flowerbox", 39, 30, 0, false)
	add_prop("wood_stack", 17, 38)
	add_prop("wood_stack", 34, 41)
	add_prop("crate", 30, 33)
	add_prop("crate", 30.8, 33.2, 0, false)
	add_prop("barrel", 32, 34)
	add_prop("barrel", 23, 37)
	add_prop("sign", 43, 31, 0, false)
	add_prop("sign", 22, 30, 0, false)
	# Lantern posts follow the roads so the village has a lit spine at night.
	for spot: Vector2 in [
		Vector2(23, 33), Vector2(31, 32.2), Vector2(37, 33.6), Vector2(36, 30),
		Vector2(24, 29), Vector2(38, 38), Vector2(43, 33.2), Vector2(49, 34.4),
		Vector2(55, 37), Vector2(61, 40.6), Vector2(29, 27.4),
	]:
		add_prop("lantern", spot.x, spot.y)
	# Post-and-rail fences frame the plaza without walling the player in.
	for i in 5:
		add_prop("fence", 20 + i * 2.2, 41.4, 0, false)
		add_prop("fence", 36 + i * 2.2, 21.4, 0, false)
	for i in 3:
		add_prop("fence", 17.4, 30 + i * 2.2, 0, false)
		add_prop("fence", 40.4, 34 + i * 2.2, 0, false)
	add_prop("gate", 13, 42, 0, false)
	# Market goods spill onto the ground between the stalls.
	add_prop("barrel", 27, 37, 0, false)
	add_prop("crate", 25, 36.6, 0, false)
	add_prop("barrel", 26.2, 37.4, 0, false)


func _decorate_pond() -> void:
	# Reeds, rocks and lily pads soften the shoreline.
	for spot: Vector2 in [
		Vector2(53, 19), Vector2(54, 16), Vector2(63, 18), Vector2(64, 21),
		Vector2(55, 24), Vector2(61, 25), Vector2(57, 15), Vector2(66, 23),
	]:
		add_prop("fern", spot.x, spot.y, 1, false)
	for spot: Vector2 in [
		Vector2(52, 21), Vector2(65, 20), Vector2(56, 25), Vector2(63, 26),
	]:
		add_prop("rock_small", spot.x, spot.y, 0, false)
	for spot: Vector2 in [
		Vector2(56, 19), Vector2(61, 21), Vector2(59, 23), Vector2(53, 17),
	]:
		add_prop("flowers", spot.x, spot.y, 0, false)
	add_prop("bush", 51, 25, 2)
	add_prop("bush", 66, 16, 0)


func _build_farm() -> void:
	# Two fields: the original fourteen plots and the southern field bought
	# from the house. Locked plots stay visible so expansion reads as progress.
	for row_data: Array in [[45, 0], [46, 0], [48, 1], [49, 1]]:
		for x in range(14, 21):
			var plot := PLOT_SCENE.instantiate() as FarmPlot
			if plot == null:
				continue
			var row_y := int(row_data[0])
			plot.name = "Plot_%d_%d" % [x, row_y]
			plot.expansion = int(row_data[1])
			plot.position = tile_pos(x, row_y)
			entities.add_child(plot)
			plot.setup("%d_%d" % [x, row_y])
			plots.append(plot)
			blocked[_idx(x, row_y)] = 1


func _scatter_vegetation() -> void:
	var tree_spots: Array = []
	for y in H:
		for x in W:
			var idx := _idx(x, y)
			if blocked[idx] == 1 or path_cells[idx] == 1 or reserved[idx] == 1:
				continue
			if terrain[idx] == WATER or terrain[idx] == STONE:
				continue
			var in_village := x >= 18 and x <= 40 and y >= 26 and y <= 42
			var in_guild_yard := x >= 28 and x <= 41 and y >= 16 and y <= 27
			var in_farm := x >= 10 and x <= 24 and y >= 43 and y <= 50
			var near_start := Vector2(x, y).distance_to(Vector2(69, 45)) < 4.5
			# Keep the pond shore open so the water reads instead of vanishing
			# behind a wall of canopies.
			var near_pond := Vector2(x, y).distance_to(Vector2(58, 19)) < 7.0
			var roll := rng.randf()
			if in_village or in_guild_yard or in_farm or near_start:
				if terrain[idx] == DIRT or terrain[idx] == STONE:
					continue
				if roll < 0.10:
					add_prop("grass", x, y, rng.randi_range(0, 3), false)
				elif roll < 0.14:
					add_prop("flowers", x, y, 0, false)
				elif roll < 0.17:
					add_prop("bush", x, y, rng.randi_range(0, 3))
				elif roll < 0.19:
					add_prop("fern", x, y, rng.randi_range(0, 3), false)
				continue
			if terrain[idx] == FOREST:
				if roll < 0.13 and not near_pond:
					_add_tree(x, y)
				elif roll < 0.32:
					add_prop("bush", x, y, rng.randi_range(0, 3))
				elif roll < 0.35:
					_add_herb(x, y)
				elif roll < 0.40:
					add_prop("fern", x, y, rng.randi_range(0, 3), false)
				elif roll < 0.47:
					add_prop("rock_small", x, y)
				elif roll < 0.53:
					add_prop("mushroom", x, y, 0, false)
				elif roll < 0.62:
					add_prop("grass", x, y, rng.randi_range(0, 3), false)
			else:
				if roll < 0.035:
					_add_tree(x, y)
				elif roll < 0.12:
					add_prop("bush", x, y, rng.randi_range(0, 3))
				elif roll < 0.2:
					add_prop("grass", x, y, rng.randi_range(0, 3), false)
				elif roll < 0.235:
					add_prop("flowers", x, y, 0, false)
				elif roll < 0.26:
					add_prop("rock_small", x, y)
			if roll < 0.2 and x > 45:
				tree_spots.append(Vector2(x, y))
	# framing trees around the pond and the road
	for p: Vector2 in [Vector2(54, 14), Vector2(63, 14), Vector2(54, 24), Vector2(63, 24), Vector2(44, 30), Vector2(44, 36)]:
		_add_tree(int(p.x), int(p.y))
	# A few big trees frame the start clearing for depth, held far enough back
	# that their canopies cannot cover Talukdar or the first stretch of road.
	for p: Vector2 in [Vector2(64, 41), Vector2(76, 46), Vector2(72, 50), Vector2(63, 49)]:
		_add_tree(int(p.x), int(p.y))


func _add_tree(x: int, y: int) -> void:
	if blocked[_idx(x, y)] == 1 or reserved[_idx(x, y)] == 1:
		return
	# A canopy reaches roughly two tiles past its trunk. A tree whose leaves
	# would hang over the escort road or the awakening clearing is refused
	# outright, so the guide can never disappear inside foliage.
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var rx := x + dx
			var ry := y + dy
			if in_bounds(rx, ry) and reserved[_idx(rx, ry)] == 1:
				return
	var node := RESOURCE_SCENE.instantiate() as ResourceNode
	if node == null:
		return
	node.setup(ResourceNode.Kind.TREE, rng.randi_range(0, 3))
	node.position = tile_pos(x, y)
	node.name = "Tree_%d_%d" % [x, y]
	entities.add_child(node)
	blocked[_idx(x, y)] = 1
	# A canopy spans roughly five tiles; reserve that footprint so trees
	# do not fuse into an unreadable wall of leaves.
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if in_bounds(x + dx, y + dy):
				blocked[_idx(x + dx, y + dy)] = 1


func _add_herb(x: int, y: int) -> void:
	if blocked[_idx(x, y)] == 1:
		return
	var node := RESOURCE_SCENE.instantiate() as ResourceNode
	if node == null:
		return
	node.setup(ResourceNode.Kind.HERB, rng.randi_range(0, 1))
	node.position = tile_pos(x, y)
	node.name = "Herb_%d_%d" % [x, y]
	entities.add_child(node)
	blocked[_idx(x, y)] = 1


func _reserve_pens() -> void:
	# Coop, barn and the fishing shore are reserved while the vegetation
	# scatters, then cleared so the player can walk up and interact.
	for pen: Array in [["coop", 23.0, 45.0], ["barn", 23.0, 48.0]]:
		anchors[String(pen[0])] = tile_pos(float(pen[1]), float(pen[2]))
	for spot: Vector2 in [Vector2(23, 45), Vector2(23, 48), Vector2(58, 14),
			Vector2(52.6, 19), Vector2(63.8, 22), Vector2(58, 23.8)]:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var xx := int(spot.x) + dx
				var yy := int(spot.y) + dy
				if in_bounds(xx, yy):
					blocked[_idx(xx, yy)] = 1


func _clear_reserved() -> void:
	for spot: Vector2 in [Vector2(23, 45), Vector2(23, 48), Vector2(58, 14),
			Vector2(52.6, 19), Vector2(63.8, 22), Vector2(58, 23.8)]:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var xx := int(spot.x) + dx
				var yy := int(spot.y) + dy
				if in_bounds(xx, yy):
					blocked[_idx(xx, yy)] = 0


func _reserve_spawn_clearings() -> void:
	# The awakening clearing is deliberately generous: Talukdar stands in it and
	# the camera must be able to show both of them.
	for p: Vector2 in [Vector2(69, 45), Vector2(71, 44), Vector2(34, 32), Vector2(58, 38),
			Vector2(44, 33), Vector2(47, 33), Vector2(30, 33)]:
		var radius := 4 if p == Vector2(69, 45) else 2
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var xx := int(p.x) + dx
				var yy := int(p.y) + dy
				if in_bounds(xx, yy):
					reserved[_idx(xx, yy)] = 1


## The road Talukdar walks. Three tiles wide, reserved before scattering, and
## laid exactly on the painted path so the player can follow it on foot.
func _reserve_escort_corridor() -> void:
	var route: Array = [Vector2(69, 45), Vector2(66, 43), Vector2(60, 40),
		Vector2(53, 36), Vector2(47, 33), Vector2(40, 32), Vector2(33, 32)]
	for i in route.size() - 1:
		var a: Vector2 = route[i]
		var b: Vector2 = route[i + 1]
		var steps := int(a.distance_to(b) * 2.0)
		for s in steps + 1:
			var p := a.lerp(b, float(s) / float(maxi(1, steps)))
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var xx := int(p.x) + dx
					var yy := int(p.y) + dy
					if in_bounds(xx, yy):
						reserved[_idx(xx, yy)] = 1


func is_reserved(tx: int, ty: int) -> bool:
	if not in_bounds(tx, ty):
		return true
	return reserved[_idx(tx, ty)] == 1


func is_blocked(tx: int, ty: int) -> bool:
	if not in_bounds(tx, ty):
		return true
	return blocked[_idx(tx, ty)] == 1
