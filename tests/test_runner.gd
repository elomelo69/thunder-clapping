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
	_stage = "combat_input"
	await _test_combat_input()
	_stage = "phase5"
	await _test_phase5()
	_stage = "phase6"
	await _test_phase6()
	_stage = "audio"
	_test_audio()
	_stage = "phase7"
	await _test_phase7()
	_stage = "world"
	await _test_world()
	_stage = "phase72"
	await _test_phase72()
	_stage = "phase8"
	await _test_phase8()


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
		check(ItemDB.ITEMS.has("seed_%s" % crop_id), "%s seed exists" % crop_id)
		check(ItemDB.ITEMS.has("crop_%s" % crop_id), "%s yield item exists" % crop_id)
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
	var carrots := Game.item_count("crop_carrot") + Game.item_count("crop_carrot_fine") \
		+ Game.item_count("crop_carrot_prime")
	check(carrots >= 1, "harvest yields carrots")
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
	check(is_equal_approx(fresh.master_volume, 1.0), "new installs default master to full")
	check(is_equal_approx(fresh.ambience_volume, 0.7), "new installs default ambience to 70%")
	check(is_equal_approx(fresh.ui_volume, 0.8), "new installs default interface to 80%")
	check(not fresh.master_muted and not fresh.music_muted and not fresh.sfx_muted \
			and not fresh.ambience_muted and not fresh.ui_muted,
		"new installs start unmuted")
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
	# A legacy config that only knows music/sfx must keep those values and let
	# the new buses fall back to their defaults.
	check(is_equal_approx(Game.master_volume, 1.0),
		"a legacy config keeps the default master level")
	check(is_equal_approx(Game.ambience_volume, 0.7),
		"a legacy config keeps the default ambience level")
	check(is_equal_approx(Game.combat_volume, 0.8)
			and is_equal_approx(Game.footsteps_volume, 0.6)
			and is_equal_approx(Game.weather_volume, 0.8)
			and is_equal_approx(Game.cinematics_volume, 0.9),
		"a legacy config defaults every new category")

	# Phase 8: every bus volume and mute flag round-trips.
	Game.master_volume = 0.8
	Game.ambience_volume = 0.55
	Game.ui_volume = 0.65
	Game.ui_muted = true
	Game.combat_volume = 0.45
	Game.footsteps_volume = 0.3
	Game.weather_volume = 0.6
	Game.cinematics_volume = 0.75
	Game.night_mode = true
	Game.save_settings(cfg_path)
	Game.master_volume = 1.0
	Game.ambience_volume = 0.7
	Game.ui_volume = 0.8
	Game.ui_muted = false
	Game.load_settings(cfg_path)
	check(is_equal_approx(Game.master_volume, 0.8), "master volume round-trips")
	check(is_equal_approx(Game.ambience_volume, 0.55), "ambience volume round-trips")
	check(is_equal_approx(Game.ui_volume, 0.65), "interface volume round-trips")
	check(Game.ui_muted, "interface mute round-trips")
	check(is_equal_approx(Game.combat_volume, 0.45), "combat volume round-trips")
	check(is_equal_approx(Game.footsteps_volume, 0.3), "footstep volume round-trips")
	check(is_equal_approx(Game.weather_volume, 0.6), "weather volume round-trips")
	check(is_equal_approx(Game.cinematics_volume, 0.75), "cinematic volume round-trips")
	check(Game.night_mode, "night mode round-trips")

	# A pre-7.1 file only knows "ambience"; it must become Environment.
	var legacy := ConfigFile.new()
	legacy.set_value("audio", "ambience", 0.42)
	legacy.save(cfg_path)
	Game.ambience_volume = 0.7
	Game.load_settings(cfg_path)
	check(is_equal_approx(Game.ambience_volume, 0.42),
		"an old ambience key migrates to Environment")
	Game.night_mode = false
	Game.master_volume = 1.0
	Game.ambience_volume = 0.7
	Game.ui_volume = 0.8
	Game.ui_muted = false
	Game.music_volume = 0.35
	Game.sfx_volume = 0.5
	Audio.apply_volumes()
	var music_bus := AudioServer.get_bus_index("Music")
	check(music_bus >= 0, "music bus is registered")
	check(absf(AudioServer.get_bus_volume_db(music_bus) -
		(linear_to_db(0.35) + float(Audio.TRIM_DB["Music"]))) < 0.05,
		"music volume and gain staging land on the music bus")
	var music_player := Audio.get_node("MusicA") as AudioStreamPlayer
	check(music_player != null and music_player.bus == "Music",
		"music players run on the music bus")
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
	check(Game.guild_xp == 150, "guild renown accumulates")
	check(Game.rank_name() == "F",
		"renown alone never certifies a rank; a trial is required")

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


func _test_combat_input() -> void:
	# Input-driven regressions: the same actions a player presses, not internal
	# helpers. This catches bindings and state transitions that direct calls miss.
	Game.start_new_run()
	Game.equipment = {"weapon": "", "armor": ""}
	var scene := Node2D.new()
	add_child(scene)
	var player: Player = (preload("res://src/actors/player.tscn") as PackedScene).instantiate()
	player.position = Vector2(120, 120)
	scene.add_child(player)
	await get_tree().physics_frame
	player.controllable = true
	player.state = Player.State.IDLE
	player.stamina = Game.stamina_max()

	Input.action_press("light_attack")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("light_attack")
	check(player.state == Player.State.ATTACK, "pressing J starts a light attack")
	var guard := 0
	while player.state == Player.State.ATTACK and guard < 60:
		await get_tree().physics_frame
		guard += 1
	check(player._combo_timer > 0.0, "the first light attack opens the combo window")
	check(player._attack_index == 0, "the first swing is combo step one")

	player.stamina = Game.stamina_max()
	Input.action_press("light_attack")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("light_attack")
	check(player.state == Player.State.ATTACK, "a second press attacks again")
	check(player._attack_index == 1, "the second press chains into combo step two")
	guard = 0
	while player.state == Player.State.ATTACK and guard < 60:
		await get_tree().physics_frame
		guard += 1

	player.invulnerable = 0.0
	player.state = Player.State.IDLE
	player.stamina = Game.stamina_max()
	Input.action_press("block")
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(player.state == Player.State.BLOCK, "holding L raises the guard")
	var parries := [0]
	player.parried.connect(func() -> void: parries[0] += 1)
	player.facing = Vector2.RIGHT
	player.block_time = 0.05
	var hp := player.health
	player.receive_hit(30.0, player.global_position + Vector2(20, 0), 0.0, false)
	check(parries[0] == 1, "a fresh guard input parries the hit")
	check(player.health == hp, "the parried hit deals no damage")
	Input.action_release("block")
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(player.state != Player.State.BLOCK, "releasing L drops the guard")

	# Bow: an input-driven shot must produce a real projectile.
	Game.add_item("bow", 1)
	Game.equip_item("bow")
	player.state = Player.State.IDLE
	player.stamina = Game.stamina_max()
	Input.action_press("light_attack")
	var arrows := 0
	for i in 30:
		await get_tree().physics_frame
		for child in scene.get_children():
			if child is ArrowProjectile:
				arrows += 1
				child.queue_free()
	Input.action_release("light_attack")
	check(arrows >= 1, "an equipped bow fires an arrow from attack input")

	# Boss phases react to real damage, and the telegraph exists for reactions.
	var boss: Enemy = (preload("res://src/actors/enemy.tscn") as PackedScene).instantiate()
	boss.configure("boss")
	boss.position = Vector2(420, 120)
	scene.add_child(boss)
	await get_tree().physics_frame
	check(boss.phase == 1, "Gorehorn starts in phase one")
	boss.health = boss.max_health * 0.5
	boss._update_boss_phase()
	check(boss.phase == 2, "damage drives Gorehorn into phase two")
	boss.health = boss.max_health * 0.18
	boss._update_boss_phase()
	check(boss.phase == 3, "damage drives Gorehorn into phase three")
	check(boss._telegraph != null, "the boss keeps its attack telegraph")

	for action: String in ["light_attack", "heavy_attack", "block", "dodge",
			"move_left", "move_right", "move_up", "move_down", "sprint"]:
		Input.action_release(action)
	await get_tree().process_frame
	scene.queue_free()
	await get_tree().process_frame


