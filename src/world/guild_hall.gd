extends Node2D
## The Adventurers' Guild interior: reception, quest board, quartermaster and
## the guild's adventurers. Schedules keep the hall moving through the day.

const PLAYER_SCENE := preload("res://src/actors/player.tscn")
const NPC_SCENE := preload("res://src/actors/npc.tscn")
const TILE := 32
const W := 26
const H := 15

@onready var ground: TileMapLayer = $Ground
@onready var walls: TileMapLayer = $Walls
@onready var entities: Node2D = $Entities
@onready var canvas_mod: CanvasModulate = $CanvasModulate

var player: Player
var hud: HUD
var dialogue: DialogueBox
var guild: GuildPanel
var shop: ShopPanel
var inventory: InventoryPanel

var _npcs: Dictionary = {}
var _leaving := false


func _ready() -> void:
	Game.run_active = true
	_paint()
	_spawn_player()
	_create_ui()
	_decorate()
	_spawn_npcs()
	_create_stations()
	canvas_mod.color = Color(0.98, 0.9, 0.8)
	Audio.play_music("village", 1.0)
	Audio.play_ambience("village")
	CombatFX.toast_banner(hud, "ADVENTURERS' GUILD")
	if "--shot" in OS.get_cmdline_user_args() or "--shot-hall" in OS.get_cmdline_user_args():
		_take_shot()
		return
	Game.notify("The board and the reception desk are both open to you.")


func _paint() -> void:
	var data := TileLibrary.build()
	ground.tile_set = data["tileset"]
	walls.tile_set = data["tileset"]
	var src: Dictionary = data["sources"]
	var floor_sid := int(src.get("planks", int(src.get("dirt", 0))))
	var wall_sid := int(src.get("stone", 0))
	var variants := int((data["variants"] as Dictionary).get("planks", 1))
	for y in H:
		for x in W:
			var inside := x >= 2 and x <= W - 3 and y >= 2 and y <= H - 3
			if inside:
				ground.set_cell(Vector2i(x, y), floor_sid,
					Vector2i(posmod(x + y * 2, maxi(1, variants)), 0))
			else:
				walls.set_cell(Vector2i(x, y), wall_sid, Vector2i(0, 0))
	# A welcome mat and a runner make the room read as a working hall.
	for y in range(3, 12):
		for x in range(12, 15):
			ground.set_cell(Vector2i(x, y), int(src.get("dirt", 0)), Vector2i(0, 0))
	for x in range(3, 23):
		ground.set_cell(Vector2i(x, 6), int(src.get("dirt", 0)), Vector2i(1, 0))
	var body := StaticBody2D.new()
	body.name = "WallCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	entities.add_child(body)
	for y in H:
		var run_start := -1
		for x in W + 1:
			var solid := x < W and not (x >= 2 and x <= W - 3 and y >= 2 and y <= H - 3)
			if solid and run_start < 0:
				run_start = x
			elif not solid and run_start >= 0:
				var width := x - run_start
				var shape := CollisionShape2D.new()
				var rect := RectangleShape2D.new()
				rect.size = Vector2(width * TILE, TILE)
				shape.shape = rect
				shape.position = Vector2((run_start + width * 0.5) * TILE, (y + 0.5) * TILE)
				body.add_child(shape)
				run_start = -1


func tile_pos(tx: float, ty: float) -> Vector2:
	return Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as Player
	player.position = tile_pos(13, 11.4)
	entities.add_child(player)
	player.add_to_group("player")
	player.controllable = true
	if player.camera:
		player.camera.limit_left = 0
		player.camera.limit_top = 0
		player.camera.limit_right = W * TILE
		player.camera.limit_bottom = H * TILE
		player.camera.zoom = Vector2(1.15, 1.15)
		player.camera.add_to_group("shake_camera")
	var glow := PointLight2D.new()
	glow.texture = load("res://assets/art/fx/light.png")
	glow.color = Color(1.0, 0.9, 0.7)
	glow.energy = 0.7
	glow.texture_scale = 2.0
	glow.position = Vector2(0, -10)
	player.add_child(glow)


func _create_ui() -> void:
	hud = HUD.new()
	add_child(hud)
	hud.bind_player(player)
	dialogue = DialogueBox.new()
	add_child(dialogue)
	guild = GuildPanel.new()
	add_child(guild)
	shop = ShopPanel.new()
	add_child(shop)
	inventory = InventoryPanel.new()
	add_child(inventory)


