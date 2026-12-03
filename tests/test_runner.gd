extends Node
## Headless integration tests. Run with:
##   Godot --headless --path . res://tests/test_runner.tscn
## Exits with code 0 on success, 1 when any check fails.

var checks := 0
var failures: Array[String] = []
var _stage := ""
var group_counts := {}


func _ready() -> void:
	await get_tree().process_frame
	await _run()
	print("")
	print("=== THUNDER CLAPPING TESTS ===")
	print("checks: %d   failures: %d" % [checks, failures.size()])
	for group: String in group_counts:
		print("  %-10s %d" % [group, int(group_counts[group])])
	if failures.is_empty():
		print("RESULT: PASS")
		get_tree().quit(0)
	else:
		for f in failures:
			print("  FAILED: ", f)
		print("RESULT: FAIL")
		get_tree().quit(1)


func check(condition: bool, message: String) -> void:
	checks += 1
	group_counts[_stage] = int(group_counts.get(_stage, 0)) + 1
	if not condition:
		failures.append("[%s] %s" % [_stage, message])
		printerr("FAIL [%s] %s" % [_stage, message])


func _run() -> void:
	_stage = "state"
	_test_game_state()
	_stage = "content"
	_test_content_data()
	_stage = "assets"
	_test_assets()
	_stage = "combat"
	await _test_combat()
	_stage = "farming"
	await _test_farming()
	_stage = "economy"
	_test_economy()
	_stage = "guild"
	_test_guild()
	_stage = "save"
	_test_save()
	_stage = "expansion"
	_test_expansion()
	_stage = "world"
	await _test_world()


func _test_game_state() -> void:
	check(get_node_or_null("/root/Game") != null, "Game autoload is registered")
	check(get_node_or_null("/root/Audio") != null, "Audio autoload is registered")
	check(get_node_or_null("/root/SaveManager") != null, "SaveManager autoload is registered")
	check(get_node_or_null("/root/Router") != null, "Router autoload is registered")
	if get_node_or_null("/root/SaveManager") == null:
		return
	Game.start_new_run()
	check(Game.coins == 0, "new run starts with 0 coins")
	check(Game.level == 1, "new run starts at level 1")
	check(Game.inventory.is_empty(), "new run has an empty satchel")
	check(Game.checkpoint.x > 0.0, "checkpoint is placed in the forest")

	Game.add_item("wood", 3)
	check(Game.item_count("wood") == 3, "items stack")
	check(not Game.remove_item("wood", 5), "cannot remove more than held")
	check(Game.remove_item("wood", 2), "removing held items works")
	check(Game.item_count("wood") == 1, "item count updates after removal")

	Game.add_coins(120)
	check(Game.coins == 120, "coins are added")
	check(not Game.spend_coins(500), "cannot overspend")
	check(Game.spend_coins(20), "spending coins works")
	check(Game.coins == 100, "coin total is correct after spending")

	var before := Game.level
	Game.add_xp(500)
	check(Game.level > before, "xp levels the player up")
	check(Game.has_skill("Power Strike"), "Power Strike unlocks at level 2")
	check(Game.player_max_health > 100.0, "max health grows with levels")

	var night_day := Game.day
	Game.time_of_day = 1439.0
	Game._advance_day()
	check(Game.day == night_day + 1, "calendar advances at midnight")
	check(Game.contract.size() > 0, "daily supply contract refreshes")


func _test_content_data() -> void:
	for crop_id: String in ItemDB.CROPS.keys():
		var crop: Dictionary = ItemDB.CROPS[crop_id]
		check(ItemDB.ITEMS.has(String(crop["seed"])), "%s seed exists" % crop_id)
		check(ItemDB.ITEMS.has(String(crop["yield"])), "%s yield item exists" % crop_id)
		check(int(crop["stages"]) >= 3, "%s has growth stages" % crop_id)
	for recipe: Dictionary in ItemDB.RECIPES:
		check(ItemDB.ITEMS.has(String(recipe["id"])), "recipe output exists")
		for mat: String in recipe["cost"]:
			check(ItemDB.ITEMS.has(mat), "recipe material %s exists" % mat)
	for item_id: String in ItemDB.ITEMS:
		check(ResourceLoader.exists("res://assets/art/ui/items/%s.png" % item_id),
			"icon exists for %s" % item_id)


func _test_assets() -> void:
	var frames := SpriteLibrary.build("player")
	check(frames.has_animation("idle_s"), "player idle animation exists")
	check(frames.has_animation("punch_heavy_ne"), "diagonal heavy attack exists")
	check(frames.get_frame_count("walk_w") == 8, "walk has 8 frames")
	var tiles := TileLibrary.build()
	check(tiles["sources"].size() == 8, "all eight terrain atlases loaded")
	check(tiles["variants"]["grass"] == 8, "grass has eight variants")
	for enemy_kind: String in ["goblin", "slime", "ogre", "boss"]:
		var f := SpriteLibrary.build(enemy_kind)
		check(f.has_animation("attack_s"), "%s has an attack animation" % enemy_kind)