func _test_phase5() -> void:
	Game.start_new_run()
	check(ItemDB.CROPS.size() == 9, "nine crops are defined")
	for crop_id: String in ItemDB.CROPS:
		var crop: Dictionary = ItemDB.CROPS[crop_id]
		check(ItemDB.ITEMS.has("seed_%s" % crop_id), "%s seeds exist" % crop_id)
		check(ItemDB.ITEMS.has("crop_%s_prime" % crop_id), "%s has a prime grade" % crop_id)
		check(not (crop["seasons"] as Array).is_empty(), "%s has a growing season" % crop_id)

	# Calendar and season gating.
	Game.day = 1
	check(Game.season() == "spring", "day 1 is spring")
	Game.day = 9
	check(Game.season() == "summer", "day 9 is summer")
	Game.day = 17
	check(Game.season() == "autumn", "day 17 is autumn")
	Game.day = 25
	check(Game.season() == "winter", "day 25 is winter")
	Game.day = 33
	check(Game.season() == "spring", "the seasons wrap into a new year")
	check(Game.season_day() == 1, "season day counts within the block")

	Game.day = 1
	Game.weather = "clear"
	Game.house_level = 0
	Game.flags.erase("irrigation")
	var wheat_rate := Game.crop_growth_rate("wheat", 1.0, false)
	var pumpkin_rate := Game.crop_growth_rate("pumpkin", 1.0, false)
	check(Game.crop_in_season("wheat"), "wheat is in season in spring")
	check(not Game.crop_in_season("pumpkin"), "pumpkin is out of season in spring")
	check(wheat_rate > pumpkin_rate, "an in-season crop grows faster")
	check(Game.crop_growth_rate("wheat", 1.0, true) > wheat_rate,
		"compost speeds growth")
	Game.flags["irrigation"] = true
	check(Game.crop_growth_rate("wheat", 1.0, false) > wheat_rate,
		"irrigation speeds growth")
	Game.flags.erase("irrigation")
	Game.weather = "storm"
	check(Game.crop_growth_rate("wheat", 1.0, false) < wheat_rate,
		"storms slow growth")
	Game.weather = "clear"
	Game.house_level = 3
	check(Game.crop_growth_rate("pumpkin", 1.0, false) >= 1.0,
		"the greenhouse removes the off-season penalty")
	Game.house_level = 0

	# Crop quality grades.
	check(Game.crop_quality_item("wheat", 0.9) == "crop_wheat_prime",
		"a high quality score yields prime crops")
	check(Game.crop_quality_item("wheat", 0.5) == "crop_wheat_fine",
		"a middle score yields fine crops")
	check(Game.crop_quality_item("wheat", 0.1) == "crop_wheat",
		"a low score yields ordinary crops")
	check(String(ItemDB.display_name("crop_wheat_prime")).begins_with("Prime"),
		"prime crops have their own name")
	check(ItemDB.sell_price("crop_wheat_prime") > ItemDB.sell_price("crop_wheat"),
		"prime crops sell for more")
	check(ItemDB.buy_price("seed_wheat") > 0, "seeds have a purchase price")

	# Full plot loop: locked -> till -> plant -> water -> fertilize -> harvest.
	var scene := Node2D.new()
	add_child(scene)
	var plot: FarmPlot = (preload("res://src/world/farm_plot.tscn") as PackedScene).instantiate() as FarmPlot
	plot.expansion = 1
	plot.plot_id = "p5_plot"
	scene.add_child(plot)
	plot.setup("p5_plot")
	Game.add_item("hoe", 1)
	Game.add_item("water", 1)
	Game.add_item("seed_wheat", 1)
	Game.add_item("compost", 1)
	plot._on_used(null)
	check(not plot.tilled, "a locked plot cannot be tilled")
	check(plot._build_prompt().contains("locked"), "locked plots explain themselves")
	Game.farm_expansion = 1
	check(plot.unlocked(), "buying the field unlocks its plots")
	plot._on_used(null)
	check(plot.tilled, "the hoe tills a purchased plot")
	plot._on_used(null)
	check(plot.crop == "wheat", "the first seed plants wheat")
	plot._on_used(null)
	check(plot.watered, "watering starts growth")
	plot._on_used(null)
	check(plot.fertilizer == "compost", "compost fertilizes a growing crop")
	check(plot.soil > 1.0, "compost raises soil quality")
	check(Game.item_count("compost") == 0, "fertilizer is consumed")
	check(plot._progress() >= 0.0 and plot._progress() <= 1.0, "growth progress is bounded")
	plot.stage = int(ItemDB.CROPS["wheat"]["stages"]) - 1
	plot.growth = plot._stage_time()
	plot.watered = true
	plot._process(plot._stage_time())
	check(plot.harvest_ready, "a mature crop becomes harvestable")
	var wheat_before := Game.item_count("crop_wheat") + Game.item_count("crop_wheat_fine") \
		+ Game.item_count("crop_wheat_prime")
	plot._on_used(null)
	var wheat_after := Game.item_count("crop_wheat") + Game.item_count("crop_wheat_fine") \
		+ Game.item_count("crop_wheat_prime")
	check(wheat_after > wheat_before, "harvesting yields graded wheat")
	check(plot.crop == "", "the plot clears after harvest")
	check(int(Game.flags.get("harvests", 0)) >= 1, "harvests are recorded")

	# Rain waters a plot without the watering can.
	Game.weather = "rain"
	plot.crop = "rice"
	plot.watered = false
	plot.harvest_ready = false
	plot._process(0.1)
	check(plot.watered, "rain waters crops automatically")
	Game.weather = "clear"

	# Gathering: tool tiers, quality and regeneration.
	Game.add_item("axe", 1)
	var tree: ResourceNode = (preload("res://src/world/resource_node.tscn") as PackedScene).instantiate() as ResourceNode
	tree.setup(ResourceNode.Kind.TREE, 0)
	tree.position = Vector2(40, 40)
	scene.add_child(tree)
	var wood_before := Game.item_count("wood")
	for i in 5:
		tree.interact(null)
	check(tree.depleted, "chopping a tree depletes it")
	check(Game.item_count("wood") >= wood_before + 3, "trees yield wood")
	tree.respawn_left = 0.0
	tree._process(0.1)
	check(not tree.depleted, "trees regenerate after their timer")

	var rock: ResourceNode = (preload("res://src/world/resource_node.tscn") as PackedScene).instantiate() as ResourceNode
	rock.setup(ResourceNode.Kind.ROCK, 0)
	rock.position = Vector2(70, 40)
	scene.add_child(rock)
	var stone_before := Game.item_count("stone")
	rock.interact(null)
	check(Game.item_count("stone") == stone_before, "rock needs a pickaxe")
	Game.add_item("pickaxe", 1)
	for i in 4:
		rock.interact(null)
	check(Game.item_count("stone") > stone_before, "a pickaxe mines stone")
	check(rock.depleted, "mining depletes the rock")

	var herb: ResourceNode = (preload("res://src/world/resource_node.tscn") as PackedScene).instantiate() as ResourceNode
	herb.setup(ResourceNode.Kind.HERB, 0)
	herb.position = Vector2(100, 40)
	scene.add_child(herb)
	var herb_before := Game.item_count("herb")
	herb.interact(null)
	check(Game.item_count("herb") > herb_before, "foraging yields herbs")

	var spot := FishingSpot.new()
	spot.position = Vector2(130, 40)
	scene.add_child(spot)
	check(spot.get_prompt(null).contains("rod"), "fishing needs a rod")
	var fish_before := Game.item_count("fish") + Game.item_count("carp") \
		+ Game.item_count("trout")
	Game.add_item("fine_rod", 1)
	spot.interact(null)
	var fish_after := Game.item_count("fish") + Game.item_count("carp") \
		+ Game.item_count("trout")
	check(fish_after > fish_before, "casting lands a fish")
	check(spot.cooldown > 0.0, "a fishing spot rests between casts")

	# Crafting: transactions, stations and level gates.
	Game.start_new_run()
	Game.add_item("wood", 30)
	Game.add_item("stone", 12)
	Game.add_item("ore", 12)
	Game.add_item("fiber", 12)
	Game.add_item("crop_wheat", 8)
	Game.add_item("crop_potato", 2)
	Game.add_item("crop_carrot", 2)
	Game.add_item("crop_onion", 2)
	Game.add_item("crop_pumpkin", 1)
	Game.add_item("crop_moonbell", 1)
	Game.add_item("crop_cabbage", 2)
	Game.add_item("herb", 3)
	Game.add_item("fish", 1)
	Game.add_item("egg", 1)
	Game.add_item("firewood", 2)
	Game.add_item("mushroom", 2)
	Game.add_item("flour", 4)
	Game.add_item("ingot", 4)
	Game.add_item("plank", 2)
	check(Game.craft_level() == 1, "crafting starts at level one")
	check(not Game.can_craft(ItemDB.recipe_by_id("war_axe")),
		"advanced recipes are gated by crafting level")
	var wood_now := Game.item_count("wood")
	check(Game.craft("firewood") == 3, "logs split into firewood")
	check(Game.item_count("wood") == wood_now - 1, "the recipe consumes its log")
	check(Game.craft_xp > 0, "crafting grants crafting xp")
	check(Game.craft("missing_recipe") == 0, "unknown recipes do nothing")
	var flour_before := Game.item_count("flour")
	check(Game.craft("flour") == 1, "wheat mills into flour")
	check(Game.item_count("flour") == flour_before + 1, "flour enters the satchel")
	var ingot_before := Game.item_count("ingot")
	check(Game.craft("ingot") == 1, "the forge smelts an ingot")
	check(Game.item_count("ingot") == ingot_before + 1, "the ingot is added")
	check(Game.craft("bread") == 2, "the kitchen bakes bread")
	check(Game.craft("stew") == 1, "the kitchen cooks stew")
	check(Game.item_count("crop_potato") == 1, "cooking consumes its crops")
	Game.craft_xp = 200
	check(Game.craft_level() >= 4, "crafting xp raises the level")
	Game.add_item("plank", 2)
	check(Game.craft("steel_sword") == 1, "a high level unlocks the steel sword")
	var ore_before := Game.item_count("ore")
	check(Game.craft("steel_sword") == 0, "a recipe without materials does nothing")
	check(Game.item_count("ore") == ore_before, "a failed craft consumes nothing")
	check(Game.craft("firewood", 5) == 15, "recipes can be batched")

	# Market: stock, demand, ledger, atomic trades and daily orders.
	Game.start_new_run()
	Game.coins = 300
	var stock := Game.market_stock("seed_rice")
	var price := Game.market_price_buy("seed_rice")
	check(price > 0, "seeds have a market price")
	check(Game.buy_item("seed_rice", 1), "buying a seed succeeds")
	check(Game.coins == 300 - price, "buying spends the listed price")
	check(Game.market_stock("seed_rice") == stock - 1, "buying reduces merchant stock")
	check(Game.item_count("seed_rice") == 1, "bought goods enter the satchel")
	check(Game.ledger_expenses() == price, "purchases appear in the ledger")
	var coins_after := Game.coins
	check(not Game.buy_item("seed_rice", 999), "buying beyond stock fails")
	check(Game.coins == coins_after, "a failed purchase spends nothing")
	Game.coins = 0
	check(not Game.buy_item("potion", 1), "buying without coins fails")
	Game.coins = 500
	Game.add_item("crop_wheat", 4)
	var sell_price := Game.market_price_sell("crop_wheat")
	check(sell_price > 0, "crops have a sell price")
	check(Game.sell_item("crop_wheat", 2), "selling crops succeeds")
	check(Game.coins == 500 + sell_price * 2, "selling pays the listed price")
	check(Game.item_count("crop_wheat") == 2, "selling removes the goods")
	check(Game.ledger_income() == sell_price * 2, "sales appear in the ledger")
	check(not Game.sell_item("crop_wheat", 9), "selling more than held fails")
	check(not Game.sell_item("crop_wheat", 0), "zero-quantity sales are rejected")
	var price_high := Game.market_price_sell("crop_wheat")
	Game.add_item("crop_wheat", 30)
	Game.sell_item("crop_wheat", 10)
	check(Game.market_price_sell("crop_wheat") < price_high,
		"flooding the stall lowers the price")
	Game.coins = 1000
	var buy_unit := Game.market_price_buy("wood")
	check(Game.buy_item("wood", 1), "wood can be bought")
	var sell_unit := Game.market_price_sell("wood")
	check(sell_unit < buy_unit, "the buy/sell spread prevents free money")
	var coins_trade := Game.coins
	check(Game.sell_item("wood", 1), "the same wood can be sold back")
	check(Game.coins < coins_trade + buy_unit, "selling back cannot print coins")

	check(Game.daily_orders.size() == 2, "two daily orders are posted")
	var order: Dictionary = Game.daily_orders[0]
	check(String(order["id"]) != "", "daily orders have ids")
	Game.add_item(String(order["item"]), int(order["amount"]))
	var order_coins := Game.coins
	check(Game.fulfil_order(String(order["id"])), "a daily order can be delivered")
	check(Game.coins > order_coins, "delivering an order pays coins")
	check(not Game.fulfil_order(String(order["id"])), "an order cannot be delivered twice")
	var income_before := Game.ledger_income()
	Game._advance_day()
	check(Game.ledger_today["income"] == 0, "the daily ledger resets at midnight")
	check(Game.yesterday_income() == income_before, "yesterday keeps the day's totals")
	check(Game.daily_orders.size() == 2, "new daily orders arrive with the day")
	check(Game.market_stock("seed_rice") > 0, "the merchant restocks")
	check(Game.weather in ["clear", "rain", "storm", "fog"], "weather stays well-formed")

	# Property, storage and livestock.
	Game.start_new_run()
	Game.coins = 12000
	var exp_before := Game.ledger_expenses()
	check(Game.upgrade_house(), "the house can be upgraded")
	check(Game.house_level == 1, "the house reaches level one")
	check(Game.storage_capacity() == 60, "the cottage holds sixty units")
	check(Game.ledger_expenses() > exp_before, "property purchases enter the ledger")
	Game.add_item("wood", 80)
	check(Game.deposit_item("wood", 50), "goods can be stored")
	check(Game.storage_count("wood") == 50, "storage tracks the stack")
	check(not Game.deposit_item("wood", 20), "storage refuses overflow")
	check(Game.item_count("wood") == 30, "a refused deposit keeps the satchel intact")
	check(Game.withdraw_item("wood", 10), "goods can be withdrawn")
	check(Game.item_count("wood") == 40, "withdrawals return to the satchel")
	check(not Game.withdraw_item("wood", 999), "over-withdrawing fails")

	check(Game.buy_farmland(), "the south field can be bought")
	check(Game.farm_expansion == 1, "buying the field records it")
	check(Game.plot_unlocked(1), "the expansion plots unlock")
	check(not Game.buy_farmland(), "the field cannot be bought twice")
	check(Game.buy_building("coop"), "a coop can be built")
	check(Game.buy_animal("chicken"), "a chicken can be bought")
	check(Game.animal_count("chicken") == 1, "the chicken joins the coop")
	Game.add_item("feed", 2)
	check(Game.feed_animals("chicken") == 1, "animals eat feed")
	check(Game.item_count("feed") == 1, "feeding consumes the feed")
	Game._advance_day()
	check(Game.animals_ready("chicken") == 1, "fed chickens produce by morning")
	check(Game.collect_animal_produce("chicken").has("egg"), "chickens lay eggs")
	check(Game.item_count("egg") == 1, "eggs enter the satchel")
	check(Game.buy_building("barn"), "a barn can be built")
	check(Game.buy_animal("cow"), "a cow can be bought")
	check(Game.buy_animal("goat"), "a goat can be bought")
	Game.add_item("feed", 4)
	Game.feed_animals()
	Game._advance_day()
	check(Game.collect_animal_produce("cow").has("milk"), "cows give milk")
	check(Game.collect_animal_produce("goat").has("cheese"), "goats give cheese")
	for i in 4:
		Game.buy_animal("chicken")
	check(Game.animal_count("chicken") == 4, "the coop fills to capacity")
	check(not Game.buy_animal("chicken"), "the coop refuses over-capacity")
	check(Game.upgrade_house(), "the farmhouse upgrade succeeds")
	check(Game.upgrade_house(), "the manor upgrade succeeds")
	check(Game.greenhouse(), "the manor adds a greenhouse")
	Game.day = 1
	Game.weather = "clear"
	check(Game.crop_growth_rate("pumpkin", 1.0, false) >= 1.0,
		"greenhouse crops ignore winter and off-season")

	# Save compatibility for every new field.
	var path := "user://test_phase5_save.json"
	SaveManager.delete_save(path)
	Game.farm["5_5"] = {"crop": "wheat", "stage": 2, "watered": true, "ready": false,
		"growth": 3.0, "soil": 1.2, "fertilizer": "compost"}
	Game.storage["wood"] = 12
	Game.craft_xp = 45
	check(SaveManager.save_game(Vector2(7, 8), path), "phase 5 save writes")
	Game.house_level = 0
	Game.storage.clear()
	Game.livestock.clear()
	Game.craft_xp = 0
	check(SaveManager.load_game(path), "phase 5 save loads")
	check(Game.house_level == 3, "house level round-trips")
	check(Game.storage_count("wood") == 12, "storage round-trips")
	check(Game.craft_xp == 45, "crafting xp round-trips")
	check(Game.animal_count("chicken") == 4, "livestock round-trips")
	check(is_equal_approx(float(Game.farm["5_5"]["soil"]), 1.2), "farm plot state round-trips")
	check(Game.daily_orders.size() == 2, "daily orders round-trip")
	check(Game.market.has("stock"), "market state round-trips")
	SaveManager.delete_save(path)

	Game.start_new_run()
	Game.coins = 50
	check(SaveManager.save_game(Vector2(1, 1), path), "pre-write for validation")
	var bad := Game.get_save_data()
	bad["storage"] = {"wood": -4}
	_write_text(path, JSON.stringify(bad))
	check(not SaveManager.load_game(path), "negative storage is rejected")
	bad = Game.get_save_data()
	bad["livestock"] = [{"kind": "dragon"}]
	_write_text(path, JSON.stringify(bad))
	check(not SaveManager.load_game(path), "unknown livestock is rejected")
	bad = Game.get_save_data()
	bad.erase("house_level")
	bad.erase("storage")
	bad.erase("livestock")
	bad.erase("market")
	bad.erase("ledger_today")
	bad.erase("daily_orders")
	bad.erase("craft_xp")
	_write_text(path, JSON.stringify(bad))
	check(SaveManager.load_game(path), "a Phase 4 save still loads")
	check(Game.house_level == 0, "missing property defaults to a camp")
	check(Game.storage.is_empty(), "missing storage defaults to empty")
	check(Game.livestock.is_empty(), "missing livestock defaults to none")
	SaveManager.delete_save(path)

	await get_tree().process_frame
	scene.queue_free()
	await get_tree().process_frame
	Game.start_new_run()

