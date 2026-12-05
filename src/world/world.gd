extends Node2D
## Ashmara region: integrates terrain, NPCs, farming, economy, story beats,
## the monster raid and the adventurers' guild.

const PLAYER_SCENE := preload("res://src/actors/player.tscn")
const ENEMY_SCENE := preload("res://src/actors/enemy.tscn")
const NPC_SCENE := preload("res://src/actors/npc.tscn")
const ESCORT_SCENE := preload("res://src/world/escort_guide.tscn")

## The road Talukdar walks from the awakening clearing to Ashmara. Every point
## sits on the painted road, which is why the route stays clear of the trees
## and buildings the vegetation pass later scatters.
const ESCORT_ROUTE := [
	Vector2(70.5, 44.8), Vector2(69, 45), Vector2(67, 43.5), Vector2(64, 42),
	Vector2(60, 40), Vector2(56, 38), Vector2(53, 36), Vector2(50, 35),
	Vector2(47, 33.5), Vector2(44, 33),
]
## Route indices where he stops, turns around and waits for the player. The
## route ends at the village threshold; the plaza itself is full of market
## props and he hands the player over there.
const ESCORT_CHECKPOINTS := [4, 7]
const AWAKEN_TILE := Vector2(69, 45)

@onready var ground: TileMapLayer = $Ground
@onready var overlay_layer: TileMapLayer = $OverlayLayer
@onready var entities: Node2D = $Entities
@onready var weather_root: Node2D = $Weather
@onready var canvas_mod: CanvasModulate = $CanvasModulate

var builder: WorldBuilder
var player: Player
var hud: HUD
var dialogue: DialogueBox
var pause_menu: PauseMenu
var game_over: GameOverScreen
var shop: ShopPanel
var craft: CraftPanel
var guild: GuildPanel
var notice: NoticePanel
var inventory: InventoryPanel
var home: HomePanel
var weather: WeatherSystem

var _npcs: Dictionary = {}
var _raid_active := false
var _raid_enemies: Array[Enemy] = []
var _boss: Enemy = null
var _boss_fight := false
var _lightning := 0.0
var _env_color := Color(1, 1, 1)
var _music := ""
var _amb := ""
var _region := ""
var _ambient: Node2D
var _leaves: CPUParticles2D
var _fireflies: CPUParticles2D
var _intro_running := false
var _game_over_shown := false
var _escort_npc: Npc = null
var _guide: EscortGuide = null
var _guide_arrow_was_visible := false
var _monster_safety := true
var _region_visit := ""
var _story_bosses: Dictionary = {}
var _defense_wave: Array[Enemy] = []
var _defense_active := false
var _adventurers: Array[Npc] = []
var world_map: WorldMap
var journal: StoryJournal
var cutscene: Cutscene
var diagnostics: GameDiagnostics = null
var _chapter_scene_busy := false
var _villagers: Array[Npc] = []


func _ready() -> void:
	add_to_group("world")
	Game.run_active = true
	Audio.clear_scene_audio()
	builder = WorldBuilder.new()
	builder.build(ground, overlay_layer, entities)
	_spawn_player()
	_create_ui()
	_spawn_npcs()
	_create_stations()
	# Localized loops: the plaza fire and the pond only speak when the player is
	# close, instead of being mixed into the global village bed.
	Audio.loop_positional("campfire", "campfire", builder.tile_pos(35.0, 34.0), 210.0, -6.0)
	Audio.loop_positional("pond", "water", builder.anchors.get("pond_reeds", Vector2.ZERO),
		200.0, -9.0)
	_create_gathering_spots()
	_create_animal_pens()
	_create_triggers()
	_spawn_regular_monsters()
	_spawn_boss()
	_create_ambient()
	weather = WeatherSystem.new()
	weather_root.add_child(weather)
	weather.set_weather(Game.weather)
	weather.lightning.connect(_on_lightning)
	Audio.play_music("explore")
	Audio.play_ambience("forest")
	_music = "explore"
	_amb = "forest"
	_region = "forest"
	_connect_plots()
	_spawn_adventurers()
	Game.day_changed.connect(_on_day_changed)
	Game.level_gained.connect(_on_level_up)
	Game.rank_exam_started.connect(_on_rank_exam_started)
	Game.quest_changed.connect(_on_quests_changed)
	_on_quests_changed()
	if "--perf-probe" in OS.get_cmdline_user_args():
		Game.flags["intro_done"] = true
		Game.flags["village_reached"] = true
		player.controllable = true
		_run_perf_probe()
		return
	if "--shot" in OS.get_cmdline_user_args():
		var shot_args := OS.get_cmdline_user_args()
		Game.flags["intro_done"] = true
		Game.flags["village_reached"] = true
		player.controllable = true
		if "--awaken" in shot_args or "--escort" in shot_args or "--arrival" in shot_args:
			Game.flags["village_reached"] = false
			Game.flags["intro_done"] = true
			Game.set_objective("Follow Talukdar west to Ashmara village.")
			if "--escort" in shot_args:
				player.global_position = builder.tile_pos(64.5, 42.6)
				_guide.global_position = builder.tile_pos(62.6, 42.0)
				_guide.begin(4)
			elif "--arrival" in shot_args:
				Game.flags["village_reached"] = true
				Game.flags["tools_given"] = true
				Game.flags["tutorial_step"] = 1
				# Set the chapter without its cinematic banners so the capture shows
				# the arrival frame itself rather than four overlapping toasts.
				Game.chapter = 2
				Game.chapter_changed.emit(2)
				Game.add_item("hoe", 1)
				Game.add_item("water", 1)
				Game.add_item("axe", 1)
				player.global_position = builder.tile_pos(41.5, 33.4)
				_guide.global_position = builder.tile_pos(43.2, 33.2)
				_guide.begin(8)
				Game.set_objective("Take the field path south and till a plot with the hoe (E).")
			else:
				_guide.global_position = player.global_position + Vector2(78, 10)
				_guide.begin(0)
			_guide.state = EscortGuide.GuideState.PAUSED
			_guide._pause_time = 30.0
			_guide.set_facing(player.global_position - _guide.global_position)
			player.facing = (_guide.global_position - player.global_position).normalized()
			player.camera.zoom = Vector2(1.15, 1.15)
		if "--diag" in shot_args and diagnostics != null:
			diagnostics.toggle()
			diagnostics._refresh()
		if "--settings" in shot_args:
			# Documentation capture: show the shipped levels without writing them
			# to the player's own settings file.
			Game.reset_audio_defaults()
			player.global_position = builder.tile_pos(28, 36)
		_take_screenshot("--farm" in shot_args)
		return
	if Game.flags.get("intro_done", false):
		player.controllable = true
		if Game.objective != "":
			Game.set_objective(Game.objective)
		_restore_raid_if_needed()
		if not bool(Game.flags.get("village_reached", false)):
			# A save made before the tools were handed over resumes the escort
			# at the nearest road point instead of leaving Talukdar behind.
			_start_escort(true)
		else:
			_release_intro_monsters()
			CombatFX.toast_banner(hud, "Ashmara Village")
	else:
		_play_intro()
	_update_environment(0.016)


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as Player
	var spawn := Game.checkpoint
	if SaveManager.loaded_position != Vector2.ZERO:
		spawn = SaveManager.loaded_position
		SaveManager.loaded_position = Vector2.ZERO
	player.position = spawn
	entities.add_child(player)
	player.add_to_group("player")
	player.died.connect(_on_player_died)
	player.controllable = false
	if player.camera:
		player.camera.limit_left = 0
		player.camera.limit_top = 0
		player.camera.limit_right = WorldBuilder.W * WorldBuilder.TILE
		player.camera.limit_bottom = WorldBuilder.H * WorldBuilder.TILE
		player.camera.add_to_group("shake_camera")
	player.health = Game.player_health if Game.player_health > 0.0 else Game.player_max_health


func _create_ui() -> void:
	hud = HUD.new()
	add_child(hud)
	hud.bind_player(player)

	dialogue = DialogueBox.new()
	add_child(dialogue)

	shop = ShopPanel.new()
	add_child(shop)
	craft = CraftPanel.new()
	add_child(craft)
	guild = GuildPanel.new()
	add_child(guild)
	notice = NoticePanel.new()
	add_child(notice)
	inventory = InventoryPanel.new()
	add_child(inventory)

	home = HomePanel.new()
	add_child(home)

	world_map = WorldMap.new()
	add_child(world_map)
	world_map.closed.connect(_on_panel_closed)
	journal = StoryJournal.new()
	add_child(journal)
	journal.closed.connect(_on_panel_closed)
	cutscene = Cutscene.new()
	add_child(cutscene)

	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.save_requested.connect(_save_game)
	pause_menu.settings_requested.connect(func() -> void: pause_menu.show_settings())
	pause_menu.menu_requested.connect(_quit_to_menu)

	game_over = GameOverScreen.new()
	add_child(game_over)
	game_over.retry_requested.connect(_retry)
	game_over.menu_requested.connect(_quit_to_menu)

	# Read-only development overlay. It exists only in debug builds or with an
	# explicit flag, and never adds cheats to a shipped build.
	if OS.is_debug_build() or "--diag" in OS.get_cmdline_user_args():
		diagnostics = GameDiagnostics.new()
		add_child(diagnostics)
		diagnostics.bind(self)