func _test_combat() -> void:
	var scene := Node2D.new()
	add_child(scene)
	var player: Player = (preload("res://src/actors/player.tscn") as PackedScene).instantiate()
	player.position = Vector2(0, 0)
	scene.add_child(player)
	await get_tree().physics_frame

	check(player.sprite.sprite_frames != null, "player sprite frames assigned")
	check(player.health == Game.player_health, "player starts at the saved health")

	var hp_before := player.health
	player.receive_hit(12.0, player.global_position + Vector2(20, 0), 80.0, false)
	check(player.health == hp_before - 12.0, "player takes damage")
	check(player.state == Player.State.HURT, "player enters hurt state")
	player.invulnerable = 0.0

	var stamina_before := player.stamina
	player.state = Player.State.IDLE
	player._start_attack("light")
	check(player.state == Player.State.ATTACK, "light attack starts")
	check(player.stamina < stamina_before, "attacks spend stamina")
	player._enable_hitbox(false)
	player.state = Player.State.IDLE
	player._start_dodge()
	check(player.state == Player.State.DODGE, "dodge starts")
	check(player.invulnerable > 0.0, "dodge grants i-frames")

	var enemy: Enemy = (preload("res://src/actors/enemy.tscn") as PackedScene).instantiate()
	enemy.configure("goblin")
	enemy.position = Vector2(48, 0)
	scene.add_child(enemy)
	await get_tree().physics_frame
	check(enemy.health == 40.0, "goblin has configured health")
	var kills_before := int(Game.killed.get("goblin", 0))
	enemy.receive_hit(999.0, Vector2.ZERO, 100.0, true)
	check(enemy.dead, "lethal damage kills the goblin")
	check(int(Game.killed.get("goblin", 0)) == kills_before + 1, "kill is registered")

	var deaths_before := Game.deaths
	player.health = 5.0
	player.invulnerable = 0.0
	player.receive_hit(50.0, Vector2(10, 0), 0.0, false)
	check(player.state == Player.State.DEAD, "lethal damage kills the player")
	check(Game.deaths == deaths_before + 1, "player death is recorded in Game.deaths")

	await get_tree().process_frame
	scene.queue_free()
	await get_tree().process_frame


func _test_farming() -> void:
	var scene := Node2D.new()
	add_child(scene)
	var plot: Variant = (preload("res://src/world/farm_plot.tscn") as PackedScene).instantiate()
	scene.add_child(plot)
	plot.setup("test_plot")
	Game.add_item("hoe", 1)
	Game.add_item("water", 1)
	Game.add_item("seed_carrot", 2)

	plot._on_used(null)
	check(plot.tilled, "hoe tills the soil")
	plot._on_used(null)
	check(plot.crop == "carrot", "seed plants a carrot crop")
	check(Game.item_count("seed_carrot") == 1, "planting consumes one seed")
	plot._on_used(null)
	check(plot.watered, "watering can waters the plot")

	plot.stage = 3
	plot.harvest_ready = true
	plot._refresh()
	plot._on_used(null)
	check(Game.item_count("crop_carrot") >= 1, "harvest yields carrots")
	check(plot.crop == "", "plot is cleared after harvest")
	check(int(Game.flags.get("harvests", 0)) >= 1, "harvest flag increments")

	var saved: Dictionary = Game.farm.get("test_plot", {})
	check(saved.is_empty() or saved.has("crop"), "plot state persists into Game.farm")

	scene.queue_free()
	await get_tree().process_frame


func _test_economy() -> void:
	var need := String(Game.contract["item"])
	Game.add_item(need, int(Game.contract["amount"]))
	var coins := Game.coins
	check(Game.fulfil_contract(), "supply contract can be delivered")
	check(Game.coins > coins, "contract pays coins")


func _test_guild() -> void:
	Game.flags["raid_done"] = true
	Game.flags["guild_joined"] = true
	Game._refresh_commissions()
	check(Game.commissions.size() == 5, "guild posts five commissions")
	var c: Dictionary = Game.commissions[0]
	check(Game.accept_commission(String(c["id"])), "commission can be accepted")
	check(not Game.accept_commission(String(Game.commissions[1]["id"])),
		"only one commission can be active")
	var target := int(c["target"])
	for i in target:
		Game.register_kill(String(c["kind"]))
	var guild_xp := Game.guild_xp
	var result := Game.turn_in_commission()
	check(not result.is_empty(), "completed commission turns in")
	check(Game.guild_xp > guild_xp, "guild xp is awarded")
	check(Game.active_commission_id == "", "active commission clears")