func _first_offer(kind: String) -> Dictionary:
	for offer: Dictionary in Game.quest_board:
		if String(offer.get("type", "")) == kind:
			return offer
	return {}


func _test_phase6() -> void:
	# ------------------------------------------------------------ catalogue
	Game.start_new_run()
	check(QuestDB.RANK_ORDER.size() == 7, "seven guild ranks run F to S")
	check(QuestDB.RANKS.size() == 7, "every rank has a trial definition")
	for i in QuestDB.RANKS.size():
		var rank: Dictionary = QuestDB.RANKS[i]
		check(String(rank["letter"]) == String(QuestDB.RANK_ORDER[i]),
			"rank %s sits at index %d" % [String(rank["letter"]), i])
		check(String(rank.get("threats", "")) != "",
			"rank %s lists its threat band" % String(rank["letter"]))
		if i > 0:
			check(String(rank.get("exam_kind", "")) != "",
				"rank %s has a promotion trial target" % String(rank["letter"]))
			check(int(rank.get("exam_kills", 0)) >= 1,
				"rank %s trial demands a kill" % String(rank["letter"]))
	var quest_ids := {}
	for def: Dictionary in QuestDB.QUESTS:
		var id := String(def["id"])
		check(not quest_ids.has(id), "quest id %s is unique" % id)
		quest_ids[id] = true
		check(QuestDB.RANK_ORDER.has(String(def.get("rank", ""))),
			"%s has a valid rank" % id)
		check(String(def.get("desc", "")) != "", "%s has a description" % id)
		check(int(def.get("coins", 0)) > 0, "%s pays coins" % id)
		check(int(def.get("gxp", 0)) > 0, "%s pays guild renown" % id)
		check(int(def.get("xp", 0)) > 0, "%s pays experience" % id)
		match String(def.get("objective", "")):
			"hunt":
				check(Enemy.TYPES.has(String(def.get("kind", ""))),
					"%s hunts a known monster" % id)
				check(int(def.get("target", 0)) >= 1, "%s has a hunt target" % id)
			"gather", "deliver":
				check(ItemDB.ITEMS.has(String(def.get("item", ""))),
					"%s needs a real item" % id)
				check(int(def.get("amount", 0)) >= 1, "%s has a delivery amount" % id)
			"clear":
				check(QuestDB.DUNGEONS.has(String(def.get("dungeon", ""))),
					"%s clears a real dungeon" % id)
			"travel":
				check(QuestDB.REGIONS.has(String(def.get("place", ""))),
					"%s travels to a real region" % id)
			"defend":
				check(int(def.get("target", 0)) >= 1, "%s has a defense target" % id)
			_:
				check(false, "%s has a known objective" % id)
	for item_id: String in ["cave_crystal", "wraith_essence", "ancient_relic",
			"ruins_tablet", "beast_hide", "venom_sac", "thunder_core", "fang_dagger",
			"bone_spear", "guild_blade", "wraith_blade", "crystal_vest",
			"expedition_cloak"]:
		check(ItemDB.ITEMS.has(item_id), "%s is in the item catalogue" % item_id)
		check(ResourceLoader.exists("res://assets/art/ui/items/%s.png" % item_id),
			"%s has an icon" % item_id)
	for recipe_id: String in ["fang_dagger", "bone_spear", "guild_blade",
			"crystal_vest", "wraith_blade", "expedition_cloak"]:
		var recipe := ItemDB.recipe_by_id(recipe_id)
		check(not recipe.is_empty(), "%s recipe exists" % recipe_id)
		check(String(recipe.get("station", "")) in ["forge", "workbench"],
			"%s is made at a station" % recipe_id)
		for mat: String in recipe.get("cost", {}):
			check(ItemDB.ITEMS.has(mat), "%s material %s exists" % [recipe_id, mat])
	for adv: Dictionary in QuestDB.ADVENTURERS:
		check((adv.get("schedule", []) as Array).size() >= 2,
			"%s has a daily schedule" % String(adv["name"]))
		check((adv.get("lines", []) as Array).size() >= 2,
			"%s has guild conversation" % String(adv["name"]))
	for secret_id: String in QuestDB.SECRETS:
		var secret: Dictionary = QuestDB.SECRETS[secret_id]
		check(not QuestDB.quest_by_id(String(secret.get("quest", ""))).is_empty(),
			"secret %s unlocks a real quest" % secret_id)

	# --------------------------------------------------- rank trials (no XP rank)
	Game.start_new_run()
	Game.flags["guild_joined"] = true
	check(not Game.can_take_rank_exam(), "a fresh F rank cannot take the Bronze trial")
	Game.guild_xp = 150
	Game.stats["quests_done"] = 3
	Game.level = 3
	check(Game.gear_score() >= 6, "level and gear reach the Bronze gear score")
	check(Game.can_take_rank_exam(), "renown, quests and gear unlock the Bronze trial")
	check(Game.begin_rank_exam(), "the Bronze trial can begin")
	check(Game.exam_kind() == "goblin", "the Bronze trial sends goblins")
	check(Game.exam_target() == 2, "the Bronze trial needs two goblins")
	check(not Game.complete_rank_exam(), "an unfinished trial cannot be certified")
	Game.register_kill("goblin")
	check(Game.exam_progress() == 1, "trial kills are tracked separately")
	Game.register_kill("slime")
	check(Game.exam_progress() == 1, "unrelated kills do not count for the trial")
	Game.register_kill("goblin")
	check(Game.exam_ready(), "the trial objective completes")
	var rank_coins := Game.coins
	check(Game.complete_rank_exam(), "a finished trial certifies the rank")
	check(Game.rank_name() == "E", "the Bronze trial certifies rank E")
	check(Game.exam.is_empty(), "certification clears the trial")
	check(Game.coins > rank_coins, "promotion pays a trial bounty")
	check(Game.rank_name() != "D", "one trial advances exactly one rank")
	var rank_changed := [""]
	Game.rank_changed.connect(func(letter: String) -> void: rank_changed[0] = letter)
	# The next trial needs gear the fresh character does not have.
	Game.guild_xp = 400
	Game.stats["quests_done"] = 8
	Game.level = 6
	check(not Game.can_take_rank_exam(), "the Iron trial demands real equipment")
	Game.add_item("sword", 1)
	Game.add_item("leather_vest", 1)
	Game.equip_item("sword")
	Game.equip_item("leather_vest")
	check(Game.can_take_rank_exam(), "equipping gear unlocks the Iron trial")
	check(Game.begin_rank_exam(), "the Iron trial begins")
	check(Game.exam_kind() == "ogre", "the Iron trial sends an ogre")
	Game.register_kill("ogre")
	check(Game.complete_rank_exam(), "the Iron trial certifies rank D")
	check(rank_changed[0] == "D", "rank changes are announced")

	# ------------------------------------------------------- quest lifecycle
	Game.start_new_run()
	Game.flags["guild_joined"] = true
	Game._refresh_quest_board()
	check(Game.is_quest_offered("m1"), "the main story opens with m1")
	check(not Game.is_quest_offered("m2"), "m2 waits for m1 to be completed")
	check(not Game.is_quest_offered("m3"), "the E-rank main quest is gated at F")
	check(Game.accept_quest("m1"), "m1 can be accepted")
	check(Game.active_quest_count() == 1, "accepted quests enter the log")
	check(not Game.accept_quest("m1"), "the same quest cannot be accepted twice")
	check(Game.quest_progress(Game.active_quest("m1")) == 0,
		"wood is counted from the satchel")
	Game.add_item("wood", 4)
	check(Game.quest_ready(Game.active_quest("m1")), "delivering the wood completes m1")
	var quest_coins := Game.coins
	var quest_renown := Game.guild_xp
	var quest_result := Game.turn_in_quest("m1")
	check(not quest_result.is_empty(), "m1 turns in")
	check(Game.coins > quest_coins, "quests pay coins")
	check(Game.guild_xp > quest_renown, "quests pay guild renown")
	check(int(Game.stats.get("quests_done", 0)) == 1, "quest completions are counted")
	check(Game.completed_quests.has("m1"), "completed story quests are recorded")
	check(Game.item_count("wood") == 0, "delivery quests consume their goods")
	check(Game.reputation_of("ashmara") == 4, "quests grant regional reputation")
	check(Game.is_quest_offered("m2"), "m2 unlocks after m1")
	check(not Game.is_quest_offered("m1"), "completed story quests leave the board")
	check(Game.turn_in_quest("m1").is_empty(), "a turned-in quest cannot pay twice")

	check(Game.accept_quest("m2"), "m2 can be accepted")
	for i in 6:
		Game.register_kill("slime")
	check(Game.quest_progress(Game.active_quest("m2")) == 6, "hunt progress tracks kills")
	check(not Game.turn_in_quest("m2").is_empty(), "m2 turns in")
	check(Game.is_quest_offered("m3") == false, "m3 unlocks only at rank E")

	# Cancelling is always allowed and never keeps credit.
	Game._refresh_quest_board()
	var slime_offer: Dictionary = {}
	for offer: Dictionary in Game.quest_board:
		if String(offer.get("type", "")) == "daily" \
				and String(offer.get("objective", "")) == "hunt":
			slime_offer = offer
			break
	check(not slime_offer.is_empty(), "the daily board posts a hunt")
	var slime_qid := String(slime_offer.get("qid", ""))
	check(Game.accept_quest(slime_qid), "a daily commission can be accepted")
	Game.register_kill(String(slime_offer.get("kind", "slime")))
	check(int(Game.active_quest(slime_qid).get("progress", 0)) == 1,
		"daily hunt progress advances")
	check(Game.cancel_quest(slime_qid), "dailies can be abandoned")
	check(Game.active_quest_count() == 0, "abandoning frees the log slot")
	check(Game.is_quest_offered(slime_qid), "the board keeps the abandoned offer")
	check(Game.accept_quest(slime_qid), "the abandoned offer can be retaken")
	check(int(Game.active_quest(slime_qid).get("progress", 0)) == 0,
		"retaking resets hunt progress (no free completion)")
	Game.cancel_quest(slime_qid)

	# Three active contracts, and no fourth.
	Game.guild_rank = 1
	Game._refresh_quest_board()
	var taken := 0
	for offer: Dictionary in Game.quest_board:
		if Game.active_quest_count() >= 3:
			break
		if Game.accept_quest(String(offer["qid"])):
			taken += 1
	check(Game.active_quest_count() == 3, "three contracts fill the log")
	var mutator: Dictionary = {}
	for offer: Dictionary in Game.quest_board:
		if Game.active_quest(String(offer["qid"])).is_empty():
			mutator = offer
			break
	check(not mutator.is_empty(), "an unaccepted offer remains on the board")
	if not mutator.is_empty():
		check(not Game.accept_quest(String(mutator["qid"])),
			"a fourth contract is refused")

	# Rank gating: a fresh F board only posts F work.
	Game.start_new_run()
	Game.flags["guild_joined"] = true
	Game._refresh_quest_board()
	var locked_offers := 0
	for offer: Dictionary in Game.quest_board:
		if QuestDB.rank_index(String(offer.get("rank", "F"))) > 0:
			locked_offers += 1
	check(locked_offers == 0, "rank F only sees F-rank work")
	check(not Game.accept_quest("d_sentinels"), "high-rank work cannot be accepted early")

	# ------------------------------------------------- daily / weekly rollover
	var daily_offer := _first_offer("daily")
	var daily_qid := String(daily_offer["qid"])
	check(Game.accept_quest(daily_qid), "daily accepted before midnight")
	var before_day := Game.day
	Game._advance_day()
	check(Game.day == before_day + 1, "midnight advances the day")
	check(Game.active_quest(daily_qid).is_empty(), "unfinished dailies expire at midnight")
	check(not Game.is_quest_offered(daily_qid), "the old day's daily id expires")
	check(not _first_offer("daily").is_empty(), "a new daily board is posted")

	Game.start_new_run()
	Game.flags["guild_joined"] = true
	Game.guild_rank = 3
	Game._refresh_quest_board()
	var weekly_offer := _first_offer("weekly")
	check(not weekly_offer.is_empty(), "C rank opens the weekly board")
	var weekly_qid := String(weekly_offer["qid"])
	check(Game.accept_quest(weekly_qid), "a weekly bounty can be accepted")
	Game._advance_day()
	check(not Game.active_quest(weekly_qid).is_empty(), "weeklies survive midnight")
	Game.day = (Game.quest_week + 1) * 7 + 1
	Game._advance_day()
	check(Game.active_quest(weekly_qid).is_empty(), "weeklies expire with the week")

	# ------------------------------------------------------------ hidden quests
	Game.start_new_run()
	Game.flags["guild_joined"] = true
	check(not Game.is_quest_offered("h_shrine"), "hidden quests are not posted")
	check(Game.discover_secret("shrine"), "the shrine can be discovered")
	check(not Game.discover_secret("shrine"), "a discovery only happens once")
	check(Game.is_quest_offered("h_shrine"), "a discovery posts its hidden contract")
	check(Game.accept_quest("h_shrine"), "the hidden contract can be accepted")
	Game.add_item("ancient_relic", 1)
	check(not Game.turn_in_quest("h_shrine").is_empty(), "the hidden contract pays out")
	check(Game.completed_quests.has("h_shrine"), "the hidden quest is recorded")
	check(Game.secret_found("shrine"), "the secret stays discovered")

	# ------------------------------------------------------- emergency defense
	Game.start_new_run()
	Game.flags["guild_joined"] = true
	check(not Game.defense_pending(), "no defense event by default")
	check(Game.start_defense_event(4), "an emergency defense can start")
	check(Game.defense_pending(), "the defense event is pending")
	check(Game.active_quest_count() == 1, "the defense event posts a contract")
	var defense_qid := String(Game.pending_defense.get("quest", ""))
	for i in 4:
		Game.register_kill("goblin")
	check(Game.defense_kills() >= 4, "raider kills advance the defense")
	check(Game.quest_ready(Game.active_quest(defense_qid)), "the defense contract completes")
	var defense_coins := Game.coins
	check(not Game.turn_in_quest(defense_qid).is_empty(), "the defense bounty pays")
	check(Game.coins > defense_coins, "the defense pays coins")
	check(not Game.defense_pending(), "turning in clears the emergency")

	# ------------------------------------------------------------- dungeons
	Game.start_new_run()
	for dungeon_id: String in QuestDB.DUNGEONS:
		var layout: Dictionary = DungeonLayout.build(dungeon_id)
		var rows: Array = layout["rows"]
		check(rows.size() == DungeonLayout.H, "%s has a full-height grid" % dungeon_id)
		check(DungeonLayout.floor_count(rows) > 120, "%s has real floor space" % dungeon_id)
		var entrance: Vector2i = layout["entrance"]
		var exit_cell: Vector2i = layout["exit"]
		var seen := DungeonLayout.reachable_cells(rows, entrance)
		check(seen.size() == DungeonLayout.floor_count(rows),
			"%s has no unreachable floor (no softlock)" % dungeon_id)
		check(seen.has(exit_cell), "%s exit is reachable from the entrance" % dungeon_id)
		check(exit_cell.distance_to(entrance) <= 2.0, "%s exit stays at the entrance" % dungeon_id)
		check((layout["chests"] as Array).size() == 6, "%s holds six chests" % dungeon_id)
		check((layout["traps"] as Array).size() == 4, "%s hides four traps" % dungeon_id)
		check((layout["spawns"] as Array).size() >= 8, "%s populates its rooms" % dungeon_id)
		check(Enemy.TYPES.has(String(layout["info"].get("miniboss", ""))),
			"%s miniboss is a real monster" % dungeon_id)
		var rare_chests := 0
		for chest: Dictionary in layout["chests"]:
			if bool(chest.get("rare", false)):
				rare_chests += 1
		check(rare_chests == 1, "%s has exactly one rare strongbox" % dungeon_id)

	check(Game.dungeon_unlocked("whispering_cave"), "F rank can enter the cave")
	check(not Game.dungeon_unlocked("sunken_ruins"), "the Sunken Court needs C rank")
	Game.guild_rank = 3
	check(Game.dungeon_unlocked("sunken_ruins"), "C rank opens the Sunken Court")
	check(not Game.dungeon_unlocked("storm_barrow"), "the Storm Barrow waits for B rank")
	Game.guild_rank = 4
	check(Game.dungeon_unlocked("storm_barrow"), "B rank opens the Storm Barrow")

	var chest_coins := Game.coins
	var chest_loot := Game.loot_dungeon_chest("whispering_cave", "p6_chest", false)
	check(not chest_loot.is_empty(), "a chest pays loot")
	check(int(chest_loot.get("coins", 0)) > 0, "chests contain coins")
	check(Game.coins > chest_coins, "chest coins reach the purse")
	check(Game.dungeon_chest_looted("whispering_cave", "p6_chest"),
		"a looted chest is recorded")
	check(Game.loot_dungeon_chest("whispering_cave", "p6_chest", false).is_empty(),
		"a chest cannot be farmed twice")

	Game.guild_rank = 2
	var dungeon_reward := Game.complete_dungeon("sunken_ruins")
	check(int(dungeon_reward.get("coins", 0)) > 0, "clearing a dungeon pays a bounty")
	check(Game.dungeon_cleared("sunken_ruins"), "dungeon completion is recorded")
	check(int(Game.stats.get("dungeons_cleared", 0)) == 1, "dungeon clears are counted")
	check(Game.complete_dungeon("sunken_ruins").is_empty(),
		"the completion bounty is paid once")
	Game.dungeon_miniboss_defeated("sunken_ruins")
	check(Game.miniboss_defeated("sunken_ruins"), "miniboss kills are recorded")
	check(not Game.dungeon_respawn_ready("sunken_ruins"),
		"respawns wait for their window")
	Game.day += int(QuestDB.DUNGEONS["sunken_ruins"]["respawn_days"])
	check(Game.dungeon_respawn_ready("sunken_ruins"), "the respawn window opens")
	Game.reset_dungeon_for_respawn("sunken_ruins")
	check(not Game.miniboss_defeated("sunken_ruins"), "respawn resets the guardian")
	check(Game.dungeon_cleared("sunken_ruins"), "respawn keeps the completion record")
	Game.mark_dungeon_room("whispering_cave", "r0_0")
	check(Game.dungeon_room_marked("whispering_cave", "r0_0"),
		"explored rooms are recorded")

	# ---------------------------------------------------- gear and rare crafting
	Game.start_new_run()
	var bare_gear := Game.gear_score()
	Game.add_item("sword", 1)
	Game.equip_item("sword")
	check(Game.gear_score() > bare_gear, "equipping a weapon raises gear score")
	Game.add_item("goblin_fang", 4)
	Game.add_item("plank", 1)
	Game.add_item("fiber", 2)
	Game.craft_xp = 200
	check(Game.craft("fang_dagger") == 1, "monster fangs forge a rare dagger")
	check(bool(ItemDB.get_item("fang_dagger").get("rare", false)),
		"the fang dagger is flagged rare")
	check(Game.equip_item("fang_dagger"), "the rare dagger can be equipped")
	check(Game.gear_score() > bare_gear + 6, "rare gear adds a gear-score bonus")

	# ---------------------------------------------- achievements and titles
	Game.start_new_run()
	check(not Game.achievements.has("first_harvest"), "achievements start locked")
	Game.record_harvest()
	check(Game.achievements.has("first_harvest"), "harvesting unlocks First Furrow")
	check(Game.title_unlocked("storm_touched"), "the starting title is available")
	for i in 25:
		Game.register_kill("slime")
	check(Game.achievements.has("slimebane"), "slime kills unlock Slimebane")
	check(Game.title_unlocked("slimebane"), "an achievement unlocks its title")
	check(Game.equip_title("slimebane"), "a title can be equipped")
	check(Game.active_title_name() == "Slimebane", "the equipped title is displayed")
	check(is_equal_approx(Game.quest_coin_multiplier(), 1.05),
		"Slimebane pays 5% more on quests")
	Game.add_reputation({"ashmara": 5})
	check(Game.reputation_of("ashmara") == 5, "reputation is tracked per region")
	check(Game.total_reputation() >= 5, "regional reputation totals")
	var rival_before := int(Game.rival.get("renown", 0))
	Game._advance_day()
	check(int(Game.rival.get("renown", 0)) > rival_before,
		"the rival adventurer progresses each day")
	check(Game.rival_rank() >= 0, "the rival's rank stays valid")

	# --------------------------------------------------------------- save/load
	var path := "user://test_phase6_save.json"
	SaveManager.delete_save(path)
	Game.start_new_run()
	Game.flags["guild_joined"] = true
	Game.guild_rank = 2
	Game.stats["quests_done"] = 9
	Game._refresh_quest_board()
	Game.add_item("wood", 4)
	Game.accept_quest("m1")
	Game.discover_secret("shrine")
	Game.guild_xp = 900
	Game.achievements = ["first_blood"]
	Game.titles = ["storm_touched", "goblin_bane"]
	Game.active_title = "goblin_bane"
	Game.reputation["ruins"] = 12
	Game.dungeon_miniboss_defeated("whispering_cave")
	Game.dungeon_state_for("whispering_cave")["cleared"] = true
	Game.mark_dungeon_room("whispering_cave", "r0_0")
	Game.exam = {"rank": 3, "kind": "ruin_sentinel", "target": 1, "kills": 0,
		"day": Game.day}
	check(SaveManager.save_game(Vector2(5, 6), path), "phase 6 save writes")
	Game.start_new_run()
	check(SaveManager.load_game(path), "phase 6 save loads")
	check(Game.guild_rank == 2, "guild rank round-trips")
	check(Game.guild_xp == 900, "guild renown round-trips")
	check(not Game.active_quest("m1").is_empty(), "accepted quests round-trip")
	check(Game.secret_found("shrine"), "discovered secrets round-trip")
	check(Game.active_title == "goblin_bane", "the equipped title round-trips")
	check(Game.reputation_of("ruins") == 12, "reputation round-trips")
	check(Game.dungeon_room_marked("whispering_cave", "r0_0"),
		"dungeon rooms round-trip")
	check(Game.dungeon_cleared("whispering_cave"), "dungeon clears round-trip")
	check(not Game.exam.is_empty(), "an in-progress trial round-trips")

	# Phase 5 saves without any Phase 6 keys keep loading with defaults.
	SaveManager.delete_save(path)
	Game.start_new_run()
	Game.coins = 50
	check(SaveManager.save_game(Vector2(1, 1), path), "pre-write for compatibility")
	var legacy: Dictionary = Game.get_save_data()
	for key: String in ["guild_rank", "quests", "exam", "achievements", "titles",
			"reputation", "dungeon_state", "stats", "secrets_found", "rival",
			"pending_defense", "visited_regions", "escort", "completed_quests",
			"quest_week"]:
		legacy.erase(key)
	_write_text(path, JSON.stringify(legacy))
	check(SaveManager.load_game(path), "a Phase 5 save still loads")
	check(Game.guild_rank == 0, "missing rank defaults to F")
	check(Game.quests.is_empty(), "missing quests default to empty")
	check(Game.titles.size() >= 1, "missing titles fall back to the starting title")
	check(Game.dungeon_state.is_empty(), "missing dungeons default to unexplored")

	var bad_rank: Dictionary = Game.get_save_data()
	bad_rank["guild_rank"] = 9
	_write_text(path, JSON.stringify(bad_rank))
	check(not SaveManager.load_game(path), "an impossible rank is rejected")
	var bad_quest: Dictionary = Game.get_save_data()
	bad_quest["quests"] = [{"id": "not_a_quest", "progress": 1}]
	_write_text(path, JSON.stringify(bad_quest))
	check(not SaveManager.load_game(path), "an unknown quest id is rejected")
	var bad_stats: Dictionary = Game.get_save_data()
	bad_stats["stats"] = {"kills": -1}
	_write_text(path, JSON.stringify(bad_stats))
	check(not SaveManager.load_game(path), "negative statistics are rejected")
	SaveManager.delete_save(path)

	# ------------------------------------------------- economy over four seasons
	Game.start_new_run()
	Game.coins = 250
	Game.flags["guild_joined"] = true
	Game.guild_rank = 2
	Game._refresh_quest_board()
	var richest := Game.coins
	var poorest := Game.coins
	for _d in 32:
		Game.add_item("crop_wheat", 4)
		Game.sell_item("crop_wheat", 2)
		Game.buy_item("seed_wheat", 2)
		Game._advance_day()
		check(Game.coins >= 0, "day %d never leaves the purse negative" % Game.day)
		richest = maxi(richest, Game.coins)
		poorest = mini(poorest, Game.coins)
	var negative_stacks := 0
	for id: String in Game.inventory:
		if int(Game.inventory[id]) < 0:
			negative_stacks += 1
	check(negative_stacks == 0, "a season of trade leaves no negative stacks")
	var negative_stock := 0
	for id: String in Game.market.get("stock", {}):
		if int(Game.market["stock"][id]) < 0:
			negative_stock += 1
	check(negative_stock == 0, "merchant stock never goes negative")
	check(Game.ledger_income() >= 0 and Game.ledger_expenses() >= 0,
		"the daily ledger stays sane")
	check(richest < 60000, "thirty-two days of farming cannot runaway inflate")
	check(poorest >= 0, "the run never goes bankrupt below zero")

	# ----------------------------------------------- playable scenes instantiate
	Game.start_new_run()
	Game.flags["guild_joined"] = true
	var hall: Variant = (load("res://src/world/guild_hall.tscn") as PackedScene).instantiate()
	add_child(hall)
	await get_tree().process_frame
	await get_tree().physics_frame
	check(hall.player != null and is_instance_valid(hall.player), "guild hall spawns the player")
	check((hall._npcs as Dictionary).size() == 6, "guild hall seats six NPCs")
	check(hall._npcs.has("rin"), "the rival adventurer is in the hall")
	check(hall._npcs.has("vey"), "the quartermaster is in the hall")
	hall.guild.open()
	await get_tree().process_frame
	check(hall.guild.visible, "the guild panel opens inside the hall")
	hall.guild.close()
	await get_tree().process_frame
	hall.queue_free()
	await get_tree().process_frame
	Game.dungeon_id = "whispering_cave"
	var dungeon: Variant = (load("res://src/world/dungeon.tscn") as PackedScene).instantiate()
	add_child(dungeon)
	await get_tree().process_frame
	await get_tree().physics_frame
	check(dungeon.player != null and is_instance_valid(dungeon.player), "dungeon spawns the player")
	check(dungeon.layout["rows"].size() == DungeonLayout.H, "dungeon builds its layout")
	check(dungeon._miniboss != null and is_instance_valid(dungeon._miniboss),
		"dungeon spawns its miniboss")
	check((dungeon._chests as Array).size() == 6, "dungeon spawns its chests")
	check(dungeon._exit_zone != null, "dungeon has an always-available exit")
	check(dungeon.get_tree().get_nodes_in_group("enemies").size() >= 8,
		"dungeon spawns its monsters")
	check(dungeon.hud != null, "dungeon has a HUD")
	dungeon.queue_free()
	await get_tree().process_frame
	Game.dungeon_id = ""
	Game.start_new_run()
	await get_tree().process_frame


