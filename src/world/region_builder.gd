class_name RegionBuilder
extends RefCounted
## Builds one of the Phase 7 regions from its StoryDB entry.
##
## The shared tile library is reused and tinted per zone, so every region
## reads as a different place without a second art pipeline. The builder
## returns the anchors the scene needs (waystone, lore stone, exit, secret,
## puzzle pillars) instead of hard-coding scene nodes.

const W := 48
const H := 34
const TILE := 32

const T_GRASS := 0
const T_DIRT := 1
const T_STONE := 2
const T_WATER := 3

const RESOURCE_SCENE := preload("res://src/world/resource_node.tscn")

var zone := "swamp"
var ground: TileMapLayer
var overlay: TileMapLayer
var entities: Node2D
var rng := RandomNumberGenerator.new()
var terrain: PackedByteArray
var blocked: PackedByteArray
var tile_data: Dictionary
var anchors: Dictionary = {}
var props: Array[Node2D] = []
var region_id := ""


func _idx(x: int, y: int) -> int:
	return y * W + x


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H


func tile_pos(tx: float, ty: float) -> Vector2:
	return Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)


func build(region: String, ground_layer: TileMapLayer, overlay_layer: TileMapLayer,
		entity_root: Node2D) -> Dictionary:
	region_id = region
	var data := StoryDB.region(region)
	zone = String(data.get("zone", "swamp"))
	ground = ground_layer
	overlay = overlay_layer
	entities = entity_root
	rng.seed = 8000 + int(data.get("order", 0)) * 137
	terrain = PackedByteArray()
	terrain.resize(W * H)
	blocked = PackedByteArray()
	blocked.resize(W * H)

	tile_data = TileLibrary.build()
	ground.tile_set = tile_data["tileset"]
	overlay.tile_set = tile_data["tileset"]
	ground.modulate = Color(1, 1, 1)
	overlay.modulate = Color(1, 1, 1)

	_paint_base()
	match zone:
		"swamp":
			_paint_swamp()
		"frost":
			_paint_frost()
		"ember":
			_paint_ember()
		"ruins":
			_paint_ruins()
		"city":
			_paint_city()
		_:
			_paint_forest_clearing()
	_paint_trail()
	_draw_ground()
	_draw_overlay()
	_build_borders()
	_build_water_collision()
	_place_anchors(data)
	_scatter(data)
	_clear_anchors()
	return {
		"anchors": anchors,
		"props": props,
		"data": data,
	}


# ----------------------------------------------------------------- terrain
func _fill(kind: int) -> void:
	for y in H:
		for x in W:
			terrain[_idx(x, y)] = kind


func _paint_base() -> void:
	_fill(T_GRASS)


func _disc(cx: float, cy: float, radius: float, kind: int) -> void:
	var r := int(ceil(radius))
	for y in range(int(cy) - r, int(cy) + r + 1):
		for x in range(int(cx) - r, int(cx) + r + 1):
			if not in_bounds(x, y):
				continue
			if Vector2(x - cx, (y - cy) * 1.1).length() <= radius:
				terrain[_idx(x, y)] = kind


