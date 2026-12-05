extends Node2D
## One playable Phase 7 region (Mistwood, Frostveil, Emberfall, the Forgotten
## Ruins or Stormhold). The map, monsters and props all come from StoryDB, so
## the scene itself only wires up presentation and interaction.

const PLAYER_SCENE := preload("res://src/actors/player.tscn")
const ENEMY_SCENE := preload("res://src/actors/enemy.tscn")

@onready var ground: TileMapLayer = $Ground
@onready var overlay_layer: TileMapLayer = $OverlayLayer
@onready var entities: Node2D = $Entities
@onready var weather_root: Node2D = $Weather
@onready var canvas_mod: CanvasModulate = $CanvasModulate

var region_id := "mistwood"
var data: Dictionary = {}
var builder: RegionBuilder
var player: Player
var hud: HUD
var dialogue: DialogueBox
var inventory: InventoryPanel
var pause_menu: PauseMenu
var game_over: GameOverScreen
var world_map: WorldMap
var journal: StoryJournal
var weather: WeatherSystem
var cutscene: Cutscene

var _music := ""
var _amb := ""
var _puzzle_step := 0
var _leaving := false
var _shot_done := false


func _ready() -> void:
	add_to_group("world")
	Game.run_active = true
	Audio.clear_scene_audio()
	# A command-line hint lets the screenshot and smoke-test tooling open a
	# specific region without changing the save.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--region="):
			region_id = arg.split("=", true, 1)[1]
	var pending := Game.take_pending_region()
	if pending != "":
		region_id = pending
	if region_id == "" or not bool(StoryDB.region(region_id).get("playable", false)):
		region_id = Game.current_region
	if not bool(StoryDB.region(region_id).get("playable", false)):
		region_id = "mistwood"
	data = StoryDB.region(region_id)
	Game.current_region = region_id
	builder = RegionBuilder.new()
	builder.build(region_id, ground, overlay_layer, entities)
	_spawn_player()
	_create_ui()
	_spawn_monsters()
	_create_interactions()
	_create_ambient()
	weather = WeatherSystem.new()
	weather_root.add_child(weather)
	weather.set_weather(String(data.get("weather", "clear")))
	if String(data.get("weather", "")) == "ash":
		# Emberfall has no rain and no snow: drifting ash reuses the flake
		# emitter with a warm tint so the valley still feels alive.
		weather.set_weather("snow")
		weather.snow.modulate = Color(0.78, 0.62, 0.5, 0.8)
		Game.weather = "ash"
	weather.lightning.connect(_on_lightning)
	_tint_region()
	_music = String(data.get("music", "explore"))
	_amb = String(data.get("ambience", "forest"))
	Audio.play_music(_music, 1.4)
	Audio.play_ambience(_amb)
	Game.discover_region(region_id)
	Game.register_region(_reputation_region())
	CombatFX.toast_banner(hud, String(data.get("name", region_id)))
	Game.set_objective(_region_objective())
	if "--shot" in OS.get_cmdline_user_args():
		_take_screenshot()
		return
	player.controllable = true


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as Player
	var spawn: Vector2 = builder.anchors.get("spawn", Vector2(24 * 32, 30 * 32))
	if SaveManager.loaded_position != Vector2.ZERO:
		spawn = SaveManager.loaded_position
		SaveManager.loaded_position = Vector2.ZERO
	player.position = spawn
	entities.add_child(player)
	player.add_to_group("player")
	player.controllable = false
	player.died.connect(_on_died)
	if player.camera:
		player.camera.limit_left = 0
		player.camera.limit_top = 0
		player.camera.limit_right = RegionBuilder.W * RegionBuilder.TILE
		player.camera.limit_bottom = RegionBuilder.H * RegionBuilder.TILE
		player.camera.add_to_group("shake_camera")
	player.health = Game.player_health if Game.player_health > 0.0 else Game.player_max_health


func _create_ui() -> void:
	hud = HUD.new()
	add_child(hud)
	hud.bind_player(player)
	dialogue = DialogueBox.new()
	add_child(dialogue)
	inventory = InventoryPanel.new()
	add_child(inventory)
	world_map = WorldMap.new()
	add_child(world_map)
	journal = StoryJournal.new()
	add_child(journal)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.save_requested.connect(_save_game)
	pause_menu.menu_requested.connect(_quit_to_menu)
	game_over = GameOverScreen.new()
	add_child(game_over)
	game_over.retry_requested.connect(_retry)
	game_over.menu_requested.connect(_quit_to_menu)
	cutscene = Cutscene.new()
	add_child(cutscene)


func _spawn_monsters() -> void:
	var kinds: Array = data.get("monsters", [])
	if kinds.is_empty():
		return
	var spots: Array = builder.anchors.get("monster_spots", [])
	for i in spots.size():
		var kind := String(kinds[i % kinds.size()])
		var enemy := ENEMY_SCENE.instantiate() as Enemy
		if enemy == null:
			continue
		enemy.configure(kind)
		enemy.position = builder.tile_pos(float((spots[i] as Vector2).x),
			float((spots[i] as Vector2).y))
		enemy.name = "Enemy_%s_%d" % [kind, i]
		entities.add_child(enemy)