func _write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


func _test_audio() -> void:
	# ------------------------------------------------------------ mixer graph
	for bus_name: String in ["Master", "Music", "Ambience", "SFX", "Combat",
			"Footsteps", "Weather", "UI", "Cinematics"]:
		check(AudioServer.get_bus_index(bus_name) >= 0, "%s bus exists" % bus_name)
	for bus_name: String in Audio.BUS_ORDER:
		var idx := AudioServer.get_bus_index(bus_name)
		check(AudioServer.get_bus_send(idx) == "Master",
			"%s bus feeds the master bus" % bus_name)
	var master := AudioServer.get_bus_index("Master")
	var limiter: AudioEffectHardLimiter = null
	var compressor: AudioEffectCompressor = null
	for i in AudioServer.get_bus_effect_count(master):
		var effect := AudioServer.get_bus_effect(master, i)
		if effect is AudioEffectHardLimiter:
			limiter = effect as AudioEffectHardLimiter
		elif effect is AudioEffectCompressor:
			compressor = effect as AudioEffectCompressor
	check(limiter != null, "the master bus carries a hard limiter")
	if limiter != null:
		check(limiter.ceiling_db <= 0.0, "the limiter ceiling stays below full scale")
		check(limiter.pre_gain_db <= 0.0, "the limiter never adds make-up gain")
	check(compressor != null, "the master bus carries the night-mode compressor")
	if compressor != null:
		check(compressor.ratio >= 2.0, "night mode compresses rather than clips")
		check(compressor.threshold < 0.0, "night mode only touches peaks")

	var music_a := Audio.get_node("MusicA") as AudioStreamPlayer
	var amb_a := Audio.get_node("AmbienceA") as AudioStreamPlayer
	var sfx_0 := Audio.get_node("Sfx0") as AudioStreamPlayer
	var ui_0 := Audio.get_node("Ui0") as AudioStreamPlayer
	var step_0 := Audio.get_node("Step0") as AudioStreamPlayer
	check(music_a != null and music_a.bus == "Music", "music voices use the music bus")
	check(amb_a != null and amb_a.bus == "Ambience", "ambience voices use their own bus")
	check(sfx_0 != null and sfx_0.bus == "SFX", "effect voices start on the SFX bus")
	check(ui_0 != null and ui_0.bus == "UI", "interface voices use the UI bus")
	check(step_0 != null and step_0.bus == "Footsteps",
		"footstep voices have their own bus")
	check(Audio._positional.size() == 6, "the positional pool is bounded to six")
	var pos_0 := Audio.get_node("Positional0") as AudioStreamPlayer2D
	check(pos_0 != null and pos_0.bus == "Ambience",
		"positional loops feed the ambience category")
	if pos_0 != null:
		check(pos_0.max_distance > 0.0, "positional loops have a hearing distance")
		check(pos_0.attenuation > 0.0, "positional loops attenuate with distance")
	var music_count := 0
	var amb_count := 0
	for child: Node in Audio.get_children():
		var player := child as AudioStreamPlayer
		if player == null:
			continue
		if player.bus == "Music":
			music_count += 1
		elif player.bus == "Ambience":
			amb_count += 1
	check(music_count == 2, "two music voices exist for crossfading")
	check(amb_count == 2, "two ambience voices exist for crossfading")

	# ------------------------------------------------------------- voice rules
	check(Audio.bus_for_sound("ui_move") == "UI", "interface sounds route to the UI bus")
	check(Audio.bus_for_sound("hit_flesh") == "Combat", "combat sounds route to Combat")
	check(Audio.bus_for_sound("boss_roar") == "Combat", "boss cues route to Combat")
	check(Audio.bus_for_sound("thunder") == "Weather", "thunder routes to Weather")
	check(Audio.bus_for_sound("footstep_grass_0") == "Footsteps",
		"footsteps route to Footsteps")
	check(Audio.bus_for_sound("cine_lore") == "Cinematics",
		"cinematic cues can claim the Cinematics bus")
	check(Audio.bus_for_sound("heal") == "SFX", "economy and world sounds stay on SFX")
	check(Audio.SFX_MIN_GAP_MS >= 20, "effect spam is rate limited per sound")
	check(Audio.SFX_VOICE_LIMIT >= 2 and Audio.SFX_VOICE_LIMIT <= 4,
		"a single effect may not stack without limit")
	check(Audio.SFX_VOICES >= 8 and Audio.SFX_VOICES <= 12, "the effect pool is bounded")
	check(Audio.UI_VOICES >= 2 and Audio.UI_VOICES <= 6, "the interface pool is bounded")
	check(Audio.STEP_VOICES >= 2 and Audio.STEP_VOICES <= 6, "the footstep pool is bounded")
	check(Audio.POSITIONAL_VOICES >= 4 and Audio.POSITIONAL_VOICES <= 8,
		"the positional pool is bounded")
	for key: String in Audio.TRIM_DB:
		check(float(Audio.TRIM_DB[key]) < 0.0, "%s has headroom trim" % key)
	check(Audio.TRIM_DB.size() == 8, "every non-master bus is trimmed")
	check(Audio.footstep_surface() in ["grass", "dirt", "stone", "wood", "wet", "snow", "sand"],
		"the footstep surface resolves to a known material")
	check(Audio.footstep_sound("stone", 0) == "footstep_stone_0",
		"surface footsteps use their own samples")
	check(Audio.footstep_sound("unknown", 1) == "footstep_1",
		"unknown surfaces fall back to the generic set")

	# --------------------------------------------------------------- mutes
	var saved_master := Game.master_muted
	var saved_music := Game.music_muted
	var saved_combat := Game.combat_muted
	Game.master_muted = true
	Audio.apply_volumes()
	check(AudioServer.is_bus_mute(master), "master mute silences the master bus")
	Game.master_muted = saved_master
	Game.music_muted = true
	Audio.apply_volumes()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),
		"music mute silences only the music bus")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")),
		"music mute leaves the effect bus alone")
	Game.music_muted = saved_music
	Game.combat_muted = true
	Audio.apply_volumes()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Combat")),
		"combat mute silences only Combat")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")),
		"combat mute leaves world effects audible")
	Game.combat_muted = saved_combat
	Game.set_mute_all(true)
	Audio.apply_volumes()
	check(AudioServer.is_bus_mute(master) and Game.master_muted,
		"mute all is a true master mute")
	Game.set_mute_all(false)
	Audio.apply_volumes()

	# ----------------------------------------------------------- night mode
	var was_night := Game.night_mode
	Game.night_mode = true
	Audio.apply_volumes()
	if compressor != null:
		check(AudioServer.is_bus_effect_enabled(master, 0),
			"night mode enables the master compressor")
	Game.night_mode = false
	Audio.apply_volumes()
	if compressor != null:
		check(not AudioServer.is_bus_effect_enabled(master, 0),
			"normal play keeps the compressor bypassed")
	Game.night_mode = was_night

	# ------------------------------------------------------------- loop setup
	var loop := Audio._stream("res://assets/audio/amb/village.wav", true) as AudioStreamWAV
	check(loop != null, "the village ambience loads")
	if loop != null:
		check(loop.loop_mode == AudioStreamWAV.LOOP_FORWARD, "ambience loops forward")
		check(loop.format == AudioStreamWAV.FORMAT_16_BITS,
			"looped audio imports as uncompressed PCM")
		check(absi(loop.loop_end - int(loop.data.size() / 2)) <= 1,
			"the loop end is the exact frame count")
		check(loop.loop_end > 44100, "the ambience loop is longer than a second")
	var one_shot := Audio._stream("res://assets/audio/sfx/hit_flesh.wav", false) as AudioStreamWAV
	check(one_shot != null and one_shot.loop_mode == AudioStreamWAV.LOOP_DISABLED,
		"effect streams never loop")
	var missing := Audio._stream("res://assets/audio/sfx/does_not_exist.wav", false)
	check(missing == null, "missing audio assets are refused instead of crashing")
	check(not Audio.loop_positional("test", "campfire", Vector2.ZERO),
		"headless positional loops are skipped safely")
	check(Audio.positional_count() == 0, "headless runs hold no positional voices")
	var summary := Audio.audio_summary()
	check(summary.has("peaks") and summary.has("pools") and summary.has("transition"),
		"diagnostics summary exposes peaks, pools and transition state")
	check(int(summary.get("buses", 0)) >= 9, "diagnostics see the full bus graph")
	check((summary.get("peaks", {}) as Dictionary).size() == 8,
		"diagnostics meter every category bus")
	check(summary.has("driver") and summary.has("mix_rate"),
		"diagnostics report the audio driver and mix rate")

	# ------------------------------------------------------- music priority
	var saved_track := Audio.current_music()
	Audio.play_music("boss", 0.05, 2)
	Audio.play_music("village", 0.05, 0)
	check(Audio.current_music() == "boss",
		"a low-priority request cannot replace cinematic or boss music")
	Audio.play_music("village", 0.05, 3)
	check(Audio.current_music() == "village", "a higher priority request wins")
	Audio.release_music_priority()
	check(Audio._music_priority == 0, "cinematic priority is released after the scene")
	Audio.clear_scene_audio()
	check(Audio.active_voices() == 0, "scene cleanup stops effect and footstep voices")
	Audio._music_name = saved_track

	# --------------------------------------------------------- diagnostics ui
	var diag_script := load("res://src/ui/audio_diagnostics.gd") as GDScript
	check(diag_script != null, "the diagnostics overlay script loads")
	if diag_script != null:
		var diag := diag_script.new() as CanvasLayer
		check(diag != null, "the diagnostics overlay instantiates")
		if diag != null:
			add_child(diag)
			check(diag.find_children("*", "Button", true, false).size() >= 6,
				"diagnostics offer category previews")
			diag.queue_free()

	# --------------------------------------------------------- settings panel
	var menu_script := load("res://src/ui/settings_menu.gd") as GDScript
	check(menu_script != null, "the settings menu script loads")
	if menu_script != null:
		var menu := menu_script.new() as CanvasLayer
		check(menu != null, "the settings menu instantiates")
		if menu != null:
			add_child(menu)
			var sliders := menu.find_children("*", "HSlider", true, false)
			var mutes := menu.find_children("*", "CheckButton", true, false)
			check(sliders.size() >= 9, "the settings menu exposes every category volume")
			check(mutes.size() >= 11, "the settings menu exposes every mute and option")
			menu.open()
			check(menu.visible, "the settings menu opens")
			menu.visible = false
			menu.queue_free()

	# ---------------------------------------------------------- asset quality
	var file := FileAccess.open("res://assets/audio/audio_stats.json", FileAccess.READ)
	check(file != null, "the audio audit manifest is committed")
	if file != null:
		var manifest: Dictionary = JSON.parse_string(file.get_as_text())
		var files: Dictionary = manifest.get("files", {})
		check(int(manifest.get("rate", 0)) == 44100,
			"the soundtrack was regenerated at 44.1 kHz")
		check(files.size() == 68, "all 68 audio files are covered by the audit")
		for key: String in files:
			var entry: Dictionary = files[key]
			check(int(entry.get("rate", 0)) == 44100, "%s is 44.1 kHz" % key)
			check(int(entry.get("bits", 0)) == 16, "%s is 16-bit" % key)
			check(int(entry.get("clipped", 1)) == 0, "%s has no clipped samples" % key)
			check(float(entry.get("peak_db", 99.0)) <= -0.5,
				"%s stays below full scale" % key)
			if key.begins_with("amb/") or key.begins_with("music/"):
				check(float(entry.get("seam", 1.0)) < 0.002,
					"%s loops without a step" % key)
			if key.begins_with("amb/"):
				check(float(entry.get("dip_db", 99.0)) < 16.0,
					"%s has no fade-to-silence dip" % key)
	Game.reset_audio_defaults()
	Audio.apply_volumes()


