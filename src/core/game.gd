extends Node
## Global run state, player progression, economy, calendar and settings.
## UI and world systems read from here; it survives scene changes.

signal inventory_changed
signal coins_changed
signal xp_changed
signal level_gained(level: int)
signal day_changed(day: int)
signal notified(text: String)
signal objective_changed(text: String)
signal settings_changed
signal attributes_changed

const SETTINGS_PATH := "user://settings.cfg"
const DEFAULT_MUSIC_VOLUME := 0.35
const DEFAULT_SFX_VOLUME := 0.5
const XP_STEP := 45

## Five attributes, one skill point per level. They are deliberately modest
## multipliers so a level 1 Ashraful is still fragile.
const ATTRIBUTES := ["strength", "agility", "vitality", "endurance", "intelligence"]
const ATTRIBUTE_NAMES := {
	"strength": "Strength", "agility": "Agility", "vitality": "Vitality",
	"endurance": "Endurance", "intelligence": "Intelligence",
}

const RANKS := [
	{"name": "F", "xp": 0},
	{"name": "E", "xp": 150},
	{"name": "D", "xp": 400},
	{"name": "C", "xp": 800},
	{"name": "B", "xp": 1400},
	{"name": "A", "xp": 2200},
	{"name": "S", "xp": 3200},
]

const SKILLS := {
	2: "Power Strike",
	3: "Nimble Step",
	4: "Green Thumb",
	5: "Thunder Fist",
}

var music_volume: float = DEFAULT_MUSIC_VOLUME
var sfx_volume: float = DEFAULT_SFX_VOLUME
var fullscreen: bool = false

var run_active: bool = false

# --- wallet and inventory
var coins: int = 0
var inventory: Dictionary = {}

# --- player
var player_health: float = 100.0
var player_max_health: float = 100.0
var player_stamina: float = 100.0
var level: int = 1
var xp: int = 0
var attack_bonus: float = 0.0
var skills: Array[String] = []
var attributes := {"strength": 3, "agility": 3, "vitality": 3, "endurance": 3, "intelligence": 3}
var skill_points: int = 0

# --- world progression
var day: int = 1
var time_of_day: float = 7.0 * 60.0
var day_length: float = 180.0
var weather: String = "clear"
var checkpoint: Vector2 = Vector2(69 * 32, 45 * 32)
var objective: String = ""
var flags: Dictionary = {}
var farm: Dictionary = {}
var killed: Dictionary = {}
var deaths: int = 0
var equipment: Dictionary = {"weapon": "", "armor": ""}

# --- guild
var guild_xp: int = 0
var commissions: Array = []
var active_commission_id: String = ""
var contract: Dictionary = {}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_install_input()
	load_settings()
	call_deferred("_apply_settings")
	if DisplayServer.get_name() != "headless":
		get_tree().auto_accept_quit = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Router.quit_game()


func _process(delta: float) -> void:
	if not run_active:
		return
	if get_tree().paused:
		return
	time_of_day += delta * (1440.0 / day_length)
	while time_of_day >= 1440.0:
		time_of_day -= 1440.0
		_advance_day()