func _create_interactions() -> void:
	_station(builder.anchors.get("waystone", Vector2.ZERO), "Touch the waystone",
		_touch_waystone)
	_station(builder.anchors.get("exit", Vector2.ZERO), "Return to Ashmara", _leave)
	_station(builder.anchors.get("lore", Vector2.ZERO), "Read the old stone",
		_read_lore)
	_station(builder.anchors.get("secret", Vector2.ZERO), "Search the hidden hollow",
		_search_secret)
	var pillars: Array = builder.anchors.get("puzzle", [])
	for i in pillars.size():
		var index := i
		_station(pillars[i], "Touch rune pillar %d" % (i + 1),
			func() -> void: _touch_pillar(index))


func _station(pos: Vector2, prompt: String, cb: Callable) -> void:
	if pos == Vector2.ZERO:
		return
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


func _create_ambient() -> void:
	var ambient := Node2D.new()
	ambient.name = "Ambient"
	add_child(ambient)
	var motes := CPUParticles2D.new()
	motes.name = "Motes"
	motes.amount = 26
	motes.lifetime = 6.0
	motes.preprocess = 3.0
	motes.texture = load("res://assets/art/fx/glow.png")
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(340, 200)
	motes.direction = Vector2(0.3, -1)
	motes.spread = 40.0
	motes.gravity = Vector2(0, -2)
	motes.initial_velocity_min = 3.0
	motes.initial_velocity_max = 10.0
	motes.scale_amount_min = 0.06
	motes.scale_amount_max = 0.16
	match String(data.get("zone", "swamp")):
		"swamp":
			motes.color = Color(0.62, 1.0, 0.72, 0.8)
		"frost":
			motes.color = Color(0.86, 0.94, 1.0, 0.8)
		"ember":
			motes.color = Color(1.0, 0.62, 0.3, 0.9)
		"ruins":
			motes.color = Color(0.8, 0.86, 1.0, 0.7)
		_:
			motes.color = Color(1.0, 0.9, 0.66, 0.8)
	ambient.add_child(motes)


func _tint_region() -> void:
	var tint := Color(1, 1, 1)
	match String(data.get("zone", "swamp")):
		"swamp":
			tint = Color(0.74, 0.9, 0.78)
		"frost":
			tint = Color(0.86, 0.93, 1.0)
		"ember":
			tint = Color(1.0, 0.82, 0.7)
		"ruins":
			tint = Color(0.84, 0.88, 0.98)
		"city":
			tint = Color(1.0, 0.97, 0.92)
	canvas_mod.color = tint


func _region_objective() -> String:
	if region_id == "forgotten_ruins" and Game.chapter >= 7:
		return "Read the inscriptions of the Forgotten Ruins."
	return "Explore %s. Find its waystone and its old stone." % String(
		data.get("name", region_id))


func _reputation_region() -> String:
	match region_id:
		"mistwood":
			return "eastwood"
		"frostveil":
			return "barrow"
		"emberfall":
			return "deeps"
		"forgotten_ruins":
			return "ruins"
	return "ashmara"


# -------------------------------------------------------------- interactions
func _touch_waystone() -> void:
	player.controllable = false
	Game.discover_region(region_id)
	Game.unlock_travel_point(String(data.get("travel_point", "")))
	await dialogue.run("Waystone", [
		"The runes warm under his palm. The road here remembers being walked.",
		"%s is charted. Fast travel unlocked." % String(data.get("name", region_id)),
	])
	player.controllable = true
	world_map.open()


func _read_lore() -> void:
	player.controllable = false
	var lore_id := String(data.get("lore", ""))
	var entry := StoryDB.lore(lore_id)
	if entry.is_empty():
		await dialogue.run("Old Stone", ["The carving has worn away to nothing useful."])
		player.controllable = true
		return
	var pages: Array = []
	for line: String in String(entry.get("text", "")).split("\n"):
		pages.append(line)
	await dialogue.run(String(entry.get("title", "Old Stone")), pages)
	Game.discover_lore(lore_id)
	Audio.play_sfx("lore", 0.03, 0.9)
	_check_mystery_progress()
	player.controllable = true


func _check_mystery_progress() -> void:
	var total := StoryDB.inscription_count()
	var read := Game.inscriptions_read()
	if read < total:
		Game.notify("Storm inscriptions read: %d / %d" % [read, total])
		return
	if Game.story_was_seen("mystery_complete"):
		return
	Game.mark_story_seen("mystery_complete")
	if Game.chapter < 7:
		Game.advance_chapter()
		Game.add_guild_xp(80)
		Game.add_xp(220)
		CombatFX.toast_banner(hud, "THE SKY REMEMBERS")
		await cutscene.play(StoryDB.beats_for(7),
			{"player": player, "camera": player.camera, "weather": weather})
		player.controllable = true
	else:
		Game.notify("Every inscription is read. The pattern is clear now.")
		Game.add_guild_xp(80)
		Game.add_xp(220)