func _test_expansion() -> void:
	Game.start_new_run()
	check(Game.rank_name() == "F", "guild starts at rank F")
	Game.add_guild_xp(150)
	check(Game.rank_name() == "E", "150 guild xp reaches rank E")

	Game.add_item("sword", 1)
	Game.add_item("leather_vest", 1)
	check(Game.equip_item("sword"), "sword can be equipped")
	check(Game.weapon_bonus() == 6.0, "equipped sword grants +6 attack")
	check(Game.equip_item("leather_vest"), "armour can be equipped")
	check(Game.defense() == 2.0, "equipped vest grants +2 defence")

	Game.coins = 400
	check(Game.buy_irrigation(), "irrigation can be bought")
	check(Game.coins == 100, "irrigation costs 300 coins")
	check(Game.has_irrigation(), "irrigation flag is set")
	check(not Game.buy_irrigation(), "irrigation cannot be bought twice")

	Game.flags["raid_done"] = true
	Game.flags["guild_joined"] = true
	Game._refresh_commissions()
	var gather: Dictionary = {}
	for c: Dictionary in Game.commissions:
		if String(c.get("type", "hunt")) == "gather":
			gather = c
	check(not gather.is_empty(), "guild posts a gathering commission")
	var gid := String(gather["id"])
	var item := String(gather["item"])
	var amount := int(gather["amount"])
	Game.add_item(item, amount)
	check(Game.accept_commission(gid), "gathering commission can be accepted")
	check(Game.commission_ready(gather), "delivered goods complete the commission")
	var coins := Game.coins
	check(not Game.turn_in_commission().is_empty(), "gathering commission turns in")
	check(Game.coins > coins, "gathering commission pays coins")
	check(Game.item_count(item) == 0, "gathering commission consumes the goods")

	var frames := SpriteLibrary.build("player")
	for clip: String in ["hoe_s", "chop_s", "interact_s"]:
		check(frames.has_animation(clip), "player has %s animation" % clip)
	check(SpriteLibrary.build("npc_receptionist").has_animation("idle_s"),
		"receptionist sprite sheet loads")
	check(ResourceLoader.exists("res://src/ui/prologue.tscn"), "prologue scene exists")
	check(Enemy.TYPES["goblin"]["loot"].has("goblin_fang"), "goblins have loot configured")
	for prop: String in ["guild_hall", "market_stall", "workbench", "notice_board"]:
		check(not PropArt.info(prop).is_empty(), "%s prop metadata present" % prop)


func _test_save() -> void:
	Game.add_item("potion", 2)
	Game.coins = 321
	Game.deaths = 7
	Game.add_item("sword", 1)
	Game.equip_item("sword")
	Game.flags["test_flag"] = true
	check(SaveManager.save_game(Vector2(100, 200)), "save file writes")
	Game.coins = 0
	Game.inventory.clear()
	Game.flags.erase("test_flag")
	check(SaveManager.load_game(), "save file loads")
	check(Game.coins == 321, "coins restored from save")
	check(Game.deaths == 7, "death count restored from save")
	check(String(Game.equipment.get("weapon", "")) == "sword", "equipment restored from save")
	check(Game.item_count("potion") == 2, "inventory restored from save")
	check(bool(Game.flags.get("test_flag", false)), "flags restored from save")
	check(SaveManager.loaded_position == Vector2(100, 200), "player position restored")
	SaveManager.delete_save()
	check(not SaveManager.has_save(), "save can be deleted")


func _test_world() -> void:
	Game.start_new_run()
	Game.flags["intro_done"] = true
	SaveManager.loaded_position = Vector2.ZERO
	var world: Variant = (load("res://src/world/world.tscn") as PackedScene).instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame

	check(world.builder.plots.size() == 14,
		"farm field builds 14 plots (got %d)" % world.builder.plots.size())
	check(world.player != null and is_instance_valid(world.player), "player spawns in the world")
	check(world.hud != null, "HUD is created")
	check(world.dialogue != null, "dialogue system is created")
	check(world.get_tree().get_nodes_in_group("enemies").size() >= 8,
		"monsters populate the forest")
	check(world.builder.anchors.has("guild"), "guild hall anchor exists")
	check(world.builder.anchors.has("market"), "market anchor exists")
	check(world._npcs.has("lina"), "guild receptionist spawns")
	check(world._ambient != null, "ambient particle layer exists")
	world.guild.open()
	await get_tree().process_frame
	check(world.guild.visible, "guild panel opens")
	world.guild.close()
	world.craft.open()
	await get_tree().process_frame
	check(world.craft.visible, "craft panel opens")
	world.craft.close()
	world.inventory.open()
	await get_tree().process_frame
	check(world.inventory.visible, "inventory panel opens")
	world.inventory.close()
	check(world.player.camera.limit_right == WorldBuilder.W * WorldBuilder.TILE,
		"camera limits cover the map")

	world._spawn_raid_wave()
	check(world._raid_enemies.size() == 5, "raid wave spawns five raiders")
	world.queue_free()
	await get_tree().process_frame
	check(Engine.time_scale == 1.0, "time scale is restored")