func _test_phase7() -> void:
	# ------------------------------------------------------------ catalogue
	Game.start_new_run()
	var titles := ["The Man Who Fell from the Sky", "A Second Chance",
		"Life in Ashmara", "The Night of Monsters", "The Adventurers' Guild",
		"Beyond the Village", "The Mystery of the Thunder"]
	check(StoryDB.chapter_count() == 7, "the campaign has seven chapters")
	for i in titles.size():
		var chapter: Dictionary = StoryDB.CHAPTERS[i]
		check(int(chapter.get("num", 0)) == i + 1, "chapter %d is numbered %d" % [i + 1, i + 1])
		check(String(chapter.get("title", "")) == String(titles[i]),
			"chapter %d is titled %s" % [i + 1, titles[i]])
		check(String(chapter.get("subtitle", "")) != "",
			"chapter %d has a subtitle" % (i + 1))
		check(String(chapter.get("blurb", "")) != "",
			"chapter %d has a blurb" % (i + 1))
		check(String(chapter.get("objective", "")) != "",
			"chapter %d sets an objective" % (i + 1))
		var beats: Array = StoryDB.beats_for(i + 1)
		check(not beats.is_empty(), "chapter %d has cinematic beats" % (i + 1))
		for beat: Variant in beats:
			check(typeof(beat) == TYPE_DICTIONARY, "chapter %d beats are dictionaries" % (i + 1))
			if typeof(beat) == TYPE_DICTIONARY:
				check(String((beat as Dictionary).get("kind", "")) != "",
					"chapter %d beat has a kind" % (i + 1))

	check(StoryDB.POWERS.size() == 3, "three lightning powers exist")
	var power_ids := {}
	var last_power_chapter := 1
	for power: Dictionary in StoryDB.POWERS:
		var pid := String(power["id"])
		check(not power_ids.has(pid), "power id %s is unique" % pid)
		power_ids[pid] = true
		check(String(power.get("name", "")) != "", "%s has a name" % pid)
		check(String(power.get("blurb", "")) != "", "%s has a blurb" % pid)
		check(int(power.get("chapter", 0)) >= 2,
			"%s only unlocks after the opening chapter" % pid)
		check(int(power.get("chapter", 0)) > last_power_chapter,
			"%s arrives later than the previous power" % pid)
		last_power_chapter = int(power.get("chapter", 0))
		check(float(power.get("stamina", 0.0)) > 0.0, "%s costs stamina" % pid)
		check(float(power.get("cooldown", 0.0)) >= 30.0, "%s has a long cooldown" % pid)
		check(float(power.get("radius", 0.0)) > 0.0, "%s has a radius" % pid)
		check(["burst", "reveal", "dash"].has(String(power.get("kind", ""))),
			"%s has a known kind" % pid)
		check(float(power.get("damage", 0.0)) <= 40.0,
			"%s stays below weapon-tier burst damage" % pid)

	check(StoryDB.REGIONS.size() == 7, "seven regions exist")
	var playable: Array = StoryDB.playable_regions()
	check(playable.size() == 5, "five regions are playable")
	var region_ids := {}
	for rid: String in StoryDB.region_ids():
		var region := StoryDB.region(rid)
		region_ids[rid] = true
		check(String(region.get("name", "")) != "", "%s has a name" % rid)
		check(String(region.get("blurb", "")) != "", "%s has environmental storytelling" % rid)
		check(String(region.get("music", "")) != "", "%s has music" % rid)
		check(String(region.get("ambience", "")) != "", "%s has ambience" % rid)
		check(String(region.get("weather", "")) != "", "%s has weather" % rid)
		check(String(region.get("travel_point", "")) != "", "%s has a waystone" % rid)
		check(int(region.get("level", 0)) >= 1, "%s has a level band" % rid)
		for other: Variant in region.get("connections", []):
			check(StoryDB.REGIONS.has(String(other)),
				"%s connects to a real region" % rid)
		# The capital is a safe city: it has no wilderness spawns by design.
		if bool(region.get("playable", false)) and String(region.get("zone", "")) != "city":
			var monsters: Array = region.get("monsters", [])
			check(not monsters.is_empty(), "%s has monsters" % rid)
			for kind: Variant in monsters:
				check(Enemy.TYPES.has(String(kind)), "%s spawns a known monster" % rid)
			check(not region.get("resources", []).is_empty(), "%s has gatherables" % rid)
	for rid: String in StoryDB.playable_regions():
		check(region_ids.has(rid), "playable region %s is in the table" % rid)
	check(StoryDB.REGION_GATES.size() == 6, "every road has a gate")
	for rid: String in StoryDB.REGION_GATES:
		check(region_ids.has(rid), "gate %s names a real region" % rid)
		var gate: Dictionary = StoryDB.REGION_GATES[rid]
		check(int(gate.get("chapter", 0)) >= 1 and int(gate.get("chapter", 0)) <= 7,
			"gate %s asks for a real chapter" % rid)
		if gate.has("rank"):
			check(int(gate["rank"]) < QuestDB.RANK_ORDER.size(),
				"gate %s asks for a real rank" % rid)

	check(StoryDB.LORE.size() >= 10, "the world holds a shelf of lore")
	var lore_ids := {}
	for entry: Dictionary in StoryDB.LORE:
		var lid := String(entry["id"])
		check(not lore_ids.has(lid), "lore id %s is unique" % lid)
		lore_ids[lid] = true
		check(String(entry.get("title", "")) != "", "%s has a title" % lid)
		check(String(entry.get("text", "")) != "", "%s has readable text" % lid)
		check(region_ids.has(String(entry.get("region", ""))), "%s sits in a region" % lid)
		check(["book", "journal", "inscription"].has(String(entry.get("kind", ""))),
			"%s has a known kind" % lid)
		check(int(entry.get("pages", 0)) >= 1, "%s has a page" % lid)
	check(StoryDB.inscription_count() == 3, "three storm inscriptions exist")
	for lid: String in StoryDB.inscription_ids():
		check(lore_ids.has(lid), "inscription %s is a lore entry" % lid)

	check(StoryDB.FESTIVALS.size() == 4, "four seasonal festivals exist")
	var fest_ids := {}
	for fest: Dictionary in StoryDB.FESTIVALS:
		var fid := String(fest["id"])
		check(not fest_ids.has(fid), "festival id %s is unique" % fid)
		fest_ids[fid] = true
		check(["spring", "summer", "autumn", "winter"].has(String(fest.get("season", ""))),
			"%s sits in a real season" % fid)
		check(int(fest.get("day", 0)) >= 1 and int(fest.get("day", 0)) <= 7,
			"%s has a valid day" % fid)
		check(String(fest.get("bonus", "")) != "", "%s pays a bonus" % fid)
		check(String(fest.get("blurb", "")) != "", "%s has a description" % fid)

	check(StoryDB.PEOPLE.size() >= 6, "at least six villagers have profiles")
	for pid: String in StoryDB.person_ids():
		var person := StoryDB.person(pid)
		check(String(person.get("name", "")) != "", "%s has a name" % pid)
		check(String(person.get("role", "")) != "", "%s has a role" % pid)
		check(String(person.get("gift_line", "")) != "", "%s reacts to gifts" % pid)
		var likes: Array = StoryDB.likes(pid)
		check(not likes.is_empty(), "%s likes something" % pid)
		for item: Variant in likes:
			check(ItemDB.ITEMS.has(String(item)), "%s likes a real item" % pid)
		for level_name: String in StoryDB.RELATIONSHIP_NAMES:
			check(not StoryDB.lines_for(pid, level_name).is_empty(),
				"%s speaks as a %s" % [pid, level_name])
	check(bool(StoryDB.person("talukdar").get("mentor", false)),
		"Talukdar is flagged as the mentor")
	check(StoryDB.discount_for_level(3) < StoryDB.discount_for_level(1),
		"friendship lowers the market price")

	# ------------------------------------------------------------- chapters
	Game.start_new_run()
	check(Game.chapter == 1, "a new run starts in chapter one")
	check(not Game.start_chapter(1), "the campaign never re-enters chapter one")
	var coins_before := Game.coins
	var xp_before := Game.xp
	check(Game.start_chapter(3), "the campaign advances forward")
	check(Game.chapter == 3, "the campaign remembers chapter three")
	check(Game.chapters_seen.has(3), "seen chapters are recorded")
	var reward_coins := Game.coins - coins_before
	var reward_xp := Game.xp - xp_before
	check(reward_coins > 0, "a chapter pays coins once")
	check(reward_xp > 0, "a chapter pays experience once")
	check(not Game.start_chapter(3), "a chapter cannot be claimed twice")
	check(not Game.start_chapter(2), "the campaign never goes backwards")
	check(Game.coins - coins_before == reward_coins, "chapter rewards never duplicate")
	check(Game.objective == Game.chapter_objective(), "the objective follows the chapter")

	# --------------------------------------------------------------- powers
	Game.start_new_run()
	check(Game.abilities.is_empty(), "no powers are available in the prologue")
	var locked := Game.use_power("spark", 100.0)
	check(not bool(locked.get("ok", true)), "a locked power refuses to cast")
	check(String(locked.get("reason", "")) == "locked", "the refusal says it is locked")
	Game.start_chapter(2)
	check(Game.power_unlocked("spark"), "chapter two unlocks Static Spark")
	check(not Game.power_unlocked("surge"), "later powers stay locked")
	var cast := Game.use_power("spark", 100.0)
	check(bool(cast.get("ok", false)), "a ready power casts")
	check(String(cast.get("kind", "")) == "burst", "the cast reports its kind")
	check(float(cast.get("damage", 0.0)) >= 12.0, "the cast reports damage")
	check(float(cast.get("cost", 0.0)) > 0.0, "the cast reports its stamina cost")
	var cooled := Game.use_power("spark", 100.0)
	check(String(cooled.get("reason", "")) == "cooldown", "the power has a cooldown")
	check(int(cooled.get("left", 0)) > 0, "the cooldown counts in game minutes")
	Game.time_of_day += float(cooled.get("left", 0)) + 1.0
	check(not Game.power_cooling("spark"), "the cooldown expires with time")
	var poor := Game.use_power("spark", 1.0)
	check(String(poor.get("reason", "")) == "stamina", "a power needs stamina")
	Game.start_chapter(6)
	check(Game.power_unlocked("sight"), "chapter four unlocks Storm Sight")
	check(Game.power_unlocked("surge"), "chapter six unlocks Thunder Step")
	check(float(Game.power_info("spark").get("damage", 0.0)) < 20.0,
		"a power never out-scales a good weapon")

	# -------------------------------------------------------------- regions
	Game.start_new_run()
	check(Game.region_known("ashmara"), "Ashmara starts on the map")
	check(not Game.region_gate_open("mistwood"), "the far roads start closed")
	check(Game.region_gate_reason("mistwood").contains("Chapter"),
		"a closed road explains itself")
	check(not Game.fast_travel("mistwood"), "fast travel needs a gate")
	Game.start_chapter(6)
	check(Game.region_gate_open("mistwood"), "chapter six opens the roads")
	check(not Game.fast_travel("mistwood"), "fast travel needs discovery")
	check(Game.discover_region("mistwood"), "a region can be discovered")
	check(not Game.discover_region("mistwood"), "discovery pays once")
	check(Game.region_known("mistwood"), "the map keeps discoveries")
	check(Game.travel_point_unlocked("mistwood_causeway"),
		"discovery reveals the waystone")
	check(not Game.fast_travel("stormhold"), "the capital also asks for a rank")
	check(Game.fast_travel("mistwood"), "a known waystone allows travel")
	check(Game.pending_region == "mistwood", "travel sets the destination")
	check(Game.take_pending_region() == "mistwood", "the destination is consumed")
	check(Game.pending_region == "", "the destination is cleared")
	check(not Game.fast_travel("nowhere"), "unknown regions cannot be travelled to")

	# ----------------------------------------------------------------- lore
	Game.start_new_run()
	check(Game.inscriptions_read() == 0, "no inscriptions are read yet")
	check(Game.discover_lore("lore_mistwood_inscription"), "an inscription can be read")
	check(not Game.discover_lore("lore_mistwood_inscription"),
		"reading twice does not double-pay")
	check(Game.inscriptions_read() == 1, "the inscription is counted")
	check(Game.discover_lore("lore_ashmara"), "a village book can be read")
	check(Game.inscriptions_read() == 1, "books are not inscriptions")
	check(not Game.discover_lore("lore_missing"), "unknown lore is refused")
	check(Game.lore_count() == 2, "the journal counts every entry")

	# -------------------------------------------------------- relationships
	Game.start_new_run()
	check(Game.relationship_name("talukdar") == "Stranger",
		"everyone starts as a stranger")
	check(Game.greet("talukdar"), "the first conversation counts")
	check(not Game.greet("talukdar"), "a person is greeted once a day")
	check(Game.relationship_points("talukdar") == 2, "greeting builds friendship")
	Game.day += 1
	check(Game.greet("talukdar"), "the next day counts again")
	check(Game.relationship_points("talukdar") == 4, "friendship accumulates")
	Game.add_item("crop_rice", 2)
	var gifts_before := Game.relationship_points("talukdar")
	check(Game.gift("talukdar", "crop_rice"), "a liked gift is accepted")
	check(Game.item_count("crop_rice") == 1, "a gift leaves the satchel")
	check(Game.gift("talukdar", "crop_rice"), "the last item can be given too")
	check(not Game.gift("talukdar", "crop_rice"), "an empty stack cannot be gifted")
	check(Game.relationship_points("talukdar") - gifts_before == 32,
		"a liked gift counts double")
	Game.add_item("stone", 1)
	var plain_before := Game.relationship_points("talukdar")
	Game.gift("talukdar", "stone")
	check(Game.relationship_points("talukdar") - plain_before == 8,
		"a plain gift counts once")
	Game.add_affection("talukdar", 500)
	check(Game.relationship_points("talukdar") == 100, "friendship caps at 100")
	check(Game.relationship_name("talukdar") == "Confidant", "the cap is a confidant")
	var mentor_at_cap := Game.mentor_bonus()
	Game.start_new_run()
	check(Game.mentor_bonus() < mentor_at_cap, "the mentor bonus grows with trust")
	var level_at := [0, 20, 50, 90]
	for i in level_at.size():
		check(StoryDB.relationship_level(int(level_at[i])) == i,
			"%d points is relationship level %d" % [int(level_at[i]), i])
	check(StoryDB.relationship_level(19) == 0, "trust needs the threshold")
	Game.add_affection("rafi", 90)
	check(is_equal_approx(Game.shop_discount(), 0.9), "a confidant shops at 90%")

	# ------------------------------------------------------------- festivals
	check(String(StoryDB.festival_for("spring", 3).get("id", "")) == "thunder_vigil",
		"the spring vigil is on day three")
	check(StoryDB.festival_for("spring", 4).is_empty(), "ordinary days have no festival")
	check(String(Game.festival_today().get("id", "")) == String(
		StoryDB.festival_for(Game.season(), Game.season_day()).get("id", "")),
		"the HUD festival matches the calendar")
	Game.day = 3
	check(Game.festival_name() == "The Thunder Vigil",
		"the vigil falls on the third day of spring")
	Game.guild_xp = 0
	Game.add_guild_xp(10)
	check(Game.guild_xp == 13, "the vigil lifts renown by a quarter")
	Game.day = 20
	check(Game.festival_name() == "The Harvest Bell",
		"the harvest bell falls on autumn day four")
	Game.add_item("crop_rice", 1)
	var base_sell := VillageMarket.sell_price(Game.market, "crop_rice")
	check(Game.market_price_sell("crop_rice") == int(round(float(base_sell) * 1.25)),
		"the harvest bell lifts crop prices")
	Game.day = 25
	check(Game.festival_name() == "First Snow", "first snow opens winter")
	Game.add_item("stone", 1)
	var before_snow := Game.relationship_points("talukdar")
	Game.gift("talukdar", "stone")
	check(Game.relationship_points("talukdar") - before_snow == 18,
		"first snow warms a plain gift")

	# ------------------------------------------------------------ save/load
	Game.start_new_run()
	Game.start_chapter(4)
	Game.discover_region("mistwood")
	Game.discover_lore("lore_frostveil")
	Game.add_affection("rahima", 55)
	Game.use_power("spark", 100.0)
	var payload := Game.get_save_data()
	Game.start_new_run()
	Game.apply_save_data(payload)
	check(Game.chapter == 4, "saves keep the chapter")
	check(Game.chapters_seen.has(4), "saves keep seen chapters")
	check(Game.region_known("mistwood"), "saves keep discovered regions")
	check(Game.lore_known("lore_frostveil"), "saves keep lore")
	check(Game.relationship_points("rahima") == 55, "saves keep friendships")
	check(Game.power_unlocked("spark"), "saves keep unlocked powers")
	check(Game.powers_used >= 1, "saves keep power usage")
	var broken := payload.duplicate(true)
	broken["chapter"] = 999
	broken["abilities"] = "spark"
	broken["relationships"] = 5
	broken["lore_found"] = ["nonsense", 7]
	broken["discovered_regions"] = ["nowhere"]
	broken["current_region"] = 12
	broken["current_power"] = "thunder"
	Game.apply_save_data(broken)
	check(Game.chapter == 7, "a broken chapter clamps to the campaign end")
	check(Game.abilities.is_empty(), "a broken power list is dropped")
	check(Game.relationship_points("rahima") == 0, "broken relationships drop their points")
	check(Game.relationship_level("rahima") == 0, "broken relationships reset to stranger")
	check(Game.lore_found.is_empty(), "unknown lore ids are dropped")
	check(Game.region_known("ashmara"), "Ashara is always on the map")
	check(Game.current_region == "ashmara", "a broken region falls back home")
	check(Game.current_power == "", "a broken current power is cleared")

	# ------------------------------------------------------------- cutscene
	var host := Node2D.new()
	add_child(host)
	var actor := preload("res://src/actors/player.tscn").instantiate() as Player
	host.add_child(actor)
	var cutscene := Cutscene.new()
	host.add_child(cutscene)
	await cutscene.play([{"kind": "banner", "text": "TEST", "sub": "banner"},
		{"kind": "wait", "time": 0.02}], {"player": actor})
	check(not cutscene.is_playing(), "a cutscene finishes on its own")
	check(actor.controllable, "a finished cutscene returns control")
	cutscene.play([{"kind": "wait", "time": 5.0}], {"player": actor})
	await get_tree().process_frame
	check(not actor.controllable, "a running cutscene locks control")
	cutscene.skip()
	for i in 8:
		await get_tree().process_frame
	check(not cutscene.is_playing(), "skipping ends the cutscene")
	check(actor.controllable, "skipping returns control")
	check(not cutscene.visible, "a skipped cutscene hides its overlay")
	host.queue_free()
	await get_tree().process_frame