func _search_secret() -> void:
	var key := "secret_" + region_id
	if bool(Game.flags.get(key, false)):
		player.controllable = false
		await dialogue.run("Hidden Hollow", ["Only dust and the shape of something that was taken."])
		player.controllable = true
		return
	player.controllable = false
	if region_id == "forgotten_ruins" and _puzzle_step < 3:
		await dialogue.run("Sealed Vault", [
			"Three rune pillars ring the vault. Their order matters.",
			"The carving shows the storm, then the road, then the sleeper.",
		])
		player.controllable = true
		return
	Game.flags[key] = true
	Game.discover_secret(String(data.get("secret", region_id + "_secret")))
	Game.add_coins(120)
	Game.add_item("thunder_core", 1)
	Audio.play_sfx("pickup", 0.05, 0.9)
	await dialogue.run("Hidden Hollow", [
		"Behind the roots: a chest no rain has reached in a hundred years.",
		"Storm iron, old coin, and a note in a hand he almost recognises.",
	])
	player.controllable = true


func _touch_pillar(index: int) -> void:
	if region_id != "forgotten_ruins":
		return
	if _puzzle_step >= 3:
		return
	var expected: int = [2, 0, 1][_puzzle_step]
	Audio.play_sfx("spark", 0.05, 0.7)
	if index != expected:
		_puzzle_step = 0
		Game.notify("The runes go dark. Start again: the storm, the road, the sleeper.")
		return
	_puzzle_step += 1
	if _puzzle_step >= 3:
		Game.notify("The vault seal breaks. Something is waiting in the hollow.")
		Game.add_xp(90)
		CombatFX.toast_banner(hud, "SEAL BROKEN")
	else:
		Game.notify("A rune answers. %d of 3." % _puzzle_step)


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	Game.player_health = player.health if is_instance_valid(player) else Game.player_health
	Game.current_region = "ashmara"
	Game.pending_region = ""
	var spawn := Vector2(30.0 * 32, 33.0 * 32)
	match region_id:
		"mistwood":
			spawn = Vector2(45.0 * 32, 33.0 * 32)
		"frostveil":
			spawn = Vector2(37.0 * 32, 30.0 * 32)
		"emberfall":
			spawn = Vector2(52.0 * 32, 36.0 * 32)
		"forgotten_ruins":
			spawn = Vector2(46.0 * 32, 31.0 * 32)
		"stormhold":
			spawn = Vector2(43.0 * 32, 30.0 * 32)
	SaveManager.loaded_position = spawn
	Game.checkpoint = spawn
	Router.change_scene("res://src/world/world.tscn")


func _on_lightning() -> void:
	if player != null and player.camera:
		player.camera.shake(0.5 if Game.reduce_flashes else 1.5, 0.25)


func _on_died() -> void:
	Game.player_health = 0.0
	await get_tree().create_timer(1.2).timeout
	game_over.show_screen()


func _retry() -> void:
	Game.player_health = Game.player_max_health
	Game.player_stamina = Game.stamina_max()
	Game.pending_region = region_id
	Router.change_scene("res://src/world/region.tscn")


func _save_game() -> void:
	if SaveManager.save_game(player.global_position):
		Game.notify("Game saved.")
	else:
		Game.notify("Save failed.")


func _quit_to_menu() -> void:
	if Game.run_active and player != null and is_instance_valid(player):
		SaveManager.save_game(player.global_position)
	Game.run_active = false
	Router.change_scene("res://src/ui/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if cutscene.is_playing():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		pause_menu.open()
		return
	if event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		player.controllable = false
		inventory.closed.connect(_release, CONNECT_ONE_SHOT)
		inventory.open()
		return
	if event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		world_map.open()
		return
	if event.is_action_pressed("journal"):
		get_viewport().set_input_as_handled()
		journal.open()
		return
	if event.is_action_pressed("quick_save"):
		_save_game()


func _release() -> void:
	if inventory.visible or pause_menu.visible or world_map.visible or journal.visible:
		return
	player.controllable = true


func _process(delta: float) -> void:
	if player == null:
		return
	if cutscene.is_playing() or world_map.visible or journal.visible or inventory.visible:
		player.controllable = false


func _take_screenshot() -> void:
	_shot_watchdog()
	player.controllable = true
	var args := OS.get_cmdline_user_args()
	player.global_position = builder.anchors.get("lore", player.global_position) \
		+ Vector2(0, 60)
	player.facing = Vector2.UP
	var file := "shot_region_%s.png" % region_id
	if "--map" in args:
		Game.discover_region("mistwood")
		world_map.open()
		file = "shot_region_map.png"
	elif "--journal" in args:
		journal.open()
		file = "shot_region_journal.png"
	await get_tree().create_timer(1.2).timeout
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://.tools/" + file)
	img.save_png(path)
	print("SCREENSHOT ", path, " region=", region_id)
	_shot_done = true
	get_tree().quit()


func _shot_watchdog() -> void:
	await get_tree().create_timer(14.0, true).timeout
	if not _shot_done:
		print("SCREENSHOT TIMEOUT")
		get_tree().quit(1)