# ------------------------------------------------------------------ setup
func _install_input() -> void:
	var actions := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"sprint": [KEY_SHIFT],
		"light_attack": [KEY_J],
		"heavy_attack": [KEY_K],
		"dodge": [KEY_SPACE],
		"block": [KEY_L],
		"interact": [KEY_E],
		"pause": [KEY_ESCAPE],
		"inventory": [KEY_I, KEY_TAB],
		"quick_save": [KEY_F5],
		"quick_load": [KEY_F9],
		"debug_event": [KEY_F8],
	}
	for action: String in actions:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: int in actions[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


func start_new_run() -> void:
	run_active = true
	# A new run must not inherit a position hint from a previously loaded save.
	SaveManager.loaded_position = Vector2.ZERO
	coins = 0
	inventory = {}
	player_max_health = 100.0
	player_health = 100.0
	player_stamina = 100.0
	level = 1
	xp = 0
	attack_bonus = 0.0
	skills = []
	attributes = {"strength": 3, "agility": 3, "vitality": 3, "endurance": 3, "intelligence": 3}
	skill_points = 0
	day = 1
	time_of_day = 7.0 * 60.0
	weather = "clear"
	checkpoint = Vector2(69 * 32, 45 * 32)
	objective = "Wake up. Someone is calling your name."
	flags = {
		"intro_done": false,
		"met_farmer": false,
		"village_reached": false,
		"tools_given": false,
		"raid_done": false,
		"guild_joined": false,
		"boss_defeated": false,
		"harvests": 0,
	}
	farm = {}
	killed = {}
	deaths = 0
	equipment = {"weapon": "", "armor": ""}
	guild_xp = 0
	active_commission_id = ""
	commissions = []
	contract = {}
	_refresh_contract()
	inventory_changed.emit()
	coins_changed.emit()
	xp_changed.emit()


func continue_run() -> void:
	run_active = true


# ------------------------------------------------------------- inventory
func add_item(id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	inventory[id] = int(inventory.get(id, 0)) + amount
	inventory_changed.emit()


func remove_item(id: String, amount: int = 1) -> bool:
	var have := int(inventory.get(id, 0))
	if have < amount:
		return false
	inventory[id] = have - amount
	if int(inventory[id]) <= 0:
		inventory.erase(id)
	inventory_changed.emit()
	return true


func item_count(id: String) -> int:
	return int(inventory.get(id, 0))


func add_coins(amount: int) -> void:
	coins = max(0, coins + amount)
	coins_changed.emit()


func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	coins_changed.emit()
	return true


# ------------------------------------------------------------ progression
func xp_needed() -> int:
	return XP_STEP + (level - 1) * 35


func add_xp(amount: int) -> void:
	# Intelligence is a small, readable experience multiplier rather than a
	# hidden stat: +4% per point above the starting three.
	var gained := int(round(amount * (1.0 + maxi(0, intelligence() - 3) * 0.04)))
	xp += maxi(1, gained)
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		skill_points += 1
		player_max_health += 6.0
		player_health = player_max_health
		attack_bonus += 1.0
		if SKILLS.has(level):
			skills.append(SKILLS[level])
			notify("New skill: %s" % SKILLS[level])
		level_gained.emit(level)
		notify("Level %d reached! Skill point available." % level)
	attributes_changed.emit()
	xp_changed.emit()


# ---------------------------------------------------------------- attributes
func attribute(name: String) -> int:
	return int(attributes.get(name, 3))


func intelligence() -> int:
	return attribute("intelligence")


func stamina_max() -> float:
	return 80.0 + attribute("endurance") * 8.0


func move_speed_scale() -> float:
	return 1.0 + maxi(0, attribute("agility") - 3) * 0.022


func crit_chance() -> float:
	var base := 0.03 + maxi(0, attribute("agility") - 3) * 0.012
	return clampf(base + weapon_style().get("crit", 0.0), 0.0, 0.6)


func crit_multiplier() -> float:
	return 1.55 + maxi(0, attribute("strength") - 3) * 0.04


func spend_skill_point(name: String) -> bool:
	if skill_points <= 0 or not ATTRIBUTES.has(name):
		return false
	skill_points -= 1
	attributes[name] = attribute(name) + 1
	if name == "vitality":
		player_max_health += 5.0
		player_health = minf(player_max_health, player_health + 5.0)
	if name == "endurance":
		player_stamina = stamina_max()
	attributes_changed.emit()
	xp_changed.emit()
	notify("%s increased to %d." % [ATTRIBUTE_NAMES.get(name, name), attribute(name)])
	return true


func attack_damage() -> float:
	return 7.0 + attribute("strength") * 0.9 + attack_bonus + level * 0.7


func weapon_style() -> Dictionary:
	var id := String(equipment.get("weapon", ""))
	if id == "" or item_count(id) <= 0:
		return ItemDB.style_for("fist")
	return ItemDB.style_for(String(ItemDB.get_item(id).get("style", "sword")))


func has_skill(skill_name: String) -> bool:
	return skills.has(skill_name)


func rank_name() -> String:
	var r: String = "F"
	for entry: Dictionary in RANKS:
		if guild_xp >= int(entry["xp"]):
			r = String(entry["name"])
	return r


func rank_index() -> int:
	var idx := 0
	for i in RANKS.size():
		if guild_xp >= int(RANKS[i]["xp"]):
			idx = i
	return idx


func next_rank_xp() -> int:
	var idx := rank_index()
	if idx + 1 >= RANKS.size():
		return int(RANKS[idx]["xp"])
	return int(RANKS[idx + 1]["xp"])


func add_guild_xp(amount: int) -> void:
	var before := rank_index()
	guild_xp += amount
	if rank_index() > before:
		notify("Guild rank up: %s" % rank_name())
		add_xp(20)


# --------------------------------------------------------------- equipment
func equip_item(id: String) -> bool:
	var item := ItemDB.get_item(id)
	var slot := String(item.get("slot", ""))
	if slot == "" or item_count(id) <= 0:
		return false
	equipment[slot] = id
	notify("Equipped %s" % ItemDB.display_name(id))
	return true


func unequip_slot(slot: String) -> void:
	equipment[slot] = ""


func weapon_bonus() -> float:
	var id := String(equipment.get("weapon", ""))
	if id == "" or item_count(id) <= 0:
		return 0.0
	return float(ItemDB.get_item(id).get("attack", 0.0))


func defense() -> float:
	var id := String(equipment.get("armor", ""))
	if id == "" or item_count(id) <= 0:
		return 0.0
	return float(ItemDB.get_item(id).get("defense", 0.0))


# ------------------------------------------------------------ farm upgrades
func buy_irrigation() -> bool:
	if bool(flags.get("irrigation", false)) or coins < 300:
		return false
	if not spend_coins(300):
		return false
	flags["irrigation"] = true
	notify("Irrigation bought: crops water themselves and grow faster.")
	return true


func has_irrigation() -> bool:
	return bool(flags.get("irrigation", false))


# ---------------------------------------------------------------- calendar
func _advance_day() -> void:
	day += 1
	_refresh_contract()
	if flags.get("guild_joined", false):
		_refresh_commissions()
	day_changed.emit(day)
	notify("Day %d" % day)


func clock_text() -> String:
	var minutes := int(time_of_day)
	# Whole hours are intentional here; the minute remainder is shown separately.
	var h := floori(minutes / 60.0)
	var m := minutes % 60
	return "%02d:%02d" % [h, m]


func is_night() -> bool:
	return time_of_day < 6.0 * 60.0 or time_of_day >= 19.0 * 60.0


# ------------------------------------------------------------------ guild
func register_kill(kind: String) -> void:
	killed[kind] = int(killed.get(kind, 0)) + 1
	for c: Dictionary in commissions:
		if String(c.get("type", "hunt")) != "hunt":
			continue
		if String(c.get("id", "")) == active_commission_id and String(c.get("kind", "")) == kind:
			c["killed"] = int(c.get("killed", 0)) + 1
			if int(c["killed"]) >= int(c["target"]):
				notify("Commission ready to turn in at the guild.")


func _refresh_commissions() -> void:
	# An accepted commission must survive the daily board refresh. Wiping the
	# list at midnight used to orphan the active id, which left the contract
	# unresolvable and blocked every later commission.
	var carried := active_commission()
	commissions = []
	var offers := [
		{"type": "hunt", "kind": "goblin", "target": 3, "coins": 70, "gxp": 60,
		 "xp": 25, "title": "Goblin Trouble in the East Wood"},
		{"type": "hunt", "kind": "slime", "target": 4, "coins": 55, "gxp": 50,
		 "xp": 20, "title": "Slimes in the Rice Paddies"},
		{"type": "hunt", "kind": "ogre", "target": 1, "coins": 120, "gxp": 110,
		 "xp": 45, "title": "An Ogre Blocks the Old Road"},
		{"type": "gather", "item": "wood", "amount": 8, "coins": 60, "gxp": 45,
		 "xp": 20, "title": "Firewood for the Long Winter"},
		{"type": "gather", "item": "crop_carrot", "amount": 5, "coins": 65, "gxp": 40,
		 "xp": 18, "title": "Fresh Carrots for the Guild Pot"},
	]
	for i in offers.size():
		var c: Dictionary = offers[i].duplicate(true)
		c["id"] = "d%d_%d" % [day, i]
		c["killed"] = 0
		commissions.append(c)
	if not carried.is_empty() and not carried.get("id", "") == "":
		commissions.append(carried)


func accept_commission(id: String) -> bool:
	if active_commission_id != "":
		return false
	for c: Dictionary in commissions:
		if String(c["id"]) == id:
			active_commission_id = id
			objective = ("Hunt: %s" if String(c.get("type", "hunt")) == "hunt"
				else "Deliver: %s") % String(c["title"])
			objective_changed.emit(objective)
			return true
	return false


func commission_progress(c: Dictionary) -> int:
	if String(c.get("type", "hunt")) == "gather":
		return mini(item_count(String(c.get("item", ""))), int(c.get("amount", 1)))
	return int(c.get("killed", 0))


func commission_target(c: Dictionary) -> int:
	if String(c.get("type", "hunt")) == "gather":
		return int(c.get("amount", 1))
	return int(c.get("target", 1))


func commission_ready(c: Dictionary) -> bool:
	return commission_progress(c) >= commission_target(c)


func active_commission() -> Dictionary:
	for c: Dictionary in commissions:
		if String(c["id"]) == active_commission_id:
			return c
	return {}


func turn_in_commission() -> Dictionary:
	var c := active_commission()
	if c.is_empty():
		return {}
	if not commission_ready(c):
		return {}
	if String(c.get("type", "hunt")) == "gather":
		if not remove_item(String(c["item"]), int(c["amount"])):
			return {}
	add_coins(int(c["coins"]))
	add_guild_xp(int(c["gxp"]))
	add_xp(int(c["xp"]))
	active_commission_id = ""
	commissions.erase(c)
	objective = "Take a new commission from the guild board."
	objective_changed.emit(objective)
	return c


func _refresh_contract() -> void:
	var options := [
		{"item": "crop_carrot", "amount": 4, "coins": 80},
		{"item": "crop_cabbage", "amount": 3, "coins": 95},
		{"item": "crop_rice", "amount": 5, "coins": 110},
		{"item": "wood", "amount": 8, "coins": 70},
	]
	contract = options[_rng.randi_range(0, options.size() - 1)].duplicate(true)
	contract["done"] = false


func fulfil_contract() -> bool:
	if contract.is_empty() or bool(contract.get("done", false)):
		return false
	if not remove_item(String(contract["item"]), int(contract["amount"])):
		return false
	add_coins(int(contract["coins"]))
	add_xp(25)
	contract["done"] = true
	notify("Supply contract completed: +%d coins" % int(contract["coins"]))
	return true


# ------------------------------------------------------------------ farm
func farm_plot(id: String) -> Dictionary:
	if not farm.has(id):
		farm[id] = {"crop": "", "stage": 0, "watered": false, "ready": false}
	return farm[id]


func set_objective(text: String) -> void:
	objective = text
	objective_changed.emit(text)


func notify(text: String) -> void:
	notified.emit(text)


# ---------------------------------------------------------------- settings
func load_settings(path: String = SETTINGS_PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	# Missing keys keep the current (default) value, so older config files and
	# fresh installs both behave predictably.
	music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))


func save_settings(path: String = SETTINGS_PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(path)
	_apply_settings()


func _apply_settings() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen
			else DisplayServer.WINDOW_MODE_WINDOWED)
	settings_changed.emit()


# -------------------------------------------------------------- save data
func get_save_data() -> Dictionary:
	return {
		"version": 2,
		"coins": coins,
		"inventory": inventory.duplicate(true),
		"player_health": player_health,
		"player_max_health": player_max_health,
		"player_stamina": player_stamina,
		"level": level,
		"xp": xp,
		"attack_bonus": attack_bonus,
		"skills": skills.duplicate(),
		"day": day,
		"time_of_day": time_of_day,
		"weather": weather,
		"checkpoint": [checkpoint.x, checkpoint.y],
		"objective": objective,
		"flags": flags.duplicate(true),
		"farm": farm.duplicate(true),
		"killed": killed.duplicate(true),
		"deaths": deaths,
		"equipment": equipment.duplicate(true),
		"guild_xp": guild_xp,
		"commissions": commissions.duplicate(true),
		"active_commission_id": active_commission_id,
		"contract": contract.duplicate(true),
		"attributes": attributes.duplicate(),
		"skill_points": skill_points,
	}


func apply_save_data(d: Dictionary) -> void:
	start_new_run()
	coins = int(d.get("coins", 0))
	inventory = d.get("inventory", {}).duplicate(true)
	player_max_health = float(d.get("player_max_health", 100.0))
	player_health = float(d.get("player_health", player_max_health))
	player_stamina = float(d.get("player_stamina", 100.0))
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	attack_bonus = float(d.get("attack_bonus", 0.0))
	var sk: Array = d.get("skills", [])
	skills = []
	for s in sk:
		skills.append(String(s))
	day = int(d.get("day", 1))
	time_of_day = float(d.get("time_of_day", 420.0))
	weather = String(d.get("weather", "clear"))
	var cp: Array = d.get("checkpoint", [34 * 32, 41 * 32])
	if cp.size() >= 2:
		checkpoint = Vector2(float(cp[0]), float(cp[1])).clamp(Vector2.ZERO,
			Vector2(100000.0, 100000.0))
	objective = String(d.get("objective", ""))
	flags = d.get("flags", {}).duplicate(true)
	farm = d.get("farm", {}).duplicate(true)
	killed = d.get("killed", {}).duplicate(true)
	deaths = int(d.get("deaths", 0))
	equipment = d.get("equipment", {"weapon": "", "armor": ""}).duplicate(true)
	guild_xp = int(d.get("guild_xp", 0))
	var cs: Array = d.get("commissions", [])
	commissions = cs.duplicate(true)
	active_commission_id = String(d.get("active_commission_id", ""))
	contract = d.get("contract", {}).duplicate(true)
	var saved_attrs: Dictionary = d.get("attributes", {})
	for key: String in ATTRIBUTES:
		attributes[key] = clampi(int(saved_attrs.get(key, 3)), 1, 99)
	skill_points = clampi(int(d.get("skill_points", 0)), 0, 999)
	attributes_changed.emit()
	inventory_changed.emit()
	coins_changed.emit()
	xp_changed.emit()
	objective_changed.emit(objective)