func _spawn_npcs() -> void:
	_spawn_guide()
	_add_npc("rahima", "Elder Rahima", "npc_villager", Vector2(27, 35.4), "s")
	_add_npc("rafi", "Merchant Rafi", "npc_villager", Vector2(29, 35.2), "s")
	_add_npc("karim", "Guildmaster Karim", "npc_villager", Vector2(34, 25.4), "s")
	_add_npc("lina", "Receptionist Lina", "npc_receptionist", Vector2(36, 26.2), "s")
	_add_npc("mitu", "Mitu", "npc_child", Vector2(36, 35.5), "w")
	_spawn_wandering_child()


## Talukdar is the one NPC who is not a static prop: he owns the opening
## escort, so he is spawned as a guide that can walk, wait and be recovered.
func _spawn_guide() -> void:
	_guide = ESCORT_SCENE.instantiate() as EscortGuide
	_guide.npc_id = "talukdar"
	_guide.speaker = "Talukdar"
	_guide.sheet_name = "npc_farmer"
	_guide.face_dir = "w"
	_guide.builder = builder
	_guide.route = _escort_route()
	_guide.checkpoints = ESCORT_CHECKPOINTS.duplicate()
	_guide.position = builder.tile_pos(ESCORT_ROUTE[0].x, ESCORT_ROUTE[0].y)
	_guide.name = "Npc_talukdar"
	entities.add_child(_guide)
	_guide.arrived.connect(_on_guide_arrived)
	_guide.zone.used.connect(func(_p: Node) -> void: _talk_to("talukdar"))
	_npcs["talukdar"] = _guide


func _escort_route() -> PackedVector2Array:
	var points := PackedVector2Array()
	for tile: Vector2 in ESCORT_ROUTE:
		points.append(builder.tile_pos(tile.x, tile.y))
	return points


## Mitu is a child, not a shopkeeper: she is the one ordinary villager who
## walks a small loop around the open plaza. Her points deliberately avoid the
## market stall, well and crate clusters so the route is readable.
func _spawn_wandering_child() -> void:
	var mitu: Npc = _npcs.get("mitu")
	if mitu == null:
		return
	mitu.schedule = [
		[7.0, 36.0, 35.5], [9.0, 33.0, 36.4], [11.5, 30.0, 36.2],
		[14.0, 27.0, 35.6], [17.0, 30.0, 36.2], [19.5, 36.0, 35.5],
	]
	mitu.walk_speed = 26.0
	_villagers.append(mitu)


func _add_npc(id: String, speaker: String, sheet: String, tile: Vector2, face: String) -> void:
	var npc := NPC_SCENE.instantiate() as Npc
	npc.npc_id = id
	npc.speaker = speaker
	npc.sheet_name = sheet
	npc.face_dir = face
	npc.position = builder.tile_pos(tile.x, tile.y)
	npc.name = "Npc_" + id
	entities.add_child(npc)
	npc.zone.used.connect(func(_p: Node) -> void: _talk_to(id))
	_npcs[id] = npc


func _spawn_adventurers() -> void:
	for data: Dictionary in QuestDB.ADVENTURERS:
		var npc := NPC_SCENE.instantiate() as Npc
		npc.npc_id = String(data["id"])
		npc.speaker = String(data["name"])
		npc.sheet_name = String(data["sheet"])
		npc.face_dir = "s"
		var home: Array = data.get("home", [34.0, 25.6])
		npc.position = builder.tile_pos(float(home[0]), float(home[1]))
		npc.name = "Adventurer_" + String(data["id"])
		entities.add_child(npc)
		npc.schedule = (data.get("schedule", []) as Array).duplicate(true)
		npc.zone.prompt = "Talk to %s, %s" % [String(data["name"]),
			String(data["title"])]
		var id := String(data["id"])
		npc.zone.used.connect(func(_p: Node) -> void: _talk_to(id))
		_npcs[id] = npc
		_adventurers.append(npc)


func _create_stations() -> void:
	_add_station(builder.anchors.get("market", Vector2.ZERO) + Vector2(0, 18),
		"Browse the market", _open_shop)
	_add_station(builder.anchors.get("board", Vector2.ZERO) + Vector2(0, 16),
		"Read the notice board", _open_notice)
	_add_station(builder.anchors.get("workbench", Vector2.ZERO) + Vector2(0, 12),
		"Use the workbench", _open_craft)
	_add_station(builder.anchors.get("kitchen", Vector2.ZERO),
		"Use the kitchen", _open_kitchen)
	_add_station(builder.anchors.get("forge", Vector2.ZERO),
		"Use the forge", _open_forge)
	_add_station(builder.anchors.get("home_door", Vector2.ZERO),
		"Enter your house", _open_home)
	_add_station(builder.anchors.get("guild_door", Vector2.ZERO),
		"Enter the guild hall", _enter_guild_hall)
	_add_station(builder.anchors.get("cave_mouth", Vector2.ZERO),
		"Enter the Whispering Cave", func() -> void: _enter_dungeon("whispering_cave"))
	_add_station(builder.anchors.get("ruin_arch", Vector2.ZERO),
		"Enter the Sunken Court", func() -> void: _enter_dungeon("sunken_ruins"))
	_add_station(builder.anchors.get("barrow_gate", Vector2.ZERO),
		"Enter the Storm Barrow", func() -> void: _enter_dungeon("storm_barrow"))
	_add_station(builder.anchors.get("shrine", Vector2.ZERO),
		"Examine the old shrine", _examine_shrine)
	_add_station(builder.anchors.get("pond_reeds", Vector2.ZERO),
		"Search the moonlit reeds", _examine_pond)
	# Phase 7 road gates. The story chapter decides which roads are open; the
	# reason is always shown instead of a silent refusal.
	_add_station(builder.tile_pos(46.5, 34.5), "Road east: Mistwood Swamp",
		func() -> void: _enter_region("mistwood"))
	_add_station(builder.tile_pos(50.5, 35.5), "Mountain track: Frostveil",
		func() -> void: _enter_region("frostveil"))
	_add_station(builder.tile_pos(54.5, 37.0), "Ash road: Emberfall Valley",
		func() -> void: _enter_region("emberfall"))
	_add_station(builder.tile_pos(58.0, 38.5), "Drowned road: Forgotten Ruins",
		func() -> void: _enter_region("forgotten_ruins"))
	_add_station(builder.tile_pos(62.5, 40.5), "King's road: Stormhold",
		func() -> void: _enter_region("stormhold"))


func _add_station(pos: Vector2, prompt: String, cb: Callable) -> void:
	if pos == Vector2.ZERO:
		return
	var zone := InteractZone.new()
	zone.prompt = prompt
	zone.position = pos
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 24.0
	shape.shape = circle
	zone.add_child(shape)
	zone.used.connect(func(_p: Node) -> void: cb.call())
	entities.add_child(zone)


func _create_triggers() -> void:
	var village := _make_trigger(Vector2(45, 33), Vector2(120, 90))
	village.body_entered.connect(func(_b: Node) -> void: _on_village_entered())

	var boss_zone := _make_trigger(Vector2(70, 12), Vector2(150, 110))
	boss_zone.body_entered.connect(func(_b: Node) -> void: _on_boss_zone())


func _make_trigger(tile: Vector2, size: Vector2) -> Area2D:
	var area := Area2D.new()
	area.position = builder.tile_pos(tile.x, tile.y)
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	area.add_child(shape)
	entities.add_child(area)
	return area


func _spawn_regular_monsters() -> void:
	# Nothing dangerous lives inside the awakening clearing or on the first
	# stretch of the escort road. The old goblin at (73, 47) stood four tiles
	# from the spawn and reached the player before the first line of dialogue.
	for spawn: Array in [
		["goblin", 61, 37], ["goblin", 66, 31], ["goblin", 76, 40],
		["slime", 52, 42], ["slime", 56, 44], ["slime", 55, 48],
		["goblin", 48, 38], ["slime", 61, 25],
	]:
		_spawn_enemy(String(spawn[0]), float(spawn[1]), float(spawn[2]))