## Phase 7.2: the opening must be a real escort, not an objective pointing at
## a farmer who never moves. This drives the actual intro dialogue and then
## walks the player to the village with movement input.
func _test_phase72() -> void:
	Game.start_new_run()
	Game.flags["prologue_done"] = true
	SaveManager.loaded_position = Vector2.ZERO
	var world: Variant = (load("res://src/world/world.tscn") as PackedScene).instantiate()
	add_child(world)
	for i in 4:
		await get_tree().process_frame
	check(world._guide != null and is_instance_valid(world._guide),
		"Talukdar spawns as an escort guide")
	check(world._guide.route.size() >= 10, "the escort carries the full road route")
	check(not (world._guide.checkpoints as Array).is_empty(),
		"the escort has checkpoints")
	check(world.builder.is_reserved(69, 45), "the awakening clearing is reserved")
	check(world.builder.is_reserved(60, 40), "the escort road is reserved")
	check(world.builder.is_reserved(47, 33), "the village approach is reserved")
	var blocked_route := 0
	var blocked_list := ""
	for point: Vector2 in world._guide.route:
		var tx := int(point.x / WorldBuilder.TILE)
		var ty := int(point.y / WorldBuilder.TILE)
		if world.builder.is_blocked(tx, ty):
			blocked_route += 1
			blocked_list += "(%d,%d) " % [tx, ty]
	check(blocked_route == 0, "every escort waypoint is walkable (%d blocked: %s)"
		% [blocked_route, blocked_list])
	check(world.builder.is_reserved(73, 47), "the old goblin spawn is inside the reserved corridor")

	# Real dialogue, advanced one line at a time.
	for i in 400:
		await get_tree().process_frame
		if world.dialogue._active:
			world.dialogue.advanced.emit()
		if bool(Game.flags.get("intro_done", false)) and world._guide.started:
			break
	check(bool(Game.flags.get("intro_done", false)), "the forest intro completes")
	check(world._guide.started, "Talukdar begins walking after the dialogue")
	check(world.player.controllable, "control returns before the escort starts")
	check(Game.objective.contains("Talukdar"), "the objective names Talukdar")
	var near: float = world.player.global_position.distance_to(world._guide.global_position)
	check(near < 220.0, "Talukdar is beside the player at the awakening (%.0f px)" % near)
	check(not world.builder.is_blocked(int(world._guide.global_position.x / 32.0),
			int(world._guide.global_position.y / 32.0)),
		"Talukdar does not stand inside scenery")

	# The safety corridor: nearby monsters watch but do not hunt.
	var passive := 0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e != null and e.passive:
			passive += 1
	check(passive >= 1, "monsters near the opening are passive during the escort")
	var guard: Enemy = null
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e != null and e.passive:
			guard = e
			break
	if guard != null:
		var hp_before: float = world.player.health
		guard.global_position = world.player.global_position + Vector2(26, 0)
		guard.state = Enemy.State.IDLE
		for i in 30:
			await get_tree().physics_frame
		check(guard.state != Enemy.State.CHASE, "a passive monster does not chase the player")
		check(is_equal_approx(world.player.health, hp_before),
			"a passive monster cannot damage the player")
		# Talking also protects the player from an already-aggro monster.
		guard.passive = false
		guard.state = Enemy.State.CHASE
		world.player.controllable = false
		guard.global_position = world.player.global_position + Vector2(24, 0)
		guard._cooldown = 0.0
		for i in 40:
			await get_tree().physics_frame
		check(is_equal_approx(world.player.health, hp_before),
			"monsters cannot attack during dialogue or a menu lock")
		world.player.controllable = true
		guard.passive = true
		guard.state = Enemy.State.IDLE

	# Real movement input: follow the guide to the village.
	Engine.time_scale = 3.0
	var frames := 0
	while frames < 1400 and not bool(Game.flags.get("village_reached", false)):
		if world.player.controllable and is_instance_valid(world._guide):
			_drive_player(world.player, world._guide.global_position + Vector2(0, 22))
		await get_tree().physics_frame
		frames += 1
	_release_move_input()
	Engine.time_scale = 1.0
	check(bool(Game.flags.get("village_reached", false)),
		"input-driven following reaches Ashmara (%d frames)" % frames)
	# The arrival scene runs its own dialogue and chapter card; advance both.
	for i in 900:
		await get_tree().process_frame
		if world.dialogue._active:
			world.dialogue.advanced.emit()
		if world.cutscene.is_playing():
			world.cutscene.skip()
		if bool(Game.flags.get("tools_given", false)) and not world.dialogue._active:
			break
	check(Game.item_count("hoe") == 1 and Game.item_count("axe") == 1,
		"the village hands over the starter tools")
	check(int(Game.flags.get("tutorial_step", 0)) >= 1, "the farming tutorial starts on arrival")
	check(Game.chapter >= 2, "arrival advances to chapter two")

	world.queue_free()
	await get_tree().process_frame

	# Loading an introductory save: the guide is rebuilt on the road, not lost.
	Game.flags["village_reached"] = false
	Game.flags["intro_done"] = true
	SaveManager.loaded_position = Vector2(60 * 32, 40 * 32)
	var reloaded: Variant = (load("res://src/world/world.tscn") as PackedScene).instantiate()
	add_child(reloaded)
	for i in 4:
		await get_tree().process_frame
	check(reloaded._guide != null and reloaded._guide.started,
		"a save loaded mid-escort restores the guide")
	check(reloaded._guide.global_position.distance_to(reloaded.player.global_position) < 520.0,
		"the restored guide appears near the player")
	check(not bool(Game.flags.get("village_reached", false)),
		"a resumed escort does not skip the village arrival")

	# Movement-lock recovery: nothing owns control, so the run cannot stay frozen.
	reloaded.player.controllable = false
	Engine.time_scale = 4.0
	for i in 90:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	check(reloaded.player.controllable, "a stray movement lock heals itself (grace %.2f intro %s dlg %s panel %s)"
		% [reloaded._control_grace, str(reloaded._intro_running),
			str(reloaded._dialogue_open()), str(reloaded._any_panel_open())])
	reloaded.queue_free()
	await get_tree().process_frame
	check(Engine.time_scale == 1.0, "time scale is restored after the playthrough")


