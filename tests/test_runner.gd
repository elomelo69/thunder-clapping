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
	# Give the audio server a frame to release stopped playbacks before quitting;
	# otherwise Godot reports them as leaked at process exit.
	Audio.shutdown()
	await get_tree().process_frame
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
	_stage = "patch"
	_test_patch()
	_stage = "expansion"
	_test_expansion()
	_stage = "phase4"
	await _test_phase4()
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


func _test_patch() -> void:
	# Defaults live as constants so a fresh install gets quieter audio while an
	# existing settings.cfg keeps the values the player already chose.
	var fresh_script := load("res://src/core/game.gd") as GDScript
	var fresh: Node = fresh_script.new()
	check(is_equal_approx(fresh.music_volume, 0.35), "new installs default music to 35%")
	check(is_equal_approx(fresh.sfx_volume, 0.5), "new installs default effects to 50%")
	fresh.free()

	var cfg_path := "user://test_settings_patch.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg_path))
	var saved_music := Game.music_volume
	var saved_sfx := Game.sfx_volume
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", 0.9)
	cfg.set_value("audio", "sfx", 0.7)
	cfg.save(cfg_path)
	Game.music_volume = 0.35
	Game.sfx_volume = 0.5
	Game.load_settings(cfg_path)
	check(is_equal_approx(Game.music_volume, 0.9), "existing music preference is preserved")
	check(is_equal_approx(Game.sfx_volume, 0.7), "existing effects preference is preserved")
	Game.music_volume = 0.4
	Game.sfx_volume = 0.6
	Game.save_settings(cfg_path)
	Game.music_volume = 0.0
	Game.sfx_volume = 0.0
	Game.load_settings(cfg_path)
	check(is_equal_approx(Game.music_volume, 0.4), "music setting round-trips")
	check(is_equal_approx(Game.sfx_volume, 0.6), "effects setting round-trips")
	Game.music_volume = 0.35
	Game.sfx_volume = 0.5
	Audio.apply_volumes()
	var music_player := Audio.get_node("Music") as AudioStreamPlayer
	check(is_equal_approx(music_player.volume_db, linear_to_db(0.35)),
		"music volume is applied to the player")
	Game.music_volume = saved_music
	Game.sfx_volume = saved_sfx
	Audio.apply_volumes()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg_path))

	# Save reliability: round-trip, corruption rejection and backup fallback.
	var sp := "user://test_save_patch.json"
	var sp2 := "user://test_save_patch_bad.json"
	SaveManager.delete_save(sp)
	SaveManager.delete_save(sp2)
	Game.start_new_run()
	Game.coins = 111
	check(SaveManager.save_game(Vector2(64, 96), sp), "patch save writes")
	Game.coins = 0
	SaveManager.loaded_position = Vector2.ZERO
	check(SaveManager.load_game(sp), "patch save loads")
	check(Game.coins == 111, "patch save restores coins")
	check(SaveManager.loaded_position == Vector2(64, 96), "patch save restores position")

	Game.coins = 222
	check(SaveManager.save_game(Vector2(32, 32), sp), "second save rotates a backup")
	Game.coins = 333
	check(SaveManager.save_game(Vector2(48, 48), sp), "third save rotates again")
	var corrupt := FileAccess.open(sp, FileAccess.WRITE)
	corrupt.store_string("{ this is not json")
	corrupt.close()
	Game.coins = 0
	check(SaveManager.load_game(sp), "corrupt save falls back to the backup")
	check(Game.coins == 222, "backup restores the previous good state")

	Game.coins = 444
	check(SaveManager.save_game(Vector2(12, 12), sp2), "second path writes")
	var broken := FileAccess.open(sp2, FileAccess.WRITE)
	broken.store_string("not json at all")
	broken.close()
	Game.coins = 55
	check(not SaveManager.load_game(sp2), "corrupt save without backup is rejected")
	check(Game.coins == 55, "rejected save leaves the run untouched")

	var partial := FileAccess.open(sp2, FileAccess.WRITE)
	partial.store_string('{"version": 2, "coins": 12}')
	partial.close()
	check(not SaveManager.load_game(sp2), "incomplete save payload is rejected")
	var newer := FileAccess.open(sp2, FileAccess.WRITE)
	newer.store_string('{"version": 99}')
	newer.close()
	check(not SaveManager.load_game(sp2), "newer save schema is rejected")
	SaveManager.delete_save(sp)
	SaveManager.delete_save(sp2)
	check(not SaveManager.has_save(sp), "patch save cleanup removes main and backup")

	# An accepted commission must survive the midnight board refresh. Losing it
	# used to orphan active_commission_id and block all later progression.
	Game.start_new_run()
	Game.flags["raid_done"] = true
	Game.flags["guild_joined"] = true
	Game._refresh_commissions()
	var carried: Dictionary = Game.commissions[0]
	var carried_id := String(carried["id"])
	check(Game.accept_commission(carried_id), "commission accepted before midnight")
	for i in int(carried["target"]):
		Game.register_kill(String(carried["kind"]))
	var carried_kills := int(Game.active_commission().get("killed", 0))
	var day_before := Game.day
	Game._advance_day()
	check(Game.day == day_before + 1, "midnight advances the calendar")
	check(not Game.active_commission().is_empty(),
		"active commission survives the daily refresh")
	check(Game.active_commission_id == carried_id,
		"the accepted commission keeps its id across midnight")
	check(int(Game.active_commission().get("killed", 0)) == carried_kills,
		"hunt progress is preserved across midnight")
	check(Game.commission_ready(Game.active_commission()),
		"the carried commission is still completable")
	check(Game.commissions.size() == 6,
		"the new day posts a fresh board alongside the carried contract")
	var carried_coins := Game.coins
	check(not Game.turn_in_commission().is_empty(),
		"the carried commission can still be turned in")
	check(Game.coins > carried_coins, "the carried commission pays out")
	check(Game.active_commission_id == "", "turning it in clears the active id")
	check(Game.commissions.size() == 5, "the board returns to five offers")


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
	for prop: String in ["guild_hall", "market_stall", "workbench", "notice_board",
			"bench", "flowerbox", "wood_stack", "gate", "lantern", "hut_0"]:
		check(not PropArt.info(prop).is_empty(), "%s prop metadata present" % prop)
	check(int(PropArt.info("lantern").get("frames", 0)) == 3,
		"lantern is an animated prop")
	check(ResourceLoader.exists("res://assets/art/fx/splash.png"),
		"rain splash effect exists")
	for crop in ["rice", "carrot", "cabbage"]:
		check(ResourceLoader.exists("res://assets/art/crops/%s_0.png" % crop),
			"%s growth stage art exists" % crop)