func _rect(x0: int, y0: int, x1: int, y1: int, kind: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if in_bounds(x, y):
				terrain[_idx(x, y)] = kind


func _paint_swamp() -> void:
	_rect(0, 0, W - 1, H - 1, T_GRASS)
	_disc(12, 12, 5.2, T_WATER)
	_disc(31, 20, 6.4, T_WATER)
	_disc(39, 8, 3.2, T_WATER)
	_disc(20, 26, 3.4, T_WATER)
	for i in 9:
		var x := rng.randi_range(3, W - 4)
		var y := rng.randi_range(3, H - 4)
		_disc(x, y, rng.randf_range(1.2, 2.4), T_DIRT)


func _paint_frost() -> void:
	_fill(T_GRASS)
	for i in 7:
		var x := rng.randi_range(4, W - 5)
		var y := rng.randi_range(3, H - 4)
		_rect(x, y, x + rng.randi_range(2, 5), y + rng.randi_range(1, 3), T_STONE)
	_disc(36, 24, 3.6, T_WATER)
	_disc(14, 9, 2.6, T_WATER)


func _paint_ember() -> void:
	_fill(T_DIRT)
	for i in 8:
		var x := rng.randi_range(3, W - 4)
		var y := rng.randi_range(3, H - 4)
		_disc(x, y, rng.randf_range(1.4, 3.0), T_STONE)
	_disc(14, 22, 2.4, T_WATER)
	_disc(34, 11, 1.8, T_WATER)
	for i in 10:
		var x := rng.randi_range(2, W - 3)
		var y := rng.randi_range(2, H - 3)
		_disc(x, y, rng.randf_range(0.9, 1.6), T_GRASS)


func _paint_ruins() -> void:
	_fill(T_GRASS)
	_rect(12, 8, 35, 26, T_STONE)
	_rect(15, 11, 32, 23, T_DIRT)
	for i in 6:
		var x := rng.randi_range(12, 34)
		var y := rng.randi_range(8, 25)
		_disc(x, y, rng.randf_range(0.8, 1.6), T_GRASS)
	_rect(22, 4, 26, 11, T_STONE)
	_disc(39, 28, 2.0, T_WATER)


func _paint_city() -> void:
	_fill(T_GRASS)
	_rect(4, 6, W - 5, H - 6, T_STONE)
	_rect(18, 2, 30, H - 3, T_STONE)
	_rect(4, 16, W - 5, 19, T_STONE)
	_disc(24, 17, 4.2, T_DIRT)
	for bx in [8, 14, 32, 38]:
		_rect(bx, 22, bx + 4, 26, T_GRASS)
		_rect(bx, 8, bx + 4, 12, T_GRASS)


func _paint_forest_clearing() -> void:
	_fill(T_GRASS)
	_disc(24, 17, 5.0, T_DIRT)


func _paint_trail() -> void:
	# A trail from the south entrance to the region's centre landmark.
	var start := Vector2(24, H - 3)
	var end := Vector2(24, 15)
	if zone == "city":
		start = Vector2(24, H - 3)
		end = Vector2(24, 4)
	for i in 26:
		var t := i / 25.0
		var p := start.lerp(end, t)
		p.x += sin(t * 6.0) * 2.2
		_disc(p.x, p.y, 1.25, T_DIRT)
	if zone == "ruins" or zone == "city":
		for i in 26:
			var t := i / 25.0
			var p := start.lerp(end, t)
			p.x += sin(t * 6.0) * 2.2
			_disc(p.x, p.y, 0.9, T_STONE)


# ------------------------------------------------------------------- paint
func _draw_ground() -> void:
	var src: Dictionary = tile_data["sources"]
	var variants: Dictionary = tile_data["variants"]
	for y in H:
		for x in W:
			var t := terrain[_idx(x, y)]
			match t:
				T_GRASS:
					ground.set_cell(Vector2i(x, y), int(src["grass"]),
						Vector2i(rng.randi_range(0, 5), 0))
				T_DIRT:
					ground.set_cell(Vector2i(x, y), int(src["dirt"]),
						Vector2i(rng.randi_range(0, int(variants["dirt"]) - 1), 0))
				T_STONE:
					ground.set_cell(Vector2i(x, y), int(src["stone"]),
						Vector2i(rng.randi_range(0, int(variants["stone"]) - 1), 0))
				T_WATER:
					ground.set_cell(Vector2i(x, y), int(src["water"]), Vector2i(0, 0))


func _draw_overlay() -> void:
	var src: Dictionary = tile_data["sources"]
	for y in H:
		for x in W:
			if terrain[_idx(x, y)] != T_WATER:
				continue
			if in_bounds(x, y - 1) and terrain[_idx(x, y - 1)] != T_WATER:
				overlay.set_cell(Vector2i(x, y), int(src["foam"]), Vector2i(0, 0))
			elif in_bounds(x, y + 1) and terrain[_idx(x, y + 1)] != T_WATER:
				overlay.set_cell(Vector2i(x, y), int(src["foam"]), Vector2i(1, 0))


func _build_borders() -> void:
	var body := StaticBody2D.new()
	body.name = "Bounds"
	body.collision_layer = 1
	body.collision_mask = 0
	entities.add_child(body)
	var dims := [
		Vector2(W * TILE * 0.5, -4.0), Vector2(W * TILE, 8),
		Vector2(W * TILE * 0.5, H * TILE + 4.0), Vector2(W * TILE, 8),
		Vector2(-4.0, H * TILE * 0.5), Vector2(8, H * TILE),
		Vector2(W * TILE + 4.0, H * TILE * 0.5), Vector2(8, H * TILE),
	]
	for i in range(0, dims.size(), 2):
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = dims[i + 1]
		shape.shape = rect
		shape.position = dims[i]
		body.add_child(shape)


func _build_water_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "WaterCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	entities.add_child(body)
	for y in H:
		var run_start := -1
		for x in W + 1:
			var is_water := x < W and terrain[_idx(x, y)] == T_WATER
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


# ------------------------------------------------------------------- props
func _mark_blocked(prop: String, tx: float, ty: float) -> void:
	var info := PropArt.info(prop)
	if info.is_empty():
		return
	var size: Array = info.get("size", [32, 32])
	var origin: Array = info.get("origin", [16, 32])
	var left := int((tx * TILE + TILE * 0.5 - float(origin[0])) / TILE)
	var right := int((tx * TILE + TILE * 0.5 - float(origin[0]) + float(size[0])) / TILE)
	var bottom := int(ty)
	var top := int((ty * TILE + TILE * 0.5 - float(origin[1])) / TILE)
	for yy in range(top, bottom + 1):
		for xx in range(left, right + 1):
			if in_bounds(xx, yy):
				blocked[_idx(xx, yy)] = 1


func add_prop(prop: String, tx: float, ty: float, variant: int = 0,
		collide: bool = true, tint: Color = Color.WHITE) -> Node2D:
	var info := PropArt.info(prop)
	if info.is_empty():
		return null
	var node := Node2D.new()
	node.name = prop.capitalize()
	node.position = tile_pos(tx, ty)
	entities.add_child(node)
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/art/fx/shadow.png")
	shadow.modulate = Color(1, 1, 1, 0.45)
	node.add_child(shadow)
	var art := PropArt.make_node(prop, variant)
	art.self_modulate = tint
	node.add_child(art)
	if tint != Color.WHITE:
		shadow.self_modulate = tint.darkened(0.3)
		shadow.self_modulate.a = 0.5
	if collide and info.has("collision"):
		var col: Array = info["collision"]
		var w := float(col[0])
		var h := float(col[1])
		if w > 0.0 and h > 0.0:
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
		_mark_blocked(prop, tx, ty)
	if bool(info.get("occluder", false)):
		var occ := LightOccluder2D.new()
		var poly := OccluderPolygon2D.new()
		var size: Array = info.get("size", [32, 32])
		var origin: Array = info.get("origin", [16, 32])
		var half := float(size[0]) * 0.28
		var top_y := -float(origin[1]) + float(size[1]) * 0.35
		poly.polygon = PackedVector2Array([Vector2(-half, top_y), Vector2(half, top_y),
			Vector2(half, -2), Vector2(-half, -2)])
		occ.occluder = poly
		node.add_child(occ)
	if info.has("light"):
		var light_data: Array = info["light"]
		var light := PointLight2D.new()
		light.texture = load("res://assets/art/fx/light.png")
		light.color = Color(float(light_data[0]), float(light_data[1]),
			float(light_data[2]))
		light.energy = float(light_data[3])
		light.texture_scale = 1.4
		node.add_child(light)
	props.append(node)
	return node


func _place_anchors(data: Dictionary) -> void:
	# Waystone (fast travel + discovery) sits at the trail head.
	anchors["waystone"] = tile_pos(20.5, H - 4.5)
	add_prop("waystone", 20.5, H - 4.5)
	anchors["exit"] = tile_pos(27.0, H - 3.0)
	anchors["spawn"] = tile_pos(24.0, H - 4.0)
	# Lore stone at the region's landmark.
	var lore_pos := Vector2(24, 12)
	if zone == "city":
		lore_pos = Vector2(24, 6)
	elif zone == "ruins":
		lore_pos = Vector2(24, 9)
	elif zone == "swamp":
		lore_pos = Vector2(33, 13)
	elif zone == "frost":
		lore_pos = Vector2(12, 14)
	elif zone == "ember":
		lore_pos = Vector2(30, 20)
	anchors["lore"] = tile_pos(lore_pos.x, lore_pos.y)
	add_prop("shrine" if zone != "city" else "banner", lore_pos.x, lore_pos.y,
		0, false)
	anchors["secret"] = tile_pos(lore_pos.x + 5.0, lore_pos.y + 2.0)
	anchors["puzzle"] = []
	if zone == "ruins":
		for i in 3:
			var p := Vector2(16.0 + i * 8.0, 22.0)
			anchors["puzzle"].append(tile_pos(p.x, p.y))
			add_prop("ruin_column", p.x, p.y)
	if zone == "city":
		add_prop("city_gate", 24, 2.0, 0, false)
		for i in 4:
			add_prop("banner", 8.0 + i * 10.0, 6.0, 0, false)
		for i in 5:
			add_prop("lantern", 6.0 + i * 8.0, 16.0)
			add_prop("lantern", 6.0 + i * 8.0, 20.0)
	anchors["region"] = String(data.get("name", region_id))


func _scatter(data: Dictionary) -> void:
	var monsters: Array = data.get("monsters", [])
	var resources: Array = data.get("resources", [])
	var monster_spots: Array = []
	var resource_spots: Array = []
	for y in range(3, H - 4):
		for x in range(3, W - 3):
			if blocked[_idx(x, y)] == 1 or terrain[_idx(x, y)] == T_WATER:
				continue
			if absi(x - 24) < 3 and y > H - 8:
				continue
			var roll := rng.randf()
			match zone:
				"swamp":
					if roll < 0.10:
						add_prop("swamp_reed", x, y, 0, false)
					elif roll < 0.14:
						add_prop("fern", x, y, rng.randi_range(0, 3), false)
					elif roll < 0.17:
						add_prop("mushroom", x, y, 0, false)
					elif roll < 0.19:
						add_prop("dead_tree", x, y)
					elif roll < 0.205:
						add_prop("rock_small", x, y)
				"frost":
					if roll < 0.05:
						add_prop("snow_tree", x, y)
					elif roll < 0.09:
						add_prop("ice_spire", x, y)
					elif roll < 0.12:
						add_prop("rock_small", x, y)
					elif roll < 0.14:
						add_prop("bush", x, y, rng.randi_range(0, 3))
				"ember":
					if roll < 0.06:
						add_prop("ember_rock", x, y)
					elif roll < 0.09:
						add_prop("rock_mid", x, y)
					elif roll < 0.11:
						add_prop("dead_tree", x, y)
					elif roll < 0.13:
						add_prop("bush", x, y, rng.randi_range(0, 3))
				"ruins":
					if roll < 0.05:
						add_prop("ruin_column", x, y)
					elif roll < 0.09:
						add_prop("rock_mid", x, y)
					elif roll < 0.12:
						add_prop("bush", x, y, rng.randi_range(0, 3))
					elif roll < 0.135:
						add_prop("fern", x, y, 0, false)
				"city":
					if roll < 0.02:
						add_prop("barrel", x, y)
					elif roll < 0.03:
						add_prop("crate", x, y)
			if roll > 0.985 and resource_spots.size() < 12 and not resources.is_empty():
				resource_spots.append(Vector2(x, y))
			if roll > 0.975 and roll < 0.985 and monster_spots.size() < 8 \
					and not monsters.is_empty() and y < H - 8:
				monster_spots.append(Vector2(x, y))
	var kinds := ["tree", "rock", "bush", "herb"]
	var mapped: Array = []
	for r: String in resources:
		if r == "tree" or r == "rock" or r == "bush" or r == "herb":
			mapped.append(r)
	if mapped.is_empty() and zone != "city":
		mapped = ["rock", "herb"]
	for i in resource_spots.size():
		if mapped.is_empty():
			break
		_spawn_resource(String(mapped[i % mapped.size()]), resource_spots[i])
	anchors["monster_spots"] = monster_spots
	anchors["resource_spots"] = resource_spots


func _spawn_resource(kind: String, at: Vector2) -> void:
	var node := RESOURCE_SCENE.instantiate() as ResourceNode
	if node == null:
		return
	var mapped := ResourceNode.Kind.ROCK
	match kind:
		"tree":
			mapped = ResourceNode.Kind.TREE
		"bush":
			mapped = ResourceNode.Kind.BUSH
		"herb":
			mapped = ResourceNode.Kind.HERB
		_:
			mapped = ResourceNode.Kind.ROCK
	node.setup(mapped, rng.randi_range(0, 2))
	node.position = tile_pos(at.x, at.y)
	node.name = "Res_%s_%d_%d" % [kind, int(at.x), int(at.y)]
	entities.add_child(node)
	blocked[_idx(int(at.x), int(at.y))] = 1


func _clear_anchors() -> void:
	# Keep the arrival area, the waystone and the lore stone walkable.
	for spot: Vector2 in [anchors.get("spawn", Vector2.ZERO),
			anchors.get("waystone", Vector2.ZERO), anchors.get("exit", Vector2.ZERO),
			anchors.get("lore", Vector2.ZERO)]:
		if spot == Vector2.ZERO:
			continue
		var tx := int(spot.x / TILE)
		var ty := int(spot.y / TILE)
		for dy in range(-2, 2):
			for dx in range(-2, 2):
				if in_bounds(tx + dx, ty + dy) and terrain[_idx(tx + dx, ty + dy)] != T_WATER:
					blocked[_idx(tx + dx, ty + dy)] = 0