func _decorate() -> void:
	# Walls, banners and a hearth first, then the working furniture.
	for spot: Vector2 in [Vector2(6, 2.2), Vector2(10, 2.2), Vector2(16, 2.2),
			Vector2(20, 2.2)]:
		_add_prop("banner", spot.x, spot.y)
	_add_prop("campfire", 8, 4)
	_add_prop("campfire", 18, 4)
	_add_prop("notice_board", 5, 3.2)
	_add_prop("guild_desk", 13, 4.2)
	_add_prop("workbench", 19.5, 3.6)
	_add_prop("bench", 7, 9.2, false)
	_add_prop("bench", 17, 9.2, false)
	_add_prop("bench", 7, 11.2, false)
	_add_prop("bench", 17, 11.2, false)
	_add_prop("crate", 21, 10)
	_add_prop("crate", 22, 10.4, false)
	_add_prop("barrel", 4, 9)
	_add_prop("barrel", 4.8, 9.4, false)
	_add_prop("lantern", 3.2, 3)
	_add_prop("lantern", 22.8, 3)
	_add_prop("lantern", 3.2, 11)
	_add_prop("lantern", 22.8, 11)
	_add_prop("flowerbox", 12, 2.6, false)
	_add_prop("flowerbox", 15, 2.6, false)


func _add_prop(name: String, tx: float, ty: float, collide: bool = true) -> void:
	var data := PropArt.info(name)
	if data.is_empty():
		return
	var node := Node2D.new()
	node.name = name.capitalize()
	node.position = tile_pos(tx, ty)
	entities.add_child(node)
	if data.has("collision") and collide:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		var col: Array = data["collision"]
		rect.size = Vector2(float(col[0]), float(col[1]))
		shape.shape = rect
		shape.position = Vector2(float(col[2]), float(col[3]))
		body.add_child(shape)
		node.add_child(body)
	var art := PropArt.make_node(name)
	node.add_child(art)
	if data.has("light"):
		var l: Array = data["light"]
		var light := PointLight2D.new()
		light.texture = load("res://assets/art/fx/light.png")
		light.color = Color(float(l[0]), float(l[1]), float(l[2]))
		light.energy = float(l[3])
		light.texture_scale = 1.5
		light.position = Vector2(0, -24)
		node.add_child(light)


func _spawn_npcs() -> void:
	_add_npc("lina", "Receptionist Lina", "npc_receptionist", Vector2(13, 3.2))
	_add_npc("karim", "Guildmaster Karim", "npc_villager", Vector2(10.5, 3.4))
	_add_npc("vey", "Quartermaster Vey", "npc_villager", Vector2(19.5, 4.6))
	for data: Dictionary in QuestDB.ADVENTURERS:
		var t: Vector2 = Vector2(data["home"][0], data["home"][1])
		var hall_tile := Vector2(8.6, 9.2)
		match String(data["id"]):
			"sable":
				hall_tile = Vector2(15.4, 9.2)
			"bram":
				hall_tile = Vector2(8.6, 11.2)
		var npc := _add_npc(String(data["id"]), String(data["name"]),
			String(data["sheet"]), hall_tile)
		if npc != null:
			npc.zone.prompt = "Talk to %s, %s" % [String(data["name"]), String(data["title"])]


func _add_npc(id: String, speaker: String, sheet: String, tile: Vector2) -> Npc:
	var npc := NPC_SCENE.instantiate() as Npc
	npc.npc_id = id
	npc.speaker = speaker
	npc.sheet_name = sheet
	npc.face_dir = "s"
	npc.position = tile_pos(tile.x, tile.y)
	npc.name = "Npc_" + id
	entities.add_child(npc)
	npc.zone.used.connect(func(_p: Node) -> void: _talk_to(id))
	_npcs[id] = npc
	return npc


func _create_stations() -> void:
	_add_station(tile_pos(5, 4.3), "Read the quest board", _open_guild)
	_add_station(tile_pos(13, 4.9), "Speak to the receptionist", _open_guild)
	_add_station(tile_pos(19.5, 4.4), "Browse the quartermaster", _open_shop)
	_add_station(tile_pos(13, 12.5), "Leave the guild hall", _leave)


func _add_station(pos: Vector2, prompt: String, cb: Callable) -> void:
	var zone := InteractZone.new()
	zone.prompt = prompt
	zone.position = pos
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 26.0
	shape.shape = circle
	zone.add_child(shape)
	zone.used.connect(func(_p: Node) -> void: cb.call())
	entities.add_child(zone)


func _talk_to(id: String) -> void:
	var npc: Npc = _npcs.get(id)
	if npc == null:
		return
	player.controllable = false
	player.facing = (npc.global_position - player.global_position).normalized()
	match id:
		"karim":
			await dialogue.run("Guildmaster Karim", _karim_lines())
			_open_guild()
			return
		"lina":
			await dialogue.run("Receptionist Lina", _lina_lines())
			_open_guild()
			return
		"vey":
			await dialogue.run("Quartermaster Vey", [
				"Guild stores, guild prices. Everything is cheaper when the guild likes you.",
				"Cave crystal, monster leather, potions. Bring coin, not stories.",
			])
			_open_shop()
			return
		_:
			var data := QuestDB.adventurer_by_id(id)
			if data.is_empty():
				_release()
				return
			var lines: Array = data.get("lines", [])
			if id == "rin":
				lines = (data.get("rival_lines", []) as Array).duplicate()
				lines.append("Guild record: you %d quests, me %d. Renown %d against %d." % [
					int(Game.stats.get("quests_done", 0)), int(Game.rival.get("quests", 0)),
					Game.guild_xp, int(Game.rival.get("renown", 0))])
			await dialogue.run(String(data.get("name", "Adventurer")), lines)
	_release()