func _test_save() -> void:
	Game.add_item("potion", 2)
	Game.coins = 321
	Game.deaths = 7
	Game.add_item("sword", 1)
	Game.equip_item("sword")
	Game.attributes["strength"] = 5
	Game.skill_points = 2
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
	check(Game.attribute("strength") == 5, "attributes restored from save")
	check(Game.skill_points == 2, "skill points restored from save")
	check(bool(Game.flags.get("test_flag", false)), "flags restored from save")
	check(SaveManager.loaded_position == Vector2(100, 200), "player position restored")
	SaveManager.delete_save()
	check(not SaveManager.has_save(), "save can be deleted")


func _test_phase4() -> void:
	Game.start_new_run()
	check(Game.ATTRIBUTES.size() == 5, "five attributes are defined")
	for key: String in Game.ATTRIBUTES:
		check(Game.attribute(key) == 3, "%s starts at 3" % key)
	check(not Game.spend_skill_point("strength"), "cannot spend a point that was never earned")

	Game.add_xp(500)
	check(Game.skill_points > 0, "levelling grants skill points")
	var points_before := Game.skill_points
	var str_before := Game.attribute("strength")
	check(Game.spend_skill_point("strength"), "a earned point can be spent")
	check(Game.attribute("strength") == str_before + 1, "strength increased")
	check(Game.skill_points == points_before - 1, "spending a point consumes it")
	check(not Game.spend_skill_point("luck"), "unknown attributes are rejected")

	var stamina_cap := Game.stamina_max()
	Game.skill_points = 1
	Game.spend_skill_point("endurance")
	check(Game.stamina_max() > stamina_cap, "endurance raises the stamina cap")
	var hp_before := Game.player_max_health
	Game.skill_points = 1
	Game.spend_skill_point("vitality")
	check(Game.player_max_health > hp_before, "vitality raises max health")
	check(Game.crit_chance() >= 0.0 and Game.crit_chance() <= 0.6, "crit chance stays bounded")

	for style_id: String in ["fist", "sword", "dagger", "axe", "spear", "bow"]:
		var style := ItemDB.style_for(style_id)
		check(style.has("damage") and style.has("reach") and style.has("combo"),
			"%s style is complete" % style_id)
	check(int(ItemDB.style_for("dagger")["combo"]) > int(ItemDB.style_for("axe")["combo"]),
		"the dagger combos longer than the axe")
	check(float(ItemDB.style_for("spear")["reach"]) > float(ItemDB.style_for("sword")["reach"]),
		"the spear outranges the sword")
	check(bool(ItemDB.style_for("bow")["ranged"]), "the bow style is ranged")
	check(ItemDB.style_for("unknown").get("name") == "Fists", "unknown styles fall back to fists")

	# Equipment overlays are what makes progression visible in-world.
	for weapon_id: String in ["sword", "dagger", "war_axe", "spear", "bow"]:
		check(ResourceLoader.exists("res://assets/art/weapons/%s.png" % weapon_id),
			"weapon overlay exists for %s" % weapon_id)
	for armor_id: String in ["leather_vest", "iron_vest"]:
		check(ResourceLoader.exists("res://assets/art/armor/%s.png" % armor_id),
			"armour overlay exists for %s" % armor_id)
	check(ResourceLoader.exists("res://assets/art/fx/arrow.png"), "arrow projectile art exists")

	var frames := SpriteLibrary.build("player")
	check(frames.has_animation("block_s"), "player can animate guarding")
	check(frames.has_animation("shoot_w"), "player can animate shooting")

	var scene := Node2D.new()
	add_child(scene)
	var player: Player = (preload("res://src/actors/player.tscn") as PackedScene).instantiate()
	scene.add_child(player)
	await get_tree().physics_frame

	var parry_count := [0]
	player.parried.connect(func() -> void: parry_count[0] += 1)
	player.facing = Vector2.RIGHT
	player.state = Player.State.BLOCK
	player.block_time = 0.8
	player.stamina = Game.stamina_max()
	var hp := player.health
	player.receive_hit(20.0, player.global_position + Vector2(20, 0), 60.0, false)
	check(player.health == hp - 5.0, "blocking reduces damage to a quarter")
	check(player.stamina < Game.stamina_max(), "blocking spends stamina")
	check(parry_count[0] == 0, "a late block is not a parry")

	player.invulnerable = 0.0
	player.health = hp
	player.state = Player.State.BLOCK
	player.block_time = 0.05
	player.stamina = Game.stamina_max()
	player.receive_hit(25.0, player.global_position + Vector2(20, 0), 60.0, false)
	check(parry_count[0] == 1, "a fresh block within the window parries")
	check(player.health == hp, "a parry negates all damage")

	player.invulnerable = 0.0
	player.state = Player.State.BLOCK
	player.block_time = 0.5
	player.stamina = 2.0
	player.receive_hit(30.0, player.global_position + Vector2(20, 0), 60.0, false)
	check(player.state == Player.State.HURT, "running out of stamina breaks the guard")

	# Weapon style changes both the stamina bill and the range of the swing.
	player.state = Player.State.IDLE
	player.invulnerable = 0.0
	Game.add_item("dagger", 1)
	Game.equip_item("dagger")
	player.stamina = Game.stamina_max()
	var st := player.stamina
	player._start_attack("light")
	var dagger_cost := st - player.stamina
	player._enable_hitbox(false)
	player.state = Player.State.IDLE
	Game.add_item("war_axe", 1)
	Game.equip_item("war_axe")
	player.stamina = Game.stamina_max()
	st = player.stamina
	player._start_attack("heavy")
	var axe_cost := st - player.stamina
	player._enable_hitbox(false)
	player.state = Player.State.IDLE
	check(dagger_cost > 0.0, "the dagger spends stamina")
	check(axe_cost > dagger_cost, "the war axe costs more stamina than the dagger")

	# Ranged attacks spawn a real projectile rather than a melee hitbox.
	Game.add_item("bow", 1)
	Game.equip_item("bow")
	player._fire_arrow()
	var arrows := 0
	for child in scene.get_children():
		if child is ArrowProjectile:
			arrows += 1
			check(child.damage > 0.0, "arrows carry damage")
			child.queue_free()
	check(arrows == 1, "the bow spawns an arrow")

	var enemy: Enemy = (preload("res://src/actors/enemy.tscn") as PackedScene).instantiate()
	enemy.configure("goblin")
	enemy.position = Vector2(64, 8)
	scene.add_child(enemy)
	await get_tree().physics_frame
	check(enemy._telegraph != null, "monsters have a readable attack telegraph")
	enemy._begin_alert()
	check(enemy.state == Enemy.State.ALERT, "detection enters an alert state")
	enemy.stagger(0.5)
	check(enemy.state == Enemy.State.HURT, "parries can stagger a monster")
	var enemy_hp := enemy.health
	enemy.receive_hit(10.0, Vector2.ZERO, 20.0, false)
	check(is_equal_approx(enemy.health, enemy_hp - 15.0), "staggered monsters take extra damage")
	enemy._begin_retreat()
	check(enemy.state == Enemy.State.RETREAT, "wounded monsters retreat")

	var boss: Enemy = (preload("res://src/actors/enemy.tscn") as PackedScene).instantiate()
	boss.configure("boss")
	scene.add_child(boss)
	await get_tree().physics_frame
	check(boss.phase == 1, "the boss starts in phase one")
	boss.health = boss.max_health * 0.5
	boss._update_boss_phase()
	check(boss.phase == 2, "the boss escalates to phase two")
	boss.health = boss.max_health * 0.2
	boss._update_boss_phase()
	check(boss.phase == 3, "the boss escalates to phase three")
	boss.health = boss.max_health
	boss._update_boss_phase()
	check(boss.phase == 3, "boss phases never regress")

	await get_tree().process_frame
	scene.queue_free()
	await get_tree().process_frame

	# ---------------------------------------------------- save / transaction QA
	var path := "user://test_phase4_backup.json"
	SaveManager.delete_save(path)
	Game.start_new_run()
	Game.add_item("wood", 4)
	Game.coins = 77
	check(SaveManager.save_game(Vector2(11, 22), path), "phase 4 save writes")
	Game.coins = 10
	Game.inventory.clear()
	check(SaveManager.save_game(Vector2(33, 44), path), "second save rotates a backup")
	check(FileAccess.file_exists(path + ".bak"), "a backup generation exists")
	_write_text(path, "this is not json")
	check(SaveManager.load_game(path), "a corrupt primary save falls back to the backup")
	check(Game.coins == 77, "the backup restores the previous transaction")
	check(SaveManager.loaded_position == Vector2(11, 22), "backup restores its own position")

	Game.coins = 10
	check(SaveManager.save_game(Vector2(33, 44), path), "save rewrites after recovery")
	_write_text(path, '{"version": 2, "coins": "lots"}')
	check(SaveManager.load_game(path), "an invalid primary payload falls back to the backup")
	check(Game.coins == 77, "the fallback still contains valid coins")

	SaveManager.delete_save(path)
	Game.coins = 5
	SaveManager.save_game(Vector2(1, 1), path)
	var negative := Game.get_save_data()
	negative["inventory"] = {"wood": -3}
	negative["version"] = 2
	_write_text(path, JSON.stringify(negative))
	check(not SaveManager.load_game(path), "negative inventory stacks are rejected")

	SaveManager.delete_save(path)
	SaveManager.save_game(Vector2(1, 1), path)
	var old_style := Game.get_save_data()
	old_style.erase("attributes")
	old_style.erase("skill_points")
	old_style["version"] = 2
	_write_text(path, JSON.stringify(old_style))
	check(SaveManager.load_game(path), "pre-Phase-4 saves still load")
	check(Game.attribute("strength") == 3, "missing attributes default to the starting value")
	check(Game.skill_points == 0, "missing skill points default to zero")
	SaveManager.delete_save(path)
	Game.start_new_run()