## Phase 8: accessibility settings, the read-only diagnostics overlay and the
## mentor's contextual lines.
func _test_phase8() -> void:
	var path := "user://test_phase8_settings.cfg"
	Game.reduce_shake = true
	Game.reduce_flashes = true
	Game.save_settings(path)
	Game.reduce_shake = false
	Game.reduce_flashes = false
	Game.load_settings(path)
	check(Game.reduce_shake, "reduce-shake setting persists")
	check(Game.reduce_flashes, "reduce-flashes setting persists")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	var cam := ShakeCamera.new()
	add_child(cam)
	Game.reduce_shake = true
	cam.shake(10.0, 0.3)
	check(cam._strength <= 4.0, "reduced shake scales trauma (%.1f)" % cam._strength)
	Game.reduce_shake = false
	cam.shake(10.0, 0.3)
	check(cam._strength >= 9.0, "normal shake keeps its strength (%.1f)" % cam._strength)
	cam.queue_free()
	await get_tree().process_frame

	Game.start_new_run()
	Game.flags["intro_done"] = true
	Game.flags["village_reached"] = true
	Game.flags["tools_given"] = true
	Game.flags["tutorial_step"] = 4
	SaveManager.loaded_position = Vector2.ZERO
	var world: Variant = (load("res://src/world/world.tscn") as PackedScene).instantiate()
	add_child(world)
	for i in 4:
		await get_tree().process_frame
	check(world.diagnostics != null, "diagnostics exist in a debug build")
	check(not world.diagnostics.visible, "diagnostics start hidden")
	world.diagnostics.toggle()
	await get_tree().process_frame
	world.diagnostics._refresh()
	check(world.diagnostics.visible, "F11 toggle shows the diagnostics")
	var text: String = world.diagnostics._label.text
	check(text.contains("ESCORT"), "diagnostics report escort state")
	check(text.contains("TUTOR"), "diagnostics report tutorial state")
	check(text.contains("LOCKS"), "diagnostics report movement locks")
	check(not text.contains("cheat") and not text.contains("give"),
		"diagnostics are read-only")
	world.diagnostics.toggle()

	Game.time_of_day = 10.0 * 60.0
	Game.weather = "clear"
	var day_lines: Array = world._talukdar_lines()
	Game.time_of_day = 23.0 * 60.0
	var night_lines: Array = world._talukdar_lines()
	Game.weather = "rain"
	Game.time_of_day = 10.0 * 60.0
	var rain_lines: Array = world._talukdar_lines()
	check(str(day_lines) != str(night_lines), "mentor lines react to the hour")
	check(str(day_lines) != str(rain_lines), "mentor lines react to the weather")
	Game.flags["raid_done"] = true
	Game.guild_rank = 1
	var after_raid: Array = world._talukdar_lines()
	check(str(after_raid) != str(day_lines), "mentor lines change after the raid")
	check(after_raid.size() >= 2, "the mentor still has a conversation after the raid")

	check(world._villagers.size() == 1, "one ordinary villager wanders the plaza")
	check(not (world._villagers[0].schedule as Array).is_empty(),
		"the wandering villager carries a routine")
	check(Audio.has_method("play_sfx_at"), "positional one-shot audio API exists")
	check(InputMap.has_action("interact") and InputMap.action_get_events("interact").any(
		func(ev: InputEvent) -> bool: return ev is InputEventJoypadButton),
		"controller buttons are bound to gameplay actions")
	var npc_probe := Npc.new()
	check(npc_probe.has_method("tick_schedule"), "NPC routines remain schedulable")
	npc_probe.queue_free()
	await get_tree().process_frame
	world.queue_free()
	await get_tree().process_frame
	check(Engine.time_scale == 1.0, "time scale is restored after Phase 8 checks")