## Shortest distance from a point to the escort road, used to keep monsters
## from patrolling across the opening walk.
func _distance_to_route(point: Vector2) -> float:
	var best := INF
	var route := _escort_route()
	for i in route.size() - 1:
		var a := route[i]
		var b := route[i + 1]
		var ab := b - a
		var t := clampf((point - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
		best = minf(best, point.distance_to(a + ab * t))
	return best


func _spawn_enemy(kind: String, tx: float, ty: float) -> Enemy:
	var e := ENEMY_SCENE.instantiate() as Enemy
	if e == null:
		return null
	e.configure(kind)
	e.position = builder.tile_pos(tx, ty)
	# A safety corridor around the opening: these monsters still patrol and can
	# be fought, but they do not hunt until the escort is over.
	if _monster_safety and not bool(Game.flags.get("village_reached", false)) \
			and kind != "boss":
		var start := builder.tile_pos(AWAKEN_TILE.x, AWAKEN_TILE.y)
		if e.position.distance_to(start) < 560.0 or _distance_to_route(e.position) < 280.0:
			e.passive = true
	e.name = "Enemy_%s_%d" % [kind, entities.get_child_count()]
	entities.add_child(e)
	_raid_enemies.append(e)
	if kind == "boss":
		_boss = e
	return e


func _spawn_boss() -> void:
	if Game.flags.get("boss_defeated", false):
		return
	var boss := _spawn_enemy("boss", 70, 11)
	if boss == null:
		return
	boss.name = "Gorehorn"
	boss.set_physics_process(false)
	boss.died.connect(_on_boss_died)
	boss.health_changed.connect(func(cur: float, mx: float) -> void:
		if _boss_fight:
			hud.update_boss(cur, mx)
			hud.set_boss_phase(boss.phase))


func _connect_plots() -> void:
	for plot: FarmPlot in builder.plots:
		plot.harvested.connect(_on_harvest)
		plot.tended.connect(_on_plot_tended)
	for node: Node in get_tree().get_nodes_in_group("gatherables"):
		if node.has_signal("gathered"):
			node.gathered.connect(_on_gathered)


# ------------------------------------------------------------------- story
## Plays a chapter's opening cinematic once, then hands control back. The
## guard keeps a double trigger (two systems firing in one frame) from
## stacking two cutscenes and freezing the player behind the second one.
func _advance_chapter_to(num: int) -> void:
	if _chapter_scene_busy or Game.chapter >= num:
		return
	if not Game.start_chapter(num):
		return
	_chapter_scene_busy = true
	player.controllable = false
	await cutscene.play(StoryDB.beats_for(num),
		{"player": player, "camera": player.camera, "weather": weather})
	_chapter_scene_busy = false
	player.controllable = true


func _relation_lines(id: String) -> Array:
	var lines: Array = StoryDB.lines_for(id, Game.relationship_name(id)).duplicate()
	return lines


## Villagers accept a gift when you visit with something they like. One item
## per conversation, so friendship cannot be bought in a single stack.
func _maybe_gift(id: String) -> bool:
	for item_id: String in StoryDB.likes(id):
		if Game.item_count(item_id) > 0:
			return Game.gift(id, item_id)
	return false


func _enter_region(id: String) -> void:
	if Router.transitioning or player == null:
		return
	if not Game.region_gate_open(id):
		Game.notify(Game.region_gate_reason(id))
		Audio.play_sfx("ui_back", 0.05, 0.6)
		return
	Game.pending_region = id
	Game.player_health = player.health if is_instance_valid(player) else Game.player_health
	Game.dungeon_id = ""
	SaveManager.loaded_position = Vector2.ZERO
	Audio.play_sfx("ui_confirm", 0.05, 0.8)
	Router.change_scene("res://src/world/region.tscn")


## The forest half of the opening: Talukdar is already at the player's side,
## speaks to them, and then actually walks them to the village. The prologue
## owns the storm and the city; this scene owns the hand-off into gameplay.
func _play_intro() -> void:
	_intro_running = true
	player.controllable = false
	canvas_mod.color = Color(0.28, 0.3, 0.46)
	if not bool(Game.flags.get("prologue_done", false)):
		await get_tree().create_timer(0.8).timeout
		await dialogue.run("", [
			"Rain. Then a white flash.",
			"Ashraful had been lying beside the road, empty pockets, empty stomach.",
			"The storm took him somewhere else.",
		])
		Router.flash(Color(1.0, 0.98, 0.9, 0.95), 0.5)
		Audio.play_sfx("thunder", 0.0, 1.0)
		await get_tree().create_timer(0.9).timeout
	Audio.play_music("village", 1.5)
	_frame_awakening()
	await dialogue.run("Talukdar", [
		"Hey. Hey! Can you hear me?",
		"Easy. Do not sit up too fast. The storm dropped you right in my clearing.",
		"I am Talukdar. I farm south of here, past the village. Can you stand?",
	])
	await dialogue.run("Ashraful", [
		"...I think so. Where is this?",
	])
	await dialogue.run("Talukdar", [
		"Ashmara. The edge of the world, some say.",
		"Come on. I will walk you in - the wood is no place to wake up alone.",
		"Stay close and keep to the road. Everyone works here, even the ones who arrive by lightning.",
	])
	Game.flags["intro_done"] = true
	Game.flags["met_farmer"] = true
	Game.time_of_day = 8.0 * 60.0
	weather.set_weather("clear")
	player.controllable = true
	_intro_running = false
	_start_escort(false)


## A short framing beat: look at Talukdar before the first line so neither
## character is off-camera or lost behind a tree.
func _frame_awakening() -> void:
	if player == null or _guide == null or not is_instance_valid(_guide):
		return
	player.facing = (_guide.global_position - player.global_position).normalized()
	_guide.global_position = player.global_position + Vector2(78, 10)
	_guide.set_facing(player.global_position - _guide.global_position)
	var cam := player.camera
	if cam == null:
		return
	var tw := create_tween()
	tw.tween_property(cam, "zoom", Vector2(1.12, 1.12), 0.8)
	tw.tween_interval(0.5)
	tw.tween_property(cam, "zoom", Vector2(1.0, 1.0), 0.9)


## Start (or resume) the walk to Ashmara. `resume` is used when a save is
## loaded mid-escort: Talukdar reappears on the nearest road point.
func _start_escort(resume: bool = false) -> void:
	if _guide == null or not is_instance_valid(_guide):
		return
	if bool(Game.flags.get("village_reached", false)):
		return
	var index := 0
	if resume:
		index = _guide.nearest_route_index(player.global_position)
		if _guide.global_position.distance_to(player.global_position) > 460.0:
			_guide.global_position = _guide.route[index] + Vector2(-34, 0)
		Game.notify("Talukdar is waiting on the road west.")
	_guide.begin(index)
	Game.flags["escort_started"] = true
	Game.set_objective("Follow Talukdar west to Ashmara village.")
	if not resume:
		CombatFX.toast_banner(hud, "FOLLOW TALUKDAR")
		Game.notify("He walks ahead and waits if you fall behind. Keep to the road.")


func _on_guide_arrived() -> void:
	if bool(Game.flags.get("village_reached", false)):
		return
	# Fallback for a route finish just outside the trigger: the escort cannot
	# end with the guide standing one tile short of the village.
	var village := builder.tile_pos(44, 33)
	if player != null and player.global_position.distance_to(village) < 220.0:
		_on_village_entered()


## The opening corridor is cleared the moment the escort is over, not before:
## normal aggression applies everywhere else the whole time.
func _release_intro_monsters() -> void:
	_monster_safety = false
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Enemy
		if enemy != null:
			enemy.passive = false


func _update_guide(_delta: float) -> void:
	if _guide == null or not is_instance_valid(_guide):
		return
	var active := _guide.started and not _guide.finished
	var screen := _guide.get_global_transform_with_canvas().origin
	var vp := get_viewport_rect().size
	var margin := 30.0
	var on_screen := screen.x > margin and screen.x < vp.x - margin \
		and screen.y > margin and screen.y < vp.y - margin
	if hud != null:
		hud.set_guide_hint(screen, on_screen, active)
	if active and not _guide_arrow_was_visible and not on_screen:
		_guide_arrow_was_visible = true
	elif on_screen:
		_guide_arrow_was_visible = false


## Tutorial steps advance monotonically; a player who does things out of order
## is never pushed back to an earlier instruction.
func _tutorial_set(step: int, text: String) -> void:
	var current := int(Game.flags.get("tutorial_step", 0))
	if step <= current:
		return
	Game.flags["tutorial_step"] = step
	Game.set_objective(text)


func _on_plot_tended(action: String) -> void:
	match action:
		"till":
			_tutorial_set(2, "Plant rice seeds in the tilled plot (E).")
		"plant":
			_tutorial_set(3, "Water the planted plot (E).")
		"water":
			_tutorial_set(4, "Wait for the crop to ripen, then harvest it (E).")
		"fertilize":
			_tutorial_set(4, "Wait for the crop to ripen, then harvest it (E).")


func _on_gathered(resource: String, _amount: int) -> void:
	if resource != "wood":
		return
	if int(Game.flags.get("tutorial_step", 0)) == 5:
		_tutorial_set(6, "Split the logs into firewood at the workbench (E).")


func _update_tutorial_market() -> void:
	var step := int(Game.flags.get("tutorial_step", 0))
	if step == 6 and Game.item_count("firewood") > 0:
		_tutorial_set(7, "Sell firewood or a harvest at Rafi's stall.")
	elif step == 7 and int(Game.ledger_today.get("income", 0)) > 0:
		_tutorial_set(8, "Buy a seed or a tool from Rafi's stall.")
	elif step == 8 and int(Game.ledger_today.get("expenses", 0)) > 0:
		_tutorial_set(9, "The village is quiet. Explore, or speak to Elder Rahima by the well.")


func _on_village_entered() -> void:
	if not Game.flags.get("intro_done", false):
		return
	if Game.flags.get("village_reached", false):
		return
	Game.flags["village_reached"] = true
	Game.flags["escort_done"] = true
	Game.checkpoint = Vector2(28 * 32, 33 * 32)
	if _guide != null and is_instance_valid(_guide):
		_guide.arrive()
	player.controllable = false
	# The escort is done: the wood is dangerous again on the way back out.
	_release_intro_monsters()
	Audio.play_music("village", 1.2)
	await get_tree().create_timer(0.4).timeout
	await dialogue.run("Talukdar", [
		"There she is. Ashmara. Small, stubborn, and still standing.",
		"You walked the whole road. Most people I find do not.",
	])
	if not bool(Game.flags.get("tools_given", false)):
		await dialogue.run("Talukdar", [
			"Take this hoe, a watering can, and my old axe. The field south of the plaza is yours.",
			"Plant these seeds. Water them. In a few days you eat - or you sell.",
		])
		Game.add_item("hoe", 1)
		Game.add_item("water", 1)
		Game.add_item("axe", 1)
		Game.add_item("seed_rice", 4)
		Game.add_item("seed_carrot", 3)
		Game.add_item("seed_cabbage", 2)
		Game.add_coins(25)
		Audio.play_sfx("pickup", 0.05, 0.9)
		Game.flags["tools_given"] = true
		Game.flags["tutorial_step"] = 1
		Game.set_objective("Take the field path south and till a plot with the hoe (E).")
	else:
		Game.set_objective("Take the field path south and till a plot with the hoe (E).")
	await dialogue.run("Merchant Rafi", [
		"New face! Rafi runs the stall. Seeds, tonics, a fair price.",
		"Bring me crops and I will bring you coin. The notice board has supply contracts.",
	])
	await _advance_chapter_to(2)
	player.controllable = true
	CombatFX.toast_banner(hud, "ASHMARA VILLAGE")
	Game.notify("Press I for your satchel. Press E to use a tool or talk.")


func _on_harvest(_crop: String) -> void:
	var harvests := int(Game.flags.get("harvests", 0))
	if harvests == 1:
		# First harvest: teach the gathering half of the loop before the raid.
		_tutorial_set(5, "Chop a tree by the road for wood (E with the axe).")
		Game.start_chapter(3)
	elif harvests >= 2 and not bool(Game.flags.get("raid_done", false)) \
			and not bool(Game.flags.get("raid_started", false)):
		await get_tree().create_timer(1.2).timeout
		_start_raid()


func _start_raid() -> void:
	if _raid_active or bool(Game.flags.get("raid_done", false)):
		return
	_raid_active = true
	Game.flags["raid_started"] = true
	player.controllable = false
	await Router.fade_out(0.8)
	Game.time_of_day = 21.0 * 60.0
	weather.set_weather("storm")
	Audio.play_music("boss", 1.0)
	await Router.fade_in(0.7)
	await dialogue.run("Elder Rahima", [
		"Monsters on the east road! They smelled the harvest.",
		"Ashraful - you fought on the road, did you not? Please. Hold them here.",
	])
	Game.set_objective("Defend Ashmara! Defeat the raiders.")
	player.controllable = true
	_spawn_raid_wave()


func _spawn_raid_wave() -> void:
	_raid_enemies.clear()
	for spawn: Array in [
		["goblin", 46, 31], ["goblin", 47, 35], ["goblin", 44, 33],
		["slime", 45, 29], ["ogre", 48, 33],
	]:
		var e := _spawn_enemy(String(spawn[0]), float(spawn[1]), float(spawn[2]))
		if e != null:
			e.died.connect(_on_raid_enemy_died)
	CombatFX.toast_banner(hud, "DEFEND ASHMARA")


func _on_raid_enemy_died(_e: Enemy) -> void:
	call_deferred("_check_raid_cleared")


func _check_raid_cleared() -> void:
	if not _raid_active:
		return
	for e in _raid_enemies:
		if is_instance_valid(e) and not e.dead:
			return
	_raid_cleared()


func _raid_cleared() -> void:
	_raid_active = false
	Game.flags["raid_done"] = true
	player.controllable = false
	Audio.play_music("village", 1.2)
	weather.set_weather("clear")
	Game.time_of_day = 7.0 * 60.0
	Game.add_xp(70)
	Game.add_coins(90)
	await get_tree().create_timer(1.0).timeout
	await dialogue.run("Elder Rahima", [
		"It is over. You stood between them and our homes.",
		"Talukdar was right about you.",
	])
	await dialogue.run("Guildmaster Karim", [
		"I saw that fight. Footwork, timing, no panic.",
		"The adventurers' guild needs people like you. Come to the hall north of the plaza.",
	])
	Game.flags["guild_unlocked"] = true
	Game.set_objective("Visit the Adventurers' Guild north of the plaza.")
	await _advance_chapter_to(4)
	_release_movement()
	CombatFX.toast_banner(hud, "GUILD UNLOCKED")


func _restore_raid_if_needed() -> void:
	if bool(Game.flags.get("raid_started", false)) and not bool(Game.flags.get("raid_done", false)):
		_raid_active = true
		_spawn_raid_wave()
		Game.set_objective("Defend Ashmara! Defeat the raiders.")


func _talk_to(id: String) -> void:
	var npc: Npc = _npcs.get(id)
	if npc == null or _intro_running or _chapter_scene_busy:
		return
	if cutscene != null and cutscene.is_playing():
		return
	player.controllable = false
	player.facing = (npc.global_position - player.global_position).normalized()
	Game.greet(id)
	match id:
		"talukdar":
			await dialogue.run("Talukdar", _talukdar_lines())
		"rahima":
			await dialogue.run("Elder Rahima", _rahima_lines())
		"rafi":
			await dialogue.run("Merchant Rafi", [
				"Seeds, tonics, and a good price on your harvest.",
				"Step up to the stall whenever you like.",
			])
			player.controllable = true
			_open_shop()
			return
		"karim":
			await _guildmaster()
		"lina":
			await _receptionist()
		"rin", "sable", "bram":
			await dialogue.run(String(QuestDB.adventurer_by_id(id).get("name", "Adventurer")),
				_adventurer_lines(id))
		"mitu":
			await dialogue.run("Mitu", [
				"Did you really fall out of the sky?",
				"When I grow up I want to hit monsters like you do.",
							"...but also farm. Farming is safer.",
		])
	if StoryDB.person(id).size() > 0:
		var extra := _relation_lines(id)
		if not extra.is_empty():
			await dialogue.run(String(StoryDB.person(id).get("name", id)), extra)
		if _maybe_gift(id):
			await dialogue.run(String(StoryDB.person(id).get("name", id)),
				[Game.gift_line(id)])
	_release_movement()


func _adventurer_lines(id: String) -> Array:
	var data := QuestDB.adventurer_by_id(id)
	var lines: Array = (data.get("lines", []) as Array).duplicate()
	if id == "rin":
		lines = (data.get("rival_lines", []) as Array).duplicate()
		lines.append("Guild record: you %d quests, me %d. Renown %d against %d. %s" % [
			int(Game.stats.get("quests_done", 0)), int(Game.rival.get("quests", 0)),
			Game.guild_xp, int(Game.rival.get("renown", 0)),
			"Try to keep up." if Game.guild_xp < int(Game.rival.get("renown", 0))
			else "...Fine. You are keeping up."])
	elif not Game.commissions.is_empty():
		lines.append(QuestDB.rumor_for_day(Game.day))
	return lines


func _enter_guild_hall() -> void:
	if Router.transitioning:
		return
	Game.player_health = player.health if is_instance_valid(player) else Game.player_health
	Game.dungeon_id = ""
	SaveManager.loaded_position = Vector2.ZERO
	Router.change_scene("res://src/world/guild_hall.tscn")


func _enter_dungeon(id: String) -> void:
	if Router.transitioning:
		return
	var info: Dictionary = QuestDB.DUNGEONS.get(id, {})
	if info.is_empty():
		return
	if not Game.dungeon_unlocked(id):
		Game.notify("Rank %s licence required for %s." % [String(info.get("rank", "F")),
			String(info.get("name", "that place"))])
		Audio.play_sfx("ui_back", 0.05, 0.6)
		return
	Game.dungeon_id = id
	Game.dungeon_return = player.global_position
	Game.player_health = player.health if is_instance_valid(player) else Game.player_health
	Game.register_region(String(info.get("region", "deeps")))
	SaveManager.loaded_position = Vector2.ZERO
	Audio.play_sfx("ui_confirm", 0.05, 0.9)
	Router.change_scene("res://src/world/dungeon.tscn")


func _examine_shrine() -> void:
	player.controllable = false
	await dialogue.run("Old Shrine", [
		"Moss covers a name worn down to a single stroke.",
		"Someone still leaves dried flowers at the base. A missing relic sits in the niche.",
	])
	Game.discover_secret("shrine")
	Game.add_item("ancient_relic", 1)
	Audio.play_sfx("pickup", 0.05, 0.9)
	_release_movement()


func _examine_pond() -> void:
	player.controllable = false
	await dialogue.run("Moonlit Reeds", [
		"Moonbells ring the pond in a circle only visible at dusk.",
		"Whoever planted them meant for someone to find this.",
	])
	Game.discover_secret("pond_glow")
	Game.add_item("crop_moonbell", 1)
	Audio.play_sfx("pickup", 0.05, 0.9)
	_release_movement()


func _on_rank_exam_started(kind: String, count: int) -> void:
	if kind == "" or count <= 0:
		return
	for i in count:
		var enemy := _spawn_enemy(kind, 33.0 + float(i) * 2.0, 29.5 + float(i % 2))
		if enemy != null:
			enemy.is_exam = true
	CombatFX.toast_banner(hud, "PROMOTION TRIAL")
	Game.notify("The guild examiner released %d %s. Prove yourself." % [count,
		kind.capitalize()])


func _on_quests_changed() -> void:
	_ensure_story_boss("m8", "thunder_herald", Vector2(70, 18))
	_ensure_story_boss("m9", "world_breaker", Vector2(47, 18))
	if Game.completed_quests.size() >= 1 and Game.chapter >= 5 and Game.chapter < 6:
		Game.start_chapter(6)
	if Game.inscriptions_read() >= StoryDB.inscription_count() and Game.chapter < 7:
		call_deferred("_advance_chapter_to", 7)


func _ensure_story_boss(quest_id: String, kind: String, tile: Vector2) -> void:
	if Game.active_quest(quest_id).is_empty():
		return
	if int(Game.killed.get(kind, 0)) > 0:
		return
	if _story_bosses.has(kind) and is_instance_valid(_story_bosses[kind]):
		return
	var boss := _spawn_enemy(kind, tile.x, tile.y)
	if boss == null:
		return
	_story_bosses[kind] = boss
	boss.died.connect(func(_e: Enemy) -> void:
		_story_bosses.erase(kind)
		CombatFX.toast_banner(hud, "%s FALLS" % kind.replace("_", " ").to_upper()))
	Game.notify("A story beast has appeared: %s." % kind.replace("_", " ").capitalize())


func _start_defense_event() -> void:
	if _defense_active or not Game.defense_pending():
		return
	_defense_active = true
	player.controllable = false
	await Router.fade_out(0.5)
	Game.time_of_day = 21.0 * 60.0
	weather.set_weather("storm")
	Audio.play_music("boss", 0.8)
	await Router.fade_in(0.5)
	await dialogue.run("Elder Rahima", [
		"Raiders at the gate! They came out of the storm.",
		"Guild or no guild, Ashmara needs you on the line.",
	])
	Game.set_objective("Defend Ashmara!")
	CombatFX.toast_banner(hud, "DEFEND ASHMARA")
	_defense_wave.clear()
	var kinds := ["goblin", "slime", "goblin_archer", "ogre", "storm_champion"]
	var target := mini(10, maxi(3, Game.defense_target()))
	for i in target:
		var kind := String(kinds[mini(kinds.size() - 1, i / 2)])
		var enemy := _spawn_enemy(kind, 44.0 + float(i % 3) * 2.0,
			30.0 + float(i / 3) * 2.0)
		if enemy != null:
			enemy.died.connect(_on_defense_enemy_died)
			_defense_wave.append(enemy)
	player.controllable = true


func _on_defense_enemy_died(_e: Enemy) -> void:
	call_deferred("_check_defense_cleared")


func _check_defense_cleared() -> void:
	if not _defense_active:
		return
	for e in _defense_wave:
		if is_instance_valid(e) and not e.dead:
			return
	_defense_active = false
	Audio.play_music("village", 1.2)
	weather.set_weather("clear")
	Game.set_objective("Report to the guild for the defense bounty.")
	CombatFX.toast_banner(hud, "RAID BROKEN")


func _update_escort(delta: float) -> void:
	var active := not Game.escort.is_empty() \
		and not Game.active_quest(String(Game.escort.get("quest", ""))).is_empty()
	if not active:
		if _escort_npc != null and is_instance_valid(_escort_npc):
			_escort_npc.queue_free()
		_escort_npc = null
		return
	if _escort_npc == null or not is_instance_valid(_escort_npc):
		_escort_npc = NPC_SCENE.instantiate() as Npc
		_escort_npc.speaker = "Traveller"
		_escort_npc.sheet_name = "npc_villager"
		_escort_npc.face_dir = "s"
		_escort_npc.position = player.global_position + Vector2(-34, 18)
		entities.add_child(_escort_npc)
		_escort_npc.zone.enabled = false
		Game.notify("Your escort is following. Keep them alive to the east wood marker.")
		return
	var target := player.global_position + Vector2(-34, 18)
	if _escort_npc.global_position.distance_to(target) > 12.0:
		_escort_npc.global_position = _escort_npc.global_position.move_toward(
			target, 96.0 * delta)


func _update_region_visit() -> void:
	var p := player.global_position
	var region := "eastwood"
	if p.x < 44.0 * 32.0 and p.y > 18.0 * 32.0 and p.y < 47.0 * 32.0:
		region = "ashmara"
	elif p.x < 14.0 * 32.0 and p.y < 30.0 * 32.0:
		region = "barrow"
	Game.current_region = "ashmara"
	if region != _region_visit:
		_region_visit = region
		Game.register_region(region)
	if region == "eastwood" and Game.chapter >= 3:
		Game.discover_region("whispering_forest")


## Talukdar's conversation follows the run: the road, the first farming days,
## the weather, the hour, the guild rank and the raid. He is the mentor, so he
## should never repeat the same two lines after the player has done something.
func _talukdar_lines() -> Array:
	if not bool(Game.flags.get("village_reached", false)):
		return [
			"Keep to the road. I am not going on without you.",
			"The village is west, past the bend. You will see the lanterns.",
		]
	if bool(Game.flags.get("raid_done", false)):
		var after: Array = [
			"The field kept us fed through the raid. You kept us alive.",
			"The guild will take you now. Go on - you earned it.",
		]
		if Game.guild_rank >= 2:
			after.append("Rank %s. I used to worry about you. Now I just worry about the weather."
				% Game.rank_name())
		elif Game.rank_name() == "F":
			after.append("Lina still has work on that board. A licence means nothing until it is used.")
		if Game.is_night():
			after.append("Go home. Even heroes need sleep before a harvest.")
		return after
	if bool(Game.flags.get("tools_given", false)):
		var lines: Array = []
		if Game.weather == "rain" or Game.weather == "storm":
			lines.append("Good rain. The field drinks it, and you save the walk with the can.")
		elif Game.is_night():
			lines.append("Late. The crops do not mind, but you should sleep.")
		else:
			lines.append("Water the crops after planting, or they will not grow.")
		lines.append("Chop trees by the road for wood. Rocks give stone. Everything sells.")
		if int(Game.flags.get("tutorial_step", 0)) >= 4:
			lines.append("The first harvest is the hard one. After that it is weather and stubbornness.")
		return lines
	return ["Follow the road west. The village is not far."]


func _rahima_lines() -> Array:
	if bool(Game.flags.get("raid_done", false)):
		return [
			"The guild hall is north of the plaza. Karim is waiting.",
			"Rest when you need to. A hero who collapses is just a story.",
		]
	return [
		"You arrived with the storm. Ashmara has seen stranger things.",
		"Work the land first. A full stomach makes a steady hand.",
	]


func _guildmaster() -> void:
	if not bool(Game.flags.get("raid_done", false)):
		await dialogue.run("Guildmaster Karim", [
			"The guild takes proven fighters only.",
			"Show me you can protect this village, then we talk.",
		])
		return
	if not bool(Game.flags.get("guild_joined", false)):
		await dialogue.run("Guildmaster Karim", [
			"Karim. Guildmaster of Ashmara.",
			"You held the east road alone. Lina at the desk will register you.",
			"Ranks run F to S. Start at F. Earn the rest.",
		])
		_release_movement()
		return
	_open_guild()


func _receptionist() -> void:
	if not bool(Game.flags.get("raid_done", false)):
		await dialogue.run("Receptionist Lina", [
			"Registration opens after a trial. The guild has to see you fight.",
			"Help around the village. Trouble always finds a harvest.",
		])
		_release_movement()
		return
	if not bool(Game.flags.get("guild_joined", false)):
		await dialogue.run("Receptionist Lina", [
			"Karim told me about the raid. I handle registration.",
			"Name: Ashraful. Rank: F. That is where everyone starts.",
			"Commissions are on the board behind me - hunts and deliveries.",
		])
		Game.flags["guild_joined"] = true
		Game.add_guild_xp(25)
		Game._refresh_commissions()
		Game.set_objective("Accept a commission at the guild.")
		Audio.play_sfx("ui_confirm", 0.05, 0.9)
		CombatFX.toast_banner(hud, "GUILD MEMBER - RANK F")
		# The guild board opens straight away: the promotion is the reward, and
		# a cinematic behind a panel would steal the moment.
		Game.start_chapter(5)
		_open_guild()
		return
	_open_guild()


# ------------------------------------------------------------------ panels
func _open_shop() -> void:
	player.controllable = false
	shop.closed.connect(_on_panel_closed, CONNECT_ONE_SHOT)
	shop.open()


func _open_craft(station: String = "workbench") -> void:
	player.controllable = false
	craft.station = station
	craft.closed.connect(_on_panel_closed, CONNECT_ONE_SHOT)
	craft.open()


func _open_kitchen() -> void:
	_open_craft("kitchen")


func _open_forge() -> void:
	_open_craft("forge")


func _open_home() -> void:
	player.controllable = false
	home.closed.connect(_on_panel_closed, CONNECT_ONE_SHOT)
	home.open()


func _create_gathering_spots() -> void:
	for i in 4:
		var spot := FishingSpot.new()
		spot.spot_id = "pond_%d" % i
		var at: Vector2 = [Vector2(58, 14.2), Vector2(52.6, 19),
			Vector2(63.8, 22), Vector2(58, 23.8)][i]
		spot.position = builder.tile_pos(at.x, at.y)
		spot.name = "FishingSpot_%d" % i
		entities.add_child(spot)


func _create_animal_pens() -> void:
	for kind: String in ["coop", "barn"]:
		var pen := AnimalPen.new()
		pen.pen_kind = kind
		pen.name = "Pen_" + kind
		var anchor: Vector2 = builder.anchors.get(kind, Vector2.ZERO)
		if anchor == Vector2.ZERO:
			continue
		pen.position = anchor + Vector2(0, 8)
		entities.add_child(pen)
		pen.setup(kind)


func _open_guild() -> void:
	player.controllable = false
	guild.closed.connect(_on_panel_closed, CONNECT_ONE_SHOT)
	guild.open()


func _open_notice() -> void:
	player.controllable = false
	notice.closed.connect(_on_panel_closed, CONNECT_ONE_SHOT)
	notice.open()


func _any_panel_open() -> bool:
	if cutscene != null and is_instance_valid(cutscene) and cutscene.is_playing():
		return true
	for panel in [shop, craft, guild, notice, inventory, home, pause_menu, game_over,
			world_map, journal]:
		if panel != null and is_instance_valid(panel) and (panel as Node).is_inside_tree() \
				and (panel as CanvasLayer).visible:
			return true
	return false


func _dialogue_open() -> bool:
	return dialogue != null and is_instance_valid(dialogue) and dialogue._active


func _release_movement() -> void:
	## Only hand control back when nothing is holding the player still.
	## Dialogue handlers used to unlock after opening a panel, which let the
	## player walk around behind an open guild board.
	if _intro_running or _any_panel_open() or _dialogue_open():
		return
	player.controllable = true


func _on_panel_closed() -> void:
	_release_movement()


# -------------------------------------------------------------------- boss
func _on_boss_zone() -> void:
	if _boss == null or not is_instance_valid(_boss) or _boss.dead:
		return
	if _boss_fight:
		return
	_boss_fight = true
	player.controllable = false
	_boss.set_physics_process(false)
	# Cinematic beat: the camera leans in, the ground shakes, then Gorehorn
	# wakes. Control returns only after the dialogue closes.
	var cam := player.camera
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(cam, "zoom", Vector2(1.24, 1.24), 1.1)
	tw.tween_property(cam, "offset", Vector2(0, 0), 0.6)
	Audio.play_music("boss", 1.0)
	Audio.play_sfx("boss_roar", 0.06, 1.0)
	cam.shake(8.0, 1.0)
	CombatFX.effect(_boss.get_parent(), _boss.global_position - Vector2(0, 18), "dust")
	CombatFX.toast_banner(hud, "GOREHORN")
	_boss.set_physics_process(true)
	hud.show_boss("Gorehorn, the Old Road Ogre", _boss.max_health)
	Game.set_objective("Defeat Gorehorn.")
	await dialogue.run("Gorehorn", [
		"SMALL. THING. THIS ROAD IS MINE.",
		"COME. I WILL PLANT YOU.",
	])
	var back := create_tween()
	back.tween_property(cam, "zoom", Vector2(1.0, 1.0), 0.7)
	player.controllable = true


func _on_boss_died(_e: Enemy) -> void:
	_boss_fight = false
	hud.hide_boss()
	hud.set_boss_phase(1)
	Game.flags["boss_defeated"] = true
	Game.add_coins(120)
	Game.add_xp(120)
	Game.set_objective("Gorehorn is dead. The east wood is safe.")
	Audio.play_music("explore", 1.5)
	CombatFX.toast_banner(hud, "GOREHORN DEFEATED")
	# The kill gets room to breathe: hold the camera, then pull back out.
	var cam := player.camera
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(cam, "zoom", Vector2(1.3, 1.3), 0.5)
	tw.tween_property(cam, "offset", Vector2(0, -10), 0.5)
	cam.shake(9.0, 0.9)
	await get_tree().create_timer(1.6).timeout
	var out := create_tween()
	out.tween_property(cam, "zoom", Vector2(1.0, 1.0), 0.9)
	out.tween_callback(func() -> void: player.controllable = true)


# ------------------------------------------------------------------ events
func _on_day_changed(day: int) -> void:
	CombatFX.toast_banner(hud, "Day %d" % day)
	var fest := Game.festival_today()
	if not fest.is_empty():
		CombatFX.toast_banner(hud, String(fest.get("name", "Festival")).to_upper())
		Game.notify(String(fest.get("blurb", "")))
	if weather.current() == "rain" or weather.current() == "storm":
		for plot: FarmPlot in builder.plots:
			plot.water_plant()
	if Game.defense_pending() and not _defense_active:
		_start_defense_event()


func _on_level_up(lv: int) -> void:
	CombatFX.toast_banner(hud, "LEVEL %d" % lv)


func _on_lightning() -> void:
	# Fewer flashes keeps the world lightning to a short, dim pulse instead of
	# a full-screen white-out; the camera shake follows the same scaling.
	_lightning = 0.35 if Game.reduce_flashes else 1.0
	player.camera.shake(0.7 if Game.reduce_flashes else 2.0, 0.3)


func _on_player_died() -> void:
	if _game_over_shown:
		return
	_game_over_shown = true
	Game.player_health = 0.0
	await get_tree().create_timer(1.4).timeout
	game_over.show_screen()


func _retry() -> void:
	Game.player_health = Game.player_max_health
	Game.player_stamina = Game.stamina_max()
	# Dying before the escort ends puts Ashraful back in the clearing and
	# restarts the walk instead of stranding him in the village early.
	if not bool(Game.flags.get("village_reached", false)):
		Game.checkpoint = Vector2(AWAKEN_TILE.x * 32, AWAKEN_TILE.y * 32)
	else:
		Game.checkpoint = Vector2(27 * 32, 34 * 32)
	Router.change_scene("res://src/world/world.tscn")


func _quit_to_menu() -> void:
	# The pause entry is labelled "Save & Main Menu"; honour that by saving the
	# current run before leaving the world.
	if Game.run_active and player != null and is_instance_valid(player):
		SaveManager.save_game(player.global_position)
	Game.run_active = false
	get_tree().paused = false
	Router.change_scene("res://src/ui/main_menu.tscn")


func _save_game() -> void:
	if SaveManager.save_game(player.global_position):
		Game.notify("Game saved.")
		Audio.play_sfx("ui_confirm", 0.05, 0.8)
	else:
		Game.notify("Save failed.")


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if cutscene != null and cutscene.is_playing():
		return
	if event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		player.controllable = false
		world_map.open()
		return
	if event.is_action_pressed("journal"):
		get_viewport().set_input_as_handled()
		player.controllable = false
		journal.open()
		return
	if event.is_action_pressed("pause") and player != null and not _intro_running:
		get_viewport().set_input_as_handled()
		pause_menu.open()
		return
	if event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		player.controllable = false
		inventory.closed.connect(_on_panel_closed, CONNECT_ONE_SHOT)
		inventory.open()
		return
	if event.is_action_pressed("quick_save"):
		_save_game()
		return
	if event.is_action_pressed("quick_load"):
		if SaveManager.load_game():
			Router.change_scene("res://src/world/world.tscn")
		return
	if event.is_action_pressed("debug_event"):
		Game.flags["raid_done"] = false
		Game.flags["raid_started"] = false
		_start_raid()


# --------------------------------------------------------------- ambience
var _tutorial_timer := 0.0
var _control_grace := 0.0


func _process(delta: float) -> void:
	if player == null:
		return
	if _ambient != null:
		_ambient.position = player.global_position
	if _fireflies != null:
		_fireflies.emitting = Game.is_night()
	_update_environment(delta)
	_update_region_audio()
	_update_region_visit()
	_update_escort(delta)
	_update_guide(delta)
	_ensure_control(delta)
	_tutorial_timer -= delta
	if _tutorial_timer <= 0.0:
		_tutorial_timer = 0.5
		_update_tutorial_market()
	var hour := Game.time_of_day / 60.0
	for npc in _adventurers:
		if npc != null and is_instance_valid(npc):
			npc.tick_schedule(hour, delta)
	# Scheduled villagers pause while a scene owns the player, so nobody walks
	# through the middle of the arrival or a raid conversation.
	if player.controllable and not _dialogue_open() and not _chapter_scene_busy:
		for npc in _villagers:
			if npc != null and is_instance_valid(npc):
				npc.tick_schedule(hour, delta)


## A safety net against a permanently frozen player: if nothing legitimately
## owns control (no dialogue, cutscene, panel or intro) the lock is released.
## A stray early return in a dialogue handler can no longer strand the run.
func _ensure_control(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if player.controllable or player.state == Player.State.DEAD:
		_control_grace = 0.0
		return
	if _intro_running or _dialogue_open() or _any_panel_open():
		_control_grace = 0.0
		return
	if _chapter_scene_busy:
		_control_grace = 0.0
		return
	_control_grace += delta
	if _control_grace > 2.0:
		_control_grace = 0.0
		player.controllable = true


func _create_ambient() -> void:
	_ambient = Node2D.new()
	_ambient.name = "Ambient"
	add_child(_ambient)
	_leaves = CPUParticles2D.new()
	_leaves.name = "Leaves"
	_leaves.amount = 18
	_leaves.lifetime = 7.0
	_leaves.preprocess = 3.0
	_leaves.texture = load("res://assets/art/fx/leaf.png")
	_leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_leaves.emission_rect_extents = Vector2(320, 190)
	_leaves.direction = Vector2(0.6, -0.2)
	_leaves.spread = 25.0
	_leaves.gravity = Vector2(4, 10)
	_leaves.initial_velocity_min = 8.0
	_leaves.initial_velocity_max = 22.0
	_leaves.scale_amount_min = 0.5
	_leaves.scale_amount_max = 1.1
	_leaves.color = Color(0.72, 0.86, 0.52, 0.8)
	_ambient.add_child(_leaves)
	_fireflies = CPUParticles2D.new()
	_fireflies.name = "Fireflies"
	_fireflies.amount = 22
	_fireflies.lifetime = 4.5
	_fireflies.preprocess = 2.0
	_fireflies.texture = load("res://assets/art/fx/glow.png")
	_fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fireflies.emission_rect_extents = Vector2(300, 170)
	_fireflies.direction = Vector2(0, -1)
	_fireflies.spread = 60.0
	_fireflies.gravity = Vector2(0, -1)
	_fireflies.initial_velocity_min = 2.0
	_fireflies.initial_velocity_max = 9.0
	_fireflies.scale_amount_min = 0.06
	_fireflies.scale_amount_max = 0.16
	_fireflies.color = Color(1.0, 0.94, 0.55, 0.9)
	_ambient.add_child(_fireflies)


# Hand-picked keyframes for a full Ashmara day: blue hour, warm sunrise,
# neutral noon, amber sunset and a purple dusk into deep night.
const SKY_KEYS: Array = [
	[0.0, Color(0.30, 0.35, 0.58)],
	[4.2, Color(0.31, 0.36, 0.6)],
	[5.6, Color(0.52, 0.53, 0.68)],
	[6.4, Color(0.98, 0.72, 0.58)],
	[8.0, Color(1.0, 0.96, 0.9)],
	[12.0, Color(1.0, 0.99, 0.96)],
	[16.4, Color(1.0, 0.96, 0.87)],
	[18.2, Color(0.99, 0.73, 0.55)],
	[19.6, Color(0.7, 0.55, 0.66)],
	[21.0, Color(0.4, 0.44, 0.66)],
	[24.0, Color(0.3, 0.35, 0.58)],
]


func _sky_color(hour: float) -> Color:
	for i in SKY_KEYS.size() - 1:
		var a: Array = SKY_KEYS[i]
		var b: Array = SKY_KEYS[i + 1]
		var ha := float(a[0])
		var hb := float(b[0])
		if hour >= ha and hour <= hb:
			var t := (hour - ha) / maxf(0.001, hb - ha)
			return (a[1] as Color).lerp(b[1] as Color, t)
	return SKY_KEYS[0][1] as Color


func _update_environment(delta: float) -> void:
	var h := Game.time_of_day / 60.0
	var col := _sky_color(h)
	if Game.weather == "rain":
		col = col.lerp(Color(0.6, 0.67, 0.76), 0.4)
	elif Game.weather == "storm":
		col = col.lerp(Color(0.44, 0.5, 0.62), 0.55)
	elif Game.weather == "fog":
		col = col.lerp(Color(0.8, 0.82, 0.82), 0.24)
	_lightning = maxf(0.0, _lightning - delta * 3.5)
	_env_color = _env_color.lerp(col, clampf(delta * 1.2, 0.0, 1.0))
	canvas_mod.color = _env_color.lightened(minf(0.85, _lightning))


func _update_region_audio() -> void:
	var village := player.global_position.x < 45 * 32 \
		and player.global_position.y > 18 * 32 and player.global_position.y < 46 * 32
	var region := "village" if village else "forest"
	if region == _region:
		return
	_region = region
	var amb := "village" if village else "forest"
	if amb != _amb:
		_amb = amb
		Audio.play_ambience(amb)
	if not _raid_active and not _boss_fight:
		var track := "village" if village else "explore"
		if track != _music:
			_music = track
			Audio.play_music(track)


func _equip_for_shot(weapon: String, armor: String) -> void:
	# Screenshot helper: set equipment directly so the "Equipped ..." toasts do
	# not sit in the frame.
	Game.add_item(weapon, 1)
	Game.add_item(armor, 1)
	Game.equipment["weapon"] = weapon
	Game.equipment["armor"] = armor


var _shot_done := false


func _prepare_property_shot() -> void:
	# A lived-in farm makes the interface screenshots readable: crops at
	# different stages, animals, stock and a day's trade already on the books.
	Game.coins = 1240
	Game.house_level = 1
	Game.farm_expansion = 1
	Game.buildings = {"coop": true, "barn": true}
	Game.livestock = [
		{"id": 1, "kind": "chicken", "fed": true, "ready": true},
		{"id": 2, "kind": "chicken", "fed": false, "ready": true},
		{"id": 3, "kind": "cow", "fed": true, "ready": false},
		{"id": 4, "kind": "goat", "fed": true, "ready": false},
	]
	Game.storage = {"wood": 12, "crop_wheat": 8, "compost": 3}
	Game.inventory = {"crop_rice": 4, "crop_wheat": 6, "egg": 3, "milk": 2,
		"wood": 9, "seed_tomato": 2, "compost": 2, "firewood": 5,
		"flour": 3, "crop_potato": 1, "crop_carrot": 1, "crop_onion": 1,
		"fish": 1, "herb": 3, "crop_pumpkin": 1, "crop_moonbell": 1}
	Game.ledger_today = {"income": 214, "expenses": 96,
		"sales": {"sold Rice": 84}, "purchases": {"bought Seed Tomato": 36}}
	Game.ledger_yesterday = {"income": 168, "expenses": 42, "sales": {}, "purchases": {}}
	Game.craft_xp = 34
	VillageMarket.ensure(Game.market)
	var crops: Array = ["wheat", "tomato", "cabbage", "pumpkin", "rice"]
	var stages: Array = [3, 2, 2, 1, 0]
	for i in mini(crops.size(), builder.plots.size()):
		var plot: FarmPlot = builder.plots[i]
		plot.tilled = true
		plot.crop = String(crops[i])
		plot.stage = int(stages[i])
		plot.watered = i % 2 == 0
		plot.fertilizer = "compost" if i == 0 else ""
		plot.harvest_ready = false
		plot._save_state()
		plot._refresh()
	Game.property_changed.emit()
	Game.inventory_changed.emit()
	Game.coins_changed.emit()


func _take_screenshot(farm_view: bool = false) -> void:
	# Watchdog: a screenshot run must never leave a headless window alive.
	_shot_watchdog()
	await get_tree().create_timer(0.6).timeout
	var args := OS.get_cmdline_user_args()
	var settle := 1.0
	if "--awaken" in args or "--escort" in args or "--arrival" in args:
		settle = 1.2
	if "--campaign" in args or "--map" in args or "--journal" in args:
		# Screenshot runs stage a mid-campaign state so the chapter tracker,
		# the map and the journal have something real to show.
		Game.start_chapter(6)
		Game.discover_region("mistwood")
		Game.discover_region("frostveil")
		Game.discover_lore("lore_mistwood_inscription")
		Game.add_affection("talukdar", 55)
		Game.add_affection("rafi", 25)
	if "--map" in args:
		world_map.open()
		settle = 0.6
	elif "--journal" in args:
		journal.open()
		settle = 0.6
	elif "--settings" in args:
		pause_menu.open()
		pause_menu.show_settings()
		settle = 0.6
	elif "--combat" in args:
		settle = 0.22
		player.global_position = builder.tile_pos(31.0, 29.5)
		_equip_for_shot("sword", "leather_vest")
		player.camera.zoom = Vector2(1.35, 1.35)
		settle = 0.22
		var mobs := get_tree().get_nodes_in_group("enemies")
		var placed := 0
		for mob: Node in mobs:
			var e := mob as Enemy
			if e == null or e.kind == "boss" or e.dead:
				continue
			e.global_position = player.global_position + (Vector2(46, 4) if placed == 0
				else Vector2(70, 26))
			placed += 1
			if placed >= 2:
				break
		await get_tree().create_timer(0.5).timeout
		player.facing = Vector2.RIGHT
		player._start_attack("heavy")
		for mob: Node in get_tree().get_nodes_in_group("enemies"):
			var e := mob as Enemy
			if e != null and not e.dead and e.kind != "boss" \
					and e.global_position.distance_to(player.global_position) < 110.0:
				e.state = Enemy.State.WINDUP
				e._state_time = 0.0
				e._attack_variant = "basic"
				e.facing = (player.global_position - e.global_position).normalized()
		await get_tree().create_timer(0.12).timeout
	elif "--boss" in args:
		player.global_position = builder.tile_pos(32, 31)
		_equip_for_shot("war_axe", "iron_vest")
		player.facing = Vector2.UP
		if _boss != null and is_instance_valid(_boss):
			_boss.global_position = player.global_position + Vector2(0, -64)
			_boss.set_physics_process(true)
			_boss.health = _boss.max_health * 0.3
			_boss.phase = 3
			_boss.state = Enemy.State.WINDUP
			_boss._state_time = 0.0
			_boss._attack_variant = "quake"
			_boss.facing = Vector2.DOWN
			hud.show_boss("Gorehorn, the Old Road Ogre", _boss.max_health)
			hud.update_boss(_boss.health, _boss.max_health)
			hud.set_boss_phase(3)
			Audio.play_music("boss", 1.0)
		player.camera.zoom = Vector2(1.25, 1.25)
		settle = 0.3
	elif "--gear" in args:
		player.global_position = builder.tile_pos(28, 36)
		_equip_for_shot("sword", "leather_vest")
		player.facing = Vector2.DOWN
		player.camera.zoom = Vector2(2.1, 2.1)
		await get_tree().create_timer(1.2).timeout
	elif "--stats" in args:
		player.global_position = builder.tile_pos(28, 36)
		Game.add_xp(240)
		Game.skill_points = 3
		inventory.open()
		await get_tree().create_timer(0.4).timeout
	elif "--market" in args:
		_prepare_property_shot()
		player.global_position = builder.tile_pos(28, 33)
		shop.open()
		settle = 0.4
	elif "--craft" in args:
		_prepare_property_shot()
		player.global_position = builder.tile_pos(31, 42)
		_open_craft("kitchen")
		settle = 0.4
	elif "--home" in args:
		_prepare_property_shot()
		player.global_position = builder.tile_pos(19, 38)
		home.open()
		settle = 0.4
	elif "--farm" in args:
		_prepare_property_shot()
		player.global_position = builder.tile_pos(18.5, 47.2)
		settle = 0.4
	elif "--pond" in args:
		player.global_position = builder.tile_pos(58, 23.5)
	elif "--guild" in OS.get_cmdline_user_args():
		player.global_position = builder.tile_pos(34, 26.6)
	elif "--awaken" in args or "--escort" in args or "--arrival" in args:
		pass
	elif "--diag" in args:
		pass
	elif farm_view:
		player.global_position = builder.tile_pos(19, 43)
	else:
		player.global_position = builder.tile_pos(28, 36)
	await get_tree().create_timer(settle).timeout
	var img := get_viewport().get_texture().get_image()
	var file := "shot_world.png"
	if farm_view:
		file = "shot_farm.png"
	elif "--guild" in OS.get_cmdline_user_args():
		file = "shot_guild.png"
	elif "--pond" in OS.get_cmdline_user_args():
		file = "shot_pond.png"
	if "--awaken" in args:
		file = "shot_awaken.png"
	elif "--escort" in args:
		file = "shot_escort.png"
	elif "--arrival" in args:
		file = "shot_arrival.png"
	elif "--diag" in args:
		file = "shot_diag.png"
	elif "--map" in args:
		file = "shot_map.png"
	elif "--journal" in args:
		file = "shot_journal.png"
	elif "--settings" in args:
		file = "shot_settings.png"
	elif "--campaign" in args:
		file = "shot_campaign.png"
	elif "--combat" in args:
		file = "shot_combat.png"
	elif "--gear" in args:
		file = "shot_gear.png"
	elif "--boss" in args:
		file = "shot_boss.png"
	elif "--stats" in args:
		file = "shot_stats.png"
	elif "--market" in args:
		file = "shot_market.png"
	elif "--home" in args:
		file = "shot_home.png"
	elif "--craft" in args:
		file = "shot_craft.png"
	var path := ProjectSettings.globalize_path("res://.tools/" + file)
	img.save_png(path)
	print("SCREENSHOT ", path, " at ", player.global_position)
	_shot_done = true
	get_tree().quit()


## Windowed frame-time sample used by PERFORMANCE_REPORT.md. It walks the
## player through the village while measuring wall-clock frame pacing, process
## time, node count and memory, then quits so the run cannot be left open.
func _run_perf_probe() -> void:
	await get_tree().create_timer(1.2).timeout
	player.global_position = builder.tile_pos(28, 36)
	await get_tree().create_timer(0.8).timeout
	var samples: Array[float] = []
	var start := Time.get_ticks_usec()
	var last := start
	for i in 600:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		samples.append(float(now - last) / 1000.0)
		last = now
		if i == 200 or i == 400:
			player.global_position = builder.tile_pos(34 + (i / 200) * 6, 31)
	var elapsed := float(Time.get_ticks_usec() - start) / 1000000.0
	samples.sort()
	var total := 0.0
	for ms in samples:
		total += ms
	var p95 := samples[int(float(samples.size()) * 0.95)]
	var worst := samples[samples.size() - 1]
	print("PERF PROBE frames=%d seconds=%.2f avg_ms=%.2f p95_ms=%.2f worst_ms=%.2f fps=%.1f nodes=%d mem_mb=%.1f video_mb=%.1f enemies=%d"
		% [samples.size(), elapsed, total / float(samples.size()), p95, worst,
			float(samples.size()) / maxf(0.01, elapsed), get_tree().get_node_count(),
			float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0,
			float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0,
			get_tree().get_nodes_in_group("enemies").size()])
	get_tree().quit()


func _shot_watchdog() -> void:
	await get_tree().create_timer(12.0, true).timeout
	if not _shot_done:
		push_warning("Screenshot run timed out; forcing quit.")
		print("SCREENSHOT TIMEOUT")
		get_tree().quit(1)