func _karim_lines() -> Array:
	if not bool(Game.flags.get("guild_joined", false)):
		return [
			"Karim. Guildmaster of Ashmara.",
			"Lina at the desk handles registration. After that, the board is yours.",
			"Ranks run F to S. Each one is an examination, not a tally.",
		]
	if not Game.at_max_rank():
		var info := Game.next_rank_requirements()
		return [
			"Rank %s. Renown %d." % [Game.rank_name(), Game.guild_xp],
			"Next licence: %s. %s" % [String(info.get("letter", "?")), String(info.get("exam", ""))],
			"Meet the requirements and I will sign the trial myself.",
		]
	return ["Mythril. You have taken every licence the guild can give."]


func _lina_lines() -> Array:
	if not bool(Game.flags.get("guild_joined", false)):
		return ["Name, trade and next of kin. The last one is a guild tradition, not a prediction."]
	return [
		"Rank %s, %d completed, renown %d." % [Game.rank_name(),
			int(Game.stats.get("quests_done", 0)), Game.guild_xp],
		"Daily board renews at midnight. Weekly bounties on the seventh day.",
		QuestDB.rumor_for_day(Game.day),
	]


func _open_guild() -> void:
	player.controllable = false
	guild.closed.connect(_release, CONNECT_ONE_SHOT)
	guild.open()


func _open_shop() -> void:
	player.controllable = false
	shop.closed.connect(_release, CONNECT_ONE_SHOT)
	shop.open()


func _release() -> void:
	if guild.visible or shop.visible or inventory.visible:
		return
	if dialogue._active:
		return
	player.controllable = true


func _process(delta: float) -> void:
	var hour := Game.time_of_day / 60.0
	for id: String in _npcs:
		var npc: Npc = _npcs[id]
		if npc != null and is_instance_valid(npc):
			npc.tick_schedule(hour, delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_leave()
		return
	if event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		player.controllable = false
		inventory.closed.connect(_release, CONNECT_ONE_SHOT)
		inventory.open()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	Game.player_health = player.health if is_instance_valid(player) else Game.player_health
	SaveManager.loaded_position = Vector2(34.5 * TILE, 25.2 * TILE)
	Router.change_scene("res://src/world/world.tscn")


func _seed_demo() -> void:
	Game.start_new_run()
	Game.flags["intro_done"] = true
	Game.flags["raid_done"] = true
	Game.flags["guild_joined"] = true
	Game.guild_rank = 2
	Game.guild_xp = 520
	Game.level = 7
	Game.coins = 860
	Game.stats["quests_done"] = 9
	Game.stats["kills"] = 48
	Game.stats["harvests"] = 12
	Game.completed_quests = ["m1", "m2", "m3"]
	Game.achievements = ["first_harvest", "first_blood", "guild_member"]
	Game.titles = ["storm_touched", "goblin_bane"]
	Game.active_title = "goblin_bane"
	Game.reputation = {"ashmara": 14, "eastwood": 9, "deeps": 6, "ruins": 0,
		"barrow": 0}
	Game.discover_secret("shrine")
	Game._refresh_quest_board()
	Game.add_item("wood", 4)
	var taken := 0
	for offer: Dictionary in Game.quest_board:
		if String(offer.get("type", "")) != "daily":
			continue
		if Game.accept_quest(String(offer["qid"])):
			taken += 1
		if taken >= 2:
			break
	Game.dungeon_state_for("whispering_cave")["cleared"] = true
	Game.dungeon_state_for("whispering_cave")["cleared_day"] = maxi(1, Game.day - 4)


func _first_board_offer(kind: String) -> Dictionary:
	for offer: Dictionary in Game.quest_board:
		if String(offer.get("type", "")) == kind:
			return offer
	return {}


func _take_shot() -> void:
	_shot_watchdog()
	_seed_demo()
	# Let the seeded banners and toasts finish before framing the hall.
	await get_tree().create_timer(3.2).timeout
	player.position = tile_pos(13, 9.8)
	player.facing = Vector2.UP
	player.camera.zoom = Vector2(1.0, 1.0)
	await get_tree().create_timer(0.5).timeout
	# Drop timers' leftover toasts so the frame reads as a clean scene.
	for child in hud._toast_box.get_children():
		child.queue_free()
	await get_tree().process_frame
	var hall_view := "--shot-hall" in OS.get_cmdline_user_args()
	if not hall_view:
		guild.open()
		await get_tree().create_timer(0.7).timeout
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://.tools/shot_guildhall%s.png" %
		("_view" if hall_view else ""))
	img.save_png(path)
	print("SCREENSHOT ", path)
	_shot_done = true
	get_tree().quit()


var _shot_done := false


func _shot_watchdog() -> void:
	await get_tree().create_timer(15.0, true).timeout
	if not _shot_done:
		print("SCREENSHOT TIMEOUT")
		get_tree().quit(1)