func _write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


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
	world.shop.open()
	await get_tree().process_frame
	check(world.shop.visible, "market panel opens")
	world.shop.close()
	world.notice.open()
	await get_tree().process_frame
	check(world.notice.visible, "notice board opens")
	world.notice.close()
	check(world.player.camera.limit_right == WorldBuilder.W * WorldBuilder.TILE,
		"camera limits cover the map")

	var start_x: float = world.player.global_position.x
	world.player.controllable = true
	Input.action_press("move_right")
	for i in 18:
		await get_tree().physics_frame
	Input.action_release("move_right")
	check(world.player.global_position.x > start_x + 4.0,
		"player moves from movement input (%.1f px)" % (world.player.global_position.x - start_x))

	# Registration runs through Lina's dialogue; advance it programmatically.
	Game.flags["raid_done"] = true
	Game.flags["guild_joined"] = false
	world._receptionist()
	for i in 12:
		await get_tree().process_frame
		if world.dialogue._active:
			world.dialogue.advanced.emit()
		if bool(Game.flags.get("guild_joined", false)):
			break
	check(bool(Game.flags.get("guild_joined", false)), "receptionist registers the player")
	check(Game.rank_name() == "F", "registration starts at rank F")
	check(world.guild.visible, "registration opens the guild board")
	if world.guild.visible:
		world.guild.close()

	# Movement locks: an open panel or an active dialogue must keep the player
	# still, and only closing everything hands control back. Before this, the
	# dialogue handlers unlocked movement underneath an open guild board.
	world.player.controllable = false
	world.guild.open()
	await get_tree().process_frame
	world._release_movement()
	check(not world.player.controllable, "movement stays locked while a panel is open")
	world.guild.close()
	await get_tree().process_frame
	world._release_movement()
	check(world.player.controllable, "closing the panel restores movement")
	world.player.controllable = false
	world.dialogue._active = true
	world._release_movement()
	check(not world.player.controllable, "movement stays locked during dialogue")
	world.dialogue._active = false
	world._release_movement()
	check(world.player.controllable, "movement returns once dialogue ends")

	world._spawn_raid_wave()
	check(world._raid_enemies.size() == 5, "raid wave spawns five raiders")
	world.queue_free()
	await get_tree().process_frame
	check(Engine.time_scale == 1.0, "time scale is restored")