func _drive_player(player: Player, target: Vector2) -> void:
	var d := target - player.global_position
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	if d.x > 8.0:
		Input.action_press("move_right")
	elif d.x < -8.0:
		Input.action_press("move_left")
	if d.y > 8.0:
		Input.action_press("move_down")
	elif d.y < -8.0:
		Input.action_press("move_up")


func _release_move_input() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)


func _test_world() -> void:
	Game.start_new_run()
	Game.flags["intro_done"] = true
	SaveManager.loaded_position = Vector2.ZERO
	var world: Variant = (load("res://src/world/world.tscn") as PackedScene).instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame

	check(world.builder.plots.size() == 28,
		"farm field builds 28 plots (got %d)" % world.builder.plots.size())
	var free_plots := 0
	for plot: FarmPlot in world.builder.plots:
		if plot.expansion == 0:
			free_plots += 1
	check(free_plots == 14, "fourteen starting plots are free")
	check(world.player != null and is_instance_valid(world.player), "player spawns in the world")
	check(world.hud != null, "HUD is created")
	check(world.dialogue != null, "dialogue system is created")
	check(world.get_tree().get_nodes_in_group("enemies").size() >= 8,
		"monsters populate the forest")
	check(world.builder.anchors.has("guild"), "guild hall anchor exists")
	check(world.builder.anchors.has("market"), "market anchor exists")
	check(world._npcs.has("lina"), "guild receptionist spawns")
	for anchor: String in ["cave_mouth", "ruin_arch", "barrow_gate", "shrine",
			"pond_reeds"]:
		check(world.builder.anchors.has(anchor), "%s expedition anchor exists" % anchor)
	check(world._adventurers.size() == 3, "three guild adventurers roam the village")
	check(world._npcs.has("rin"), "the rival adventurer spawns in the world")
	check(not (world._adventurers[0].schedule as Array).is_empty(),
		"world adventurers carry schedules")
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
	world.home.open()
	await get_tree().process_frame
	check(world.home.visible, "home panel opens")
	world.home.close()
	world.craft.station = "kitchen"
	world.craft.open()
	await get_tree().process_frame
	check(world.craft.visible and world.craft.station == "kitchen",
		"craft panel opens at the kitchen")
	world.craft.close()
	check(world.get_tree().get_nodes_in_group("fishing").size() == 4,
		"four fishing spots line the pond")
	check(world.get_tree().get_nodes_in_group("animal_pen").size() == 2,
		"coop and barn pens spawn")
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
