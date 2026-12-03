class_name DungeonLayout
extends RefCounted
## Deterministic room-and-corridor layouts. Every dungeon is built from the
## same guarantees: a connected floor, one entrance, one always-open exit, a
## miniboss, lootable chests, traps and a bounded number of monster spawns.
## A test flood-fills the result so a layout can never strand the player.

const W := 41
const H := 27
const ROOM_W := 9
const ROOM_H := 6
const COLS := 3
const ROWS := 2
const START_X := 3
const START_Y := 3
const GAP_X := 3
const GAP_Y := 10

const WALL := "#"
const FLOOR := "."
const ENTRANCE := "E"
const EXIT := "X"
const MINIBOSS := "M"
const CHEST := "C"
const TRAP := "T"
const SPAWN := "*"


static func room_rect(col: int, row: int) -> Rect2i:
	return Rect2i(START_X + col * (ROOM_W + GAP_X),
		START_Y + row * (ROOM_H + GAP_Y), ROOM_W, ROOM_H)


static func build(dungeon_id: String) -> Dictionary:
	var info: Dictionary = QuestDB.DUNGEONS.get(dungeon_id, {})
	var grid: Array = []
	for y in H:
		var row: Array = []
		for x in W:
			row.append(WALL)
		grid.append(row)

	var rooms: Array = []
	for row in ROWS:
		for col in COLS:
			var rect := room_rect(col, row)
			_carve_rect(grid, rect)
			rooms.append({"key": "r%d_%d" % [col, row], "rect": rect,
				"center": rect.position + Vector2i(rect.size.x / 2, rect.size.y / 2)})

	# Connect rooms left-to-right on each row, then stack the rows. Two-wide
	# corridors keep the player from scraping every doorway.
	for row in ROWS:
		for col in COLS - 1:
			var a := room_rect(col, row)
			var b := room_rect(col + 1, row)
			var y := a.position.y + a.size.y / 2
			_carve_rect(grid, Rect2i(a.position.x + a.size.x - 1, y - 1,
				b.position.x - (a.position.x + a.size.x) + 2, 2))
	for col in COLS:
		var top := room_rect(col, 0)
		var bottom := room_rect(col, 1)
		var x := top.position.x + top.size.x / 2
		_carve_rect(grid, Rect2i(x - 1, top.position.y + top.size.y - 1, 2,
			bottom.position.y - (top.position.y + top.size.y) + 2))

	var rng := RandomNumberGenerator.new()
	rng.seed = int(info.get("seed", 6000))

	var entrance := Vector2i(rooms[0]["center"])
	var exit_cell := entrance + Vector2i(0, 1)
	var miniboss_cell := Vector2i(rooms[rooms.size() - 1]["center"])
	var occupied: Dictionary = {entrance: true, exit_cell: true, miniboss_cell: true}
	grid[entrance.y][entrance.x] = ENTRANCE
	grid[exit_cell.y][exit_cell.x] = EXIT
	grid[miniboss_cell.y][miniboss_cell.x] = MINIBOSS

	# One chest per room; the final room also gets a rare cache.
	var chests: Array = []
	for i in rooms.size():
		var rect: Rect2i = rooms[i]["rect"]
		var candidates := [
			Vector2i(rect.position.x + 1, rect.position.y + 1),
			Vector2i(rect.position.x + rect.size.x - 2, rect.position.y + 1),
			Vector2i(rect.position.x + 1, rect.position.y + rect.size.y - 2),
			Vector2i(rect.position.x + rect.size.x - 2, rect.position.y + rect.size.y - 2),
		]
		var spot := Vector2i(-1, -1)
		for cell: Vector2i in candidates:
			if not occupied.has(cell) and _is_floor(grid, cell):
				spot = cell
				break
		if spot.x < 0:
			continue
		occupied[spot] = true
		grid[spot.y][spot.x] = CHEST
		chests.append({"key": "%s_chest_%d" % [dungeon_id, i], "cell": spot,
			"rare": i == rooms.size() - 1})
	if not chests.is_empty():
		var last: Dictionary = chests[chests.size() - 1]
		last["rare"] = true

	# Traps sit away from the entrance and the exit so leaving is never a
	# damage gauntlet the player cannot see.
	var traps: Array = []
	var guard := 0
	while traps.size() < 4 and guard < 200:
		guard += 1
		var cell := _random_floor(grid, rng)
		if occupied.has(cell) or cell.distance_to(Vector2(entrance)) < 4.0:
			continue
		occupied[cell] = true
		grid[cell.y][cell.x] = TRAP
		traps.append(cell)

	var enemy_pool: Array = info.get("enemies", ["slime"])
	var spawns: Array = []
	var per_room := 2
	for i in range(1, rooms.size()):
		var rect: Rect2i = rooms[i]["rect"]
		for n in per_room:
			var guard2 := 0
			var cell := Vector2i(-1, -1)
			while guard2 < 40:
				guard2 += 1
				var candidate := Vector2i(rng.randi_range(rect.position.x + 1, rect.position.x + rect.size.x - 2),
					rng.randi_range(rect.position.y + 1, rect.position.y + rect.size.y - 2))
				if not occupied.has(candidate) and _is_floor(grid, candidate):
					cell = candidate
					break
			if cell.x < 0:
				continue
			occupied[cell] = true
			grid[cell.y][cell.x] = SPAWN
			spawns.append({"kind": String(enemy_pool[(i + n) % enemy_pool.size()]),
				"cell": cell})

	var rows_out: Array = []
	for row: Array in grid:
		var text := ""
		for cell: Variant in row:
			text += String(cell)
		rows_out.append(text)

	return {
		"id": dungeon_id,
		"width": W,
		"height": H,
		"rows": rows_out,
		"rooms": rooms,
		"entrance": entrance,
		"exit": exit_cell,
		"miniboss": miniboss_cell,
		"chests": chests,
		"traps": traps,
		"spawns": spawns,
		"info": info,
	}


static func _carve_rect(grid: Array, rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			if y <= 0 or x <= 0 or y >= H - 1 or x >= W - 1:
				continue
			grid[y][x] = FLOOR


static func _is_floor(grid: Array, cell: Vector2i) -> bool:
	if cell.y < 0 or cell.x < 0 or cell.y >= H or cell.x >= W:
		return false
	return String(grid[cell.y][cell.x]) != WALL


static func _random_floor(grid: Array, rng: RandomNumberGenerator) -> Vector2i:
	for _i in 200:
		var cell := Vector2i(rng.randi_range(1, W - 2), rng.randi_range(1, H - 2))
		if _is_floor(grid, cell):
			return cell
	return Vector2i(1, 1)


## Flood fill used by the dungeon scene (to find reachable rooms) and by the
## tests (to prove a layout is never cut in half).
static func reachable_cells(rows: Array, start: Vector2i) -> Dictionary:
	var seen: Dictionary = {}
	var queue: Array = [start]
	seen[start] = true
	var dirs := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for d: Vector2i in dirs:
			var nxt: Vector2i = cell + d
			if seen.has(nxt) or nxt.y < 0 or nxt.x < 0:
				continue
			if nxt.y >= rows.size() or nxt.x >= String(rows[nxt.y]).length():
				continue
			if String(rows[nxt.y])[nxt.x] == WALL:
				continue
			seen[nxt] = true
			queue.append(nxt)
	return seen


static func floor_count(rows: Array) -> int:
	var total := 0
	for row: String in rows:
		for x in row.length():
			if row[x] != WALL:
				total += 1
	return total
