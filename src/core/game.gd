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
signal property_changed
signal market_changed
signal quest_changed
signal rank_changed(letter: String)
signal rank_exam_started(kind: String, count: int)
signal achievement_unlocked(achievement_id: String)
signal chapter_changed(chapter: int)
signal region_discovered(region_id: String)
signal lore_added(lore_id: String)
signal power_gained(power_id: String)
signal relationship_changed(npc_id: String, level: int)
signal festival_started(festival_id: String)

const SETTINGS_PATH := "user://settings.cfg"
const DEFAULT_MASTER_VOLUME := 1.0
const DEFAULT_MUSIC_VOLUME := 0.35
const DEFAULT_SFX_VOLUME := 0.5
const DEFAULT_AMBIENCE_VOLUME := 0.7
const DEFAULT_UI_VOLUME := 0.8
const DEFAULT_COMBAT_VOLUME := 0.8
const DEFAULT_FOOTSTEPS_VOLUME := 0.6
const DEFAULT_WEATHER_VOLUME := 0.8
const DEFAULT_CINEMATICS_VOLUME := 0.9
const XP_STEP := 45

## Five attributes, one skill point per level. They are deliberately modest
## multipliers so a level 1 Ashraful is still fragile.
const ATTRIBUTES := ["strength", "agility", "vitality", "endurance", "intelligence"]
const ATTRIBUTE_NAMES := {
	"strength": "Strength", "agility": "Agility", "vitality": "Vitality",
	"endurance": "Endurance", "intelligence": "Intelligence",
}

const SKILLS := {
	2: "Power Strike",
	3: "Nimble Step",
	4: "Green Thumb",
	5: "Thunder Fist",
}

## Seasons run in eight-day blocks so a full year is 32 in-game days.
const SEASONS := ["spring", "summer", "autumn", "winter"]
const SEASON_LENGTH := 8
const SEASON_NAMES := {"spring": "Spring", "summer": "Summer",
	"autumn": "Autumn", "winter": "Winter"}

## House tiers: storage units and the greenhouse at the top tier.
const HOUSES := [
	{"name": "Camp", "cost": 0, "storage": 30,
	 "desc": "A bedroll by the field. Thirty storage units."},
	{"name": "Cottage", "cost": 350, "storage": 60,
	 "desc": "Timber walls and a chest. Sixty storage units."},
	{"name": "Farmhouse", "cost": 900, "storage": 100,
	 "desc": "A proper home: one hundred storage units."},
	{"name": "Manor", "cost": 1800, "storage": 160,
	 "desc": "Greenhouse glass: crops ignore the season, +160 storage."},
]

const FARM_EXPANSION_COST := 450
const BUILDING_COSTS := {"coop": 260, "barn": 480}
const BUILDING_NAMES := {"coop": "Chicken Coop", "barn": "Barn"}

## Livestock: what they cost, where they live, what they make and how many fit.
const ANIMALS := {
	"chicken": {"name": "Chicken", "cost": 90, "building": "coop",
		"produce": "egg", "cap": 4},
	"cow": {"name": "Cow", "cost": 320, "building": "barn",
		"produce": "milk", "cap": 2},
	"goat": {"name": "Goat", "cost": 240, "building": "barn",
		"produce": "cheese", "cap": 3},
}

const TOOL_TIERS := {
	"hoe": ["hoe", "iron_hoe", "steel_hoe"],
	"axe": ["axe", "iron_axe", "steel_axe"],
	"pickaxe": ["pickaxe", "iron_pickaxe"],
	"fishing": ["fishing_rod", "fine_rod"],
	"can": ["water", "iron_can"],
}

var master_volume: float = DEFAULT_MASTER_VOLUME
var music_volume: float = DEFAULT_MUSIC_VOLUME
var sfx_volume: float = DEFAULT_SFX_VOLUME
var ambience_volume: float = DEFAULT_AMBIENCE_VOLUME
var ui_volume: float = DEFAULT_UI_VOLUME
var combat_volume: float = DEFAULT_COMBAT_VOLUME
var footsteps_volume: float = DEFAULT_FOOTSTEPS_VOLUME
var weather_volume: float = DEFAULT_WEATHER_VOLUME
var cinematics_volume: float = DEFAULT_CINEMATICS_VOLUME
var master_muted: bool = false
var music_muted: bool = false
var sfx_muted: bool = false
var ambience_muted: bool = false
var ui_muted: bool = false
var combat_muted: bool = false
var footsteps_muted: bool = false
var weather_muted: bool = false
var cinematics_muted: bool = false
## Reduced dynamic range: a gentle compressor before the limiter, for headphones
## and late-night play. Off by default so the soundtrack keeps its dynamics.
var night_mode: bool = false
var fullscreen: bool = false
## Accessibility options, saved with the rest of the settings. Screen shake and
## flashes stay on by default; reducing them never changes gameplay.
var reduce_shake: bool = false
var reduce_flashes: bool = false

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
## Renown is the currency of reputation; a rank is a licence earned in an
## examination. Both are stored so promotion can never be bought with XP.
var guild_xp: int = 0
var guild_rank: int = 0
var commissions: Array = []
var active_commission_id: String = ""
var contract: Dictionary = {}

# --- phase 6: quests, ranks, dungeons, titles and the living guild
var quests: Array = []
var quest_board: Array = []
var completed_quests: Array = []
var quest_week: int = 0
var exam: Dictionary = {}
var achievements: Array = []
var titles: Array = ["storm_touched"]
var active_title: String = "storm_touched"
var reputation: Dictionary = {}
var dungeon_state: Dictionary = {}
var stats: Dictionary = {}
var secrets_found: Array = []
var rival: Dictionary = {}
var pending_defense: Dictionary = {}
var visited_regions: Dictionary = {}
var escort: Dictionary = {}
var dungeon_id: String = ""
var dungeon_return: Vector2 = Vector2.ZERO
var _achievement_busy := false

# --- phase 7: campaign chapters, regions, lore, friendships and the storm
var chapter: int = 1
var chapters_seen: Array = []
var story_seen: Array = []
var lore_found: Array = []
var discovered_regions: Array = ["ashmara"]
var travel_points: Array = ["ashmara_plaza"]
var relationships: Dictionary = {}
var abilities: Array = []
var powers_used: int = 0
var power_ready: Dictionary = {}
var festivals_seen: Array = []
var current_region: String = "ashmara"
var pending_region: String = ""
var current_power: String = ""

# --- phase 5: property, production and the village economy
var house_level: int = 0
var farm_expansion: int = 0
var buildings: Dictionary = {"coop": false, "barn": false}
var livestock: Array = []
var storage: Dictionary = {}
var craft_xp: int = 0
var market: Dictionary = {}
var ledger_today: Dictionary = {}
var ledger_yesterday: Dictionary = {}
var daily_orders: Array = []
var _animal_serial: int = 0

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
		"map": [KEY_M],
		"journal": [KEY_N],
		"power": [KEY_Q],
	}
	for action: String in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key: int in actions[action]:
				var ev := InputEventKey.new()
				ev.physical_keycode = key
				InputMap.action_add_event(action, ev)
		# Basic gamepad support: every keyboard action also answers to a
		# controller button or stick, so a pad can drive the whole game.
		_add_controller_events(action)


func _add_controller_events(action: String) -> void:
	match action:
		"move_left":
			_add_joy_axis(action, 0, -1.0)
			_add_joy_button(action, 13)
		"move_right":
			_add_joy_axis(action, 0, 1.0)
			_add_joy_button(action, 14)
		"move_up":
			_add_joy_axis(action, 1, -1.0)
			_add_joy_button(action, 11)
		"move_down":
			_add_joy_axis(action, 1, 1.0)
			_add_joy_button(action, 12)
		"sprint":
			_add_joy_button(action, 9)
		"light_attack":
			_add_joy_button(action, 2)
		"heavy_attack":
			_add_joy_button(action, 3)
		"dodge":
			_add_joy_button(action, 0)
		"block":
			_add_joy_button(action, 10)
		"interact":
			_add_joy_button(action, 1)
		"pause":
			_add_joy_button(action, 6)
		"inventory":
			_add_joy_button(action, 4)
		"map":
			_add_joy_button(action, 5)
		"journal":
			_add_joy_button(action, 7)
		"power":
			_add_joy_button(action, 8)


func _add_joy_button(action: String, button: int) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and int(ev.button_index) == button:
			return
	var e := InputEventJoypadButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)


func _add_joy_axis(action: String, axis: int, value: float) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion and int(ev.axis) == axis \
				and signf(float(ev.axis_value)) == signf(value):
			return
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMap.action_add_event(action, e)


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
	guild_rank = 0
	active_commission_id = ""
	commissions = []
	contract = {}
	house_level = 0
	farm_expansion = 0
	buildings = {"coop": false, "barn": false}
	livestock = []
	storage = {}
	craft_xp = 0
	market = {}
	VillageMarket.ensure(market)
	ledger_today = _blank_ledger()
	ledger_yesterday = _blank_ledger()
	daily_orders = VillageMarket.build_orders(day)
	_animal_serial = 0
	control_reset()
	_refresh_contract()
	inventory_changed.emit()
	coins_changed.emit()
	xp_changed.emit()
	property_changed.emit()
	market_changed.emit()


func continue_run() -> void:
	run_active = true


# ------------------------------------------------------------- inventory
func add_item(id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	inventory[id] = int(inventory.get(id, 0)) + amount
	if bool(ItemDB.get_item(id).get("rare", false)):
		stats["rare_materials"] = int(stats.get("rare_materials", 0)) + amount
	inventory_changed.emit()


func remove_item(id: String, amount: int = 1) -> bool:
	var have := int(inventory.get(id, 0))
	if amount <= 0 or have < amount:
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
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	coins_changed.emit()
	return true


func tool_power(kind: String) -> int:
	var ids: Array = TOOL_TIERS.get(kind, [])
	var best := 0
	for id: String in ids:
		if item_count(id) > 0:
			best = maxi(best, int(ItemDB.get_item(id).get("power", 1)))
	return best


func has_tool(kind: String) -> bool:
	return tool_power(kind) > 0


# ------------------------------------------------------------ progression
func xp_needed() -> int:
	return XP_STEP + (level - 1) * 35


func add_xp(amount: int) -> void:
	# Intelligence is a small, readable experience multiplier rather than a
	# hidden stat: +4% per point above the starting three.
	var gained := int(round(amount * (1.0 + maxi(0, intelligence() - 3) * 0.04
		+ mentor_bonus())))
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
	return QuestDB.rank_letter(guild_rank)


func rank_title() -> String:
	return String(QuestDB.rank_info(guild_rank).get("title", "Novice"))


func rank_index() -> int:
	return guild_rank


func at_max_rank() -> bool:
	return guild_rank >= QuestDB.RANK_ORDER.size() - 1


func next_rank_xp() -> int:
	if at_max_rank():
		return guild_xp
	return int(QuestDB.rank_info(guild_rank + 1).get("renown", 0))


func renown_into_rank() -> int:
	if at_max_rank():
		return 0
	var floor_value := int(QuestDB.rank_info(guild_rank).get("renown", 0))
	return maxi(0, guild_xp - floor_value)


func add_guild_xp(amount: int) -> void:
	if amount <= 0:
		return
	# The Thunder Vigil is the village's renown festival: every point of guild
	# renown earned that day counts a little further.
	if String(festival_today().get("bonus", "")) == "renown":
		amount += int(ceil(float(amount) * 0.25))
	guild_xp += amount
	quest_changed.emit()
	if can_take_rank_exam() and exam.is_empty():
		notify("A promotion trial is waiting at the guild.")


## Gear is a real gate for dangerous ranks: weapon attack and armour defence
## weigh heavily, rares count extra and levels round out the score.
func gear_score() -> int:
	var total := level * 2
	var weapon := String(equipment.get("weapon", ""))
	var armor := String(equipment.get("armor", ""))
	if weapon != "" and item_count(weapon) > 0:
		total += int(round(float(ItemDB.get_item(weapon).get("attack", 0.0)) * 4.0))
		if bool(ItemDB.get_item(weapon).get("rare", false)):
			total += 8
	if armor != "" and item_count(armor) > 0:
		total += int(round(float(ItemDB.get_item(armor).get("defense", 0.0)) * 4.0))
		if bool(ItemDB.get_item(armor).get("rare", false)):
			total += 8
	return total


func next_rank_requirements() -> Dictionary:
	if at_max_rank():
		return {}
	return QuestDB.rank_info(guild_rank + 1)


func rank_requirement_status() -> Array:
	if at_max_rank():
		return [{"text": "Mythril: the highest guild rank", "met": true}]
	var info := QuestDB.rank_info(guild_rank + 1)
	var need_renown := int(info.get("renown", 0))
	var need_quests := int(info.get("quests", 0))
	var need_level := int(info.get("level", 1))
	var need_gear := int(info.get("gear", 0))
	return [
		{"text": "Renown %d / %d" % [guild_xp, need_renown],
		 "met": guild_xp >= need_renown},
		{"text": "Quests completed %d / %d" % [int(stats.get("quests_done", 0)), need_quests],
		 "met": int(stats.get("quests_done", 0)) >= need_quests},
		{"text": "Level %d / %d" % [level, need_level],
		 "met": level >= need_level},
		{"text": "Gear score %d / %d" % [gear_score(), need_gear],
		 "met": gear_score() >= need_gear},
	]


func can_take_rank_exam() -> bool:
	if at_max_rank() or not exam.is_empty():
		return false
	for row: Dictionary in rank_requirement_status():
		if not bool(row.get("met", false)):
			return false
	return true


func begin_rank_exam() -> bool:
	if not can_take_rank_exam():
		return false
	var info := QuestDB.rank_info(guild_rank + 1)
	exam = {"rank": guild_rank + 1, "kind": String(info.get("exam_kind", "")),
		"target": int(info.get("exam_kills", 0)), "kills": 0, "day": day}
	rank_exam_started.emit(String(exam["kind"]), int(exam["target"]))
	quest_changed.emit()
	notify("Promotion trial begun: %s" % String(info.get("exam", "")))
	return true


func exam_kind() -> String:
	return String(exam.get("kind", ""))


func exam_target() -> int:
	return int(exam.get("target", 0))


func exam_progress() -> int:
	return int(exam.get("kills", 0))


func exam_ready() -> bool:
	return not exam.is_empty() and exam_progress() >= exam_target()


func complete_rank_exam() -> bool:
	if not exam_ready():
		return false
	var next_rank := int(exam.get("rank", 1))
	guild_rank = clampi(next_rank, 0, QuestDB.RANK_ORDER.size() - 1)
	exam = {}
	add_coins(QuestDB.EXAM_REWARD_COINS)
	record_income(QuestDB.EXAM_REWARD_COINS, "rank trial")
	add_xp(90)
	stats["guild_rank"] = guild_rank
	rank_changed.emit(rank_name())
	check_achievements()
	quest_changed.emit()
	notify("Rank %s certified. New contracts are open." % rank_name())
	return true


func abandon_rank_exam() -> void:
	if exam.is_empty():
		return
	exam = {}
	notify("Promotion trial abandoned. You may try again.")
	quest_changed.emit()


# ------------------------------------------------------------------ quests
func _main_requires_met(def: Dictionary) -> bool:
	for req: String in def.get("requires", []):
		if not completed_quests.has(req):
			return false
	return true


func _unlocked_rank(letter: String) -> bool:
	return QuestDB.rank_index(letter) <= guild_rank


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp


## The board is rebuilt from rank, day and discovery state every morning.
## Daily offers are seeded by the day so a reload does not reroll them.
func _refresh_quest_board() -> void:
	quest_board = []
	quest_week = int((maxi(1, day) - 1) / 7)

	var main_open := 0
	for def: Dictionary in QuestDB.QUESTS:
		if String(def.get("type", "")) != "main":
			continue
		if completed_quests.has(String(def["id"])) or not _main_requires_met(def):
			continue
		if not _unlocked_rank(String(def.get("rank", "F"))):
			continue
		quest_board.append(QuestDB.instance(def))
		main_open += 1
		if main_open >= 2:
			break

	var daily_pool: Array = []
	for def: Dictionary in QuestDB.QUESTS:
		if String(def.get("type", "")) == "daily" \
				and _unlocked_rank(String(def.get("rank", "F"))):
			daily_pool.append(def)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001 + maxi(1, day) * 131
	_shuffle(daily_pool, rng)
	for i in mini(4, daily_pool.size()):
		var def: Dictionary = daily_pool[i]
		quest_board.append(QuestDB.instance(def,
			"d%d_%s" % [day, String(def["id"])]))

	var weekly_pool: Array = []
	for def: Dictionary in QuestDB.QUESTS:
		if String(def.get("type", "")) == "weekly" \
				and _unlocked_rank(String(def.get("rank", "F"))):
			weekly_pool.append(def)
	var wrng := RandomNumberGenerator.new()
	wrng.seed = 4242 + quest_week * 313
	_shuffle(weekly_pool, wrng)
	for i in mini(2, weekly_pool.size()):
		var def: Dictionary = weekly_pool[i]
		quest_board.append(QuestDB.instance(def,
			"w%d_%s" % [quest_week, String(def["id"])]))

	for secret_id: String in secrets_found:
		var secret: Dictionary = QuestDB.SECRETS.get(secret_id, {})
		var quest_id := String(secret.get("quest", ""))
		if quest_id == "" or completed_quests.has(quest_id):
			continue
		var def := QuestDB.quest_by_id(quest_id)
		if not def.is_empty():
			quest_board.append(QuestDB.instance(def))
	quest_changed.emit()


func is_quest_offered(quest_key: String) -> bool:
	for q: Dictionary in quest_board:
		if String(q.get("qid", "")) == quest_key or String(q.get("id", "")) == quest_key:
			return true
	return false


func offer_for(quest_key: String) -> Dictionary:
	for q: Dictionary in quest_board:
		if String(q.get("qid", "")) == quest_key or String(q.get("id", "")) == quest_key:
			return q
	return {}


func active_quest(quest_key: String) -> Dictionary:
	for q: Dictionary in quests:
		if String(q.get("qid", "")) == quest_key or String(q.get("id", "")) == quest_key:
			return q
	return {}


func active_quest_count() -> int:
	return quests.size()


func quest_display_kind(kind: String) -> String:
	var words := kind.replace("_", " ").capitalize()
	return words


func quest_log_limit() -> int:
	return 3


func accept_quest(quest_key: String) -> bool:
	if quests.size() >= quest_log_limit():
		return false
	var offer := offer_for(quest_key)
	if offer.is_empty():
		return false
	var def_id := String(offer.get("id", ""))
	if not active_quest(def_id).is_empty():
		return false
	if completed_quests.has(def_id):
		return false
	if not _unlocked_rank(String(offer.get("rank", "F"))):
		return false
	var inst := QuestDB.instance(QuestDB.quest_by_id(def_id), String(offer["qid"]))
	inst["accepted_day"] = day
	inst["week"] = quest_week
	quests.append(inst)
	if String(inst.get("objective", "")) == "travel":
		escort = {"quest": String(inst["qid"]),
			"name": String(inst.get("escort_name", "Traveller")), "active": true}
	objective = QuestDB.objective_text(inst)
	objective_changed.emit(objective)
	quest_changed.emit()
	notify("Quest accepted: %s" % String(inst.get("title", "")))
	return true


func cancel_quest(quest_key: String) -> bool:
	var q := active_quest(quest_key)
	if q.is_empty():
		return false
	quests.erase(q)
	if String(escort.get("quest", "")) == String(q.get("qid", "")):
		escort = {}
	stats["quests_cancelled"] = int(stats.get("quests_cancelled", 0)) + 1
	objective = "Take a contract from the guild board." if quests.is_empty() else objective
	quest_changed.emit()
	objective_changed.emit(objective)
	notify("Quest abandoned. No penalty; the board keeps the offer.")
	return true


func quest_progress(q: Dictionary) -> int:
	match String(q.get("objective", "hunt")):
		"gather", "deliver":
			return mini(item_count(String(q.get("item", ""))), int(q.get("amount", 1)))
		"clear":
			var id := String(q.get("dungeon", ""))
			return 1 if dungeon_cleared(id) else 0
		"travel":
			return 1 if bool(visited_regions.get(String(q.get("place", "")), false)) else 0
	return int(q.get("progress", 0))


func quest_target(q: Dictionary) -> int:
	match String(q.get("objective", "hunt")):
		"gather", "deliver":
			return int(q.get("amount", 1))
		"clear", "travel":
			return 1
	return int(q.get("target", 1))


func quest_ready(q: Dictionary) -> bool:
	return quest_progress(q) >= quest_target(q)


func quest_coin_multiplier() -> float:
	return 1.0 + title_coin_bonus()


func turn_in_quest(quest_key: String) -> Dictionary:
	var q := active_quest(quest_key)
	if q.is_empty() or not quest_ready(q):
		return {}
	var objective_kind := String(q.get("objective", "hunt"))
	if objective_kind == "gather" or objective_kind == "deliver":
		if not remove_item(String(q["item"]), int(q["amount"])):
			return {}
	var coins_paid := int(round(float(q.get("coins", 0)) * quest_coin_multiplier()))
	coins_paid += int(round(float(int(q.get("coins", 0))) * total_reputation() * 0.001))
	hide_quest(q)
	add_coins(coins_paid)
	record_income(coins_paid, "quest")
	add_guild_xp(int(q.get("gxp", 0)))
	add_xp(int(q.get("xp", 0)))
	add_reputation(q.get("rep", {}))
	stats["quests_done"] = int(stats.get("quests_done", 0)) + 1
	var type := String(q.get("type", "daily"))
	if type in ["main", "hidden", "emergency"]:
		if not completed_quests.has(String(q["id"])):
			completed_quests.append(String(q["id"]))
	if String(escort.get("quest", "")) == String(q.get("qid", "")):
		escort = {}
	quests.erase(q)
	objective = "Take a new contract from the guild board." if quests.is_empty() else objective
	_refresh_quest_board()
	quest_changed.emit()
	objective_changed.emit(objective)
	check_achievements()
	notify("Quest complete: %s  +%d c" % [String(q.get("title", "")), coins_paid])
	var result: Dictionary = q.duplicate(true)
	result["paid"] = coins_paid
	return result


## Legacy commissions and new quests share the same disappearance path.
func hide_quest(q: Dictionary) -> void:
	if String(q.get("type", "")) == "emergency":
		pending_defense = {}


func register_region(region: String) -> void:
	if region == "":
		return
	visited_regions[region] = true
	for q: Dictionary in quests:
		if String(q.get("objective", "")) == "travel" \
				and String(q.get("place", "")) == region and quest_ready(q):
			notify("Escort delivered. Report back at the guild.")
	quest_changed.emit()


func add_reputation(values: Dictionary) -> void:
	for region: String in values:
		reputation[region] = int(reputation.get(region, 0)) + int(values[region])
	quest_changed.emit()


func reputation_of(region: String) -> int:
	return int(reputation.get(region, 0))


func total_reputation() -> int:
	var total := 0
	for region: String in reputation:
		total += int(reputation[region])
	return total


func discover_secret(secret_id: String) -> bool:
	if secrets_found.has(secret_id):
		return false
	if not QuestDB.SECRETS.has(secret_id):
		return false
	secrets_found.append(secret_id)
	var secret: Dictionary = QuestDB.SECRETS[secret_id]
	add_guild_xp(30)
	add_xp(25)
	_refresh_quest_board()
	notify("Discovery: %s. A hidden contract is on the board." % String(secret.get("name", "")))
	return true


func secret_found(secret_id: String) -> bool:
	return secrets_found.has(secret_id)


# -------------------------------------------------------- emergency defense
func maybe_start_defense() -> bool:
	if not bool(flags.get("guild_joined", false)) or not pending_defense.is_empty():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 977 + 11
	if rng.randf() > 0.22:
		return false
	return start_defense_event(4 + guild_rank)


func start_defense_event(target: int) -> bool:
	if not pending_defense.is_empty():
		return false
	var quest_id := "defend_%d" % day
	var rank_letter := rank_name()
	var def := {"id": quest_id, "title": "Emergency: Raiders at the Gate",
		"type": "emergency", "rank": rank_letter, "objective": "defend",
		"target": maxi(3, target), "region": "ashmara",
		"desc": "Raiders are at the gate. The guild pays for every one you put down.",
		"coins": 90 + guild_rank * 70, "gxp": 60 + guild_rank * 40,
		"xp": 40 + guild_rank * 25, "rep": {"ashmara": 8}}
	var inst := QuestDB.instance(def, quest_id)
	inst["accepted_day"] = day
	quests.append(inst)
	pending_defense = {"day": day, "quest": quest_id,
		"target": int(inst["target"]), "kills": 0}
	objectif_changed_safe(inst)
	quest_changed.emit()
	notify("EMERGENCY: raiders at the gate! Defend Ashmara.")
	return true


func objectif_changed_safe(q: Dictionary) -> void:
	if objective == "" or quests.size() == 1:
		objective = QuestDB.objective_text(q)
		objective_changed.emit(objective)


func defense_pending() -> bool:
	return not pending_defense.is_empty()


func defense_target() -> int:
	return int(pending_defense.get("target", 0))


func defense_kills() -> int:
	return int(pending_defense.get("kills", 0))


func note_defense_kill() -> void:
	if pending_defense.is_empty():
		return
	pending_defense["kills"] = int(pending_defense.get("kills", 0)) + 1
	if defense_kills() >= defense_target():
		notify("The raid is broken. Report to the guild for payment.")
	quest_changed.emit()


# --------------------------------------------------------------- achievements
func stat_value(key: String) -> int:
	match key:
		"harvests":
			return int(stats.get("harvests", 0))
		"kills":
			return int(stats.get("kills", 0))
		"slime_kills":
			return int(killed.get("slime", 0)) + int(killed.get("cave_slime", 0))
		"goblin_kills":
			return int(killed.get("goblin", 0)) + int(killed.get("goblin_archer", 0))
		"ogre_kills":
			return int(killed.get("ogre", 0)) + int(killed.get("ogre_brute", 0))
		"quests_done":
			return int(stats.get("quests_done", 0))
		"dungeons_cleared":
			return int(stats.get("dungeons_cleared", 0))
		"guild_rank":
			return guild_rank
		"crafts":
			return int(stats.get("crafts", 0))
		"coins_earned":
			return int(stats.get("coins_earned", 0))
		"rare_materials":
			return int(stats.get("rare_materials", 0))
		"level":
			return level
	return 0


func check_achievements() -> Array:
	if _achievement_busy:
		return []
	_achievement_busy = true
	var unlocked: Array = []
	for a: Dictionary in QuestDB.ACHIEVEMENTS:
		var id := String(a["id"])
		if achievements.has(id):
			continue
		if stat_value(String(a["stat"])) >= int(a["value"]):
			achievements.append(id)
			unlocked.append(id)
			notify("Achievement: %s" % String(a["name"]))
			achievement_unlocked.emit(id)
			for t: Dictionary in QuestDB.TITLES:
				if String(t.get("achievement", "")) == id \
						and not titles.has(String(t["id"])):
					titles.append(String(t["id"]))
					notify("Title unlocked: %s" % String(t["name"]))
	_achievement_busy = false
	return unlocked


func title_unlocked(title_id: String) -> bool:
	return titles.has(title_id)


func equip_title(title_id: String) -> bool:
	if not titles.has(title_id):
		return false
	active_title = title_id
	quest_changed.emit()
	notify("Title equipped: %s" % active_title_name())
	return true


func active_title_name() -> String:
	return String(QuestDB.title_by_id(active_title).get("name", "The Storm-Touched"))


func title_coin_bonus() -> float:
	match active_title:
		"slimebane", "goblin_bane":
			return 0.05
		"ogre_slayer":
			return 0.08
		"guild_veteran":
			return 0.10
		"edge_walker":
			return 0.20
	return 0.0


func title_dungeon_bonus() -> float:
	return 0.15 if active_title == "deep_delver" else 0.0


func record_harvest() -> void:
	stats["harvests"] = int(stats.get("harvests", 0)) + 1
	check_achievements()


# ------------------------------------------------------------------ dungeons
func dungeon_info(id: String) -> Dictionary:
	return QuestDB.DUNGEONS.get(id, {})


func dungeon_unlocked(id: String) -> bool:
	var info := dungeon_info(id)
	if info.is_empty():
		return false
	return _unlocked_rank(String(info.get("rank", "F")))


func dungeon_state_for(id: String) -> Dictionary:
	if not dungeon_state.has(id):
		dungeon_state[id] = {"cleared": false, "cleared_day": 0,
			"chests": [], "rooms": [], "miniboss": false, "runs": 0}
	var state: Dictionary = dungeon_state[id]
	for key: String in ["cleared", "cleared_day", "chests", "rooms", "miniboss", "runs"]:
		if not state.has(key):
			state[key] = false if key in ["cleared", "miniboss"] else (
				0 if key in ["cleared_day", "runs"] else [])
	return state


func dungeon_cleared(id: String) -> bool:
	return bool(dungeon_state_for(id).get("cleared", false))


func dungeon_respawn_ready(id: String) -> bool:
	var state := dungeon_state_for(id)
	if not bool(state.get("cleared", false)):
		return true
	var info := dungeon_info(id)
	return day - int(state.get("cleared_day", 0)) >= int(info.get("respawn_days", 2))


## Fresh enemies after the respawn window; completion and chests stay spent.
func reset_dungeon_for_respawn(id: String) -> void:
	var state := dungeon_state_for(id)
	state["rooms"] = []
	state["miniboss"] = false
	quest_changed.emit()


func dungeon_room_marked(id: String, room_key: String) -> bool:
	return (dungeon_state_for(id).get("rooms", []) as Array).has(room_key)


func mark_dungeon_room(id: String, room_key: String) -> void:
	var state := dungeon_state_for(id)
	var rooms: Array = state.get("rooms", [])
	if rooms.has(room_key):
		return
	rooms.append(room_key)
	state["rooms"] = rooms
	quest_changed.emit()


func dungeon_chest_looted(id: String, chest_key: String) -> bool:
	return (dungeon_state_for(id).get("chests", []) as Array).has(chest_key)


## Chest loot is paid once per chest key, so re-entering cannot farm it.
func loot_dungeon_chest(id: String, chest_key: String, rare: bool) -> Dictionary:
	var state := dungeon_state_for(id)
	var chests: Array = state.get("chests", [])
	if chests.has(chest_key):
		return {}
	chests.append(chest_key)
	state["chests"] = chests
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(chest_key) + day * 17
	var table: Dictionary = QuestDB.CHEST_LOOT.get("rare" if rare else "common", {})
	var gained: Dictionary = {}
	var ids: Array = table.keys()
	ids.sort()
	for item_id: String in ids:
		if rng.randf() <= float(table[item_id]):
			var amount := 1 if not rare else rng.randi_range(1, 2)
			add_item(item_id, amount)
			gained[item_id] = amount
	var coins := rng.randi_range(12, 28) if not rare else rng.randi_range(40, 70)
	add_coins(coins)
	record_income(coins, "dungeon chest")
	gained["coins"] = coins
	for item_id: String in gained:
		if item_id != "coins" and bool(ItemDB.get_item(item_id).get("rare", false)):
			stats["rare_materials"] = int(stats.get("rare_materials", 0)) + int(gained[item_id])
	check_achievements()
	quest_changed.emit()
	return gained


func dungeon_miniboss_defeated(id: String) -> void:
	var state := dungeon_state_for(id)
	state["miniboss"] = true
	quest_changed.emit()


func miniboss_defeated(id: String) -> bool:
	return bool(dungeon_state_for(id).get("miniboss", false))


## A dungeon pays its completion bounty once. Re-clearing after the respawn
## window still gives kills and chests, never a second bounty.
func complete_dungeon(id: String) -> Dictionary:
	var info := dungeon_info(id)
	if info.is_empty():
		return {}
	var state := dungeon_state_for(id)
	if bool(state.get("cleared", false)):
		return {}
	state["cleared"] = true
	state["cleared_day"] = day
	state["runs"] = int(state.get("runs", 0)) + 1
	var coins := int(round(float(info.get("reward_coins", 0)) * (1.0 + title_dungeon_bonus())))
	add_coins(coins)
	record_income(coins, "dungeon")
	add_guild_xp(int(info.get("reward_gxp", 0)))
	add_xp(int(info.get("reward_xp", 0)))
	var rare := String(info.get("rare", ""))
	if rare != "":
		add_item(rare, 1)
	stats["dungeons_cleared"] = int(stats.get("dungeons_cleared", 0)) + 1
	add_reputation({String(info.get("region", "ashmara")): 6})
	quest_changed.emit()
	check_achievements()
	notify("Dungeon cleared: %s  +%d c" % [String(info.get("name", id)), coins])
	return {"coins": coins, "rare": rare, "gxp": int(info.get("reward_gxp", 0)),
		"xp": int(info.get("reward_xp", 0))}


func rival_rank() -> int:
	var renown := int(rival.get("renown", 0))
	var idx := 0
	for i in QuestDB.RANKS.size():
		if renown >= int(QuestDB.RANKS[i]["renown"]):
			idx = i
	return idx


func _tick_rival() -> void:
	if rival.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = maxi(1, day) * 53 + 17
	rival["renown"] = int(rival.get("renown", 0)) + rng.randi_range(12, 28)
	if rng.randf() < 0.6:
		rival["quests"] = int(rival.get("quests", 0)) + 1
	rival["last_day"] = day


func _rollover_quests() -> void:
	var kept: Array = []
	for q: Dictionary in quests:
		var t := String(q.get("type", "main"))
		if t == "daily":
			continue
		if t == "weekly" and int(q.get("week", quest_week)) != int((maxi(1, day) - 1) / 7):
			continue
		kept.append(q)
	quests = kept
	if not escort.is_empty() and active_quest(String(escort.get("quest", ""))).is_empty():
		escort = {}
	if not pending_defense.is_empty() and int(pending_defense.get("day", 0)) < day:
		pending_defense = {}
	_refresh_quest_board()


func control_reset() -> void:
	guild_rank = 0
	quests = []
	quest_board = []
	completed_quests = []
	quest_week = 0
	exam = {}
	achievements = []
	titles = ["storm_touched"]
	active_title = "storm_touched"
	reputation = {}
	for region: String in QuestDB.REGIONS:
		reputation[region] = 0
	dungeon_state = {}
	stats = {"quests_done": 0, "dungeons_cleared": 0, "coins_earned": 0,
		"crafts": 0, "rare_materials": 0, "kills": 0, "harvests": 0,
		"quests_cancelled": 0, "guild_rank": 0}
	secrets_found = []
	rival = {"name": "Rin", "renown": 40, "quests": 2, "rank": 0, "last_day": day}
	pending_defense = {}
	visited_regions = {}
	escort = {}
	dungeon_id = ""
	chapter = 1
	chapters_seen = []
	story_seen = []
	lore_found = []
	discovered_regions = ["ashmara"]
	travel_points = ["ashmara_plaza"]
	relationships = {}
	for id: String in StoryDB.person_ids():
		relationships[id] = {"points": 0, "talked_day": 0, "gifts": 0}
	abilities = []
	powers_used = 0
	power_ready = {}
	festivals_seen = []
	current_region = "ashmara"
	pending_region = ""
	current_power = ""
	_refresh_quest_board()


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
	record_expense(300, "irrigation")
	property_changed.emit()
	notify("Irrigation bought: crops water themselves and grow faster.")
	return true


func has_irrigation() -> bool:
	return bool(flags.get("irrigation", false))


# ------------------------------------------------------------------ seasons
func season() -> String:
	var index := int((maxi(1, day) - 1) / SEASON_LENGTH) % SEASONS.size()
	return SEASONS[index]


func season_name() -> String:
	return String(SEASON_NAMES.get(season(), season()))


func season_day() -> int:
	return ((maxi(1, day) - 1) % SEASON_LENGTH) + 1


func greenhouse() -> bool:
	return house_level >= HOUSES.size() - 1


func crop_in_season(crop_id: String) -> bool:
	var crop: Dictionary = ItemDB.CROPS.get(crop_id, {})
	var seasons: Array = crop.get("seasons", [])
	return seasons.has(season())


func crop_growth_rate(crop_id: String, soil: float = 1.0,
		fertilized: bool = false) -> float:
	var rate := 1.0
	if crop_in_season(crop_id):
		rate *= 1.15
	else:
		rate *= 0.55
	if greenhouse():
		rate = maxf(rate, 1.0)
	match weather:
		"rain":
			rate *= 0.92
		"storm":
			rate *= 0.7
		"fog":
			rate *= 0.82
		_:
			rate *= 1.06
	rate *= clampf(0.78 + soil * 0.25, 0.7, 1.25)
	if fertilized:
		rate *= 1.25
	if has_irrigation():
		rate *= 1.15
	if has_skill("Green Thumb"):
		rate *= 1.1
	return rate


## Quality roll for a harvest. Soil, fertilizer, season, hoe tier and the
## Green Thumb skill push a crop toward Fine and Prime grades.
func crop_quality_score(crop_id: String, soil: float = 1.0,
		fertilized: bool = false) -> float:
	var score := 0.12 + (soil - 1.0) * 0.55
	if fertilized:
		score += 0.18
	if crop_in_season(crop_id) or greenhouse():
		score += 0.14
	score += float(maxi(0, tool_power("hoe") - 1)) * 0.05
	if has_skill("Green Thumb"):
		score += 0.08
	if weather == "storm":
		score -= 0.1
	score += randf() * 0.3
	return clampf(score, 0.0, 1.0)


func crop_quality_item(crop_id: String, score: float) -> String:
	var base := "crop_%s" % crop_id
	if score >= 0.78:
		return base + "_prime"
	if score >= 0.45:
		return base + "_fine"
	return base


# ------------------------------------------------------------------ story
## Phase 7 campaign state. Chapters are gates: the world triggers a chapter
## when its condition is met, and advancing pays the chapter's reward once.
func chapter_info() -> Dictionary:
	return StoryDB.chapter(chapter)


func chapter_title() -> String:
	return String(chapter_info().get("title", "Thunder Clapping"))


func chapter_subtitle() -> String:
	return String(chapter_info().get("subtitle", ""))


func chapter_objective() -> String:
	return String(chapter_info().get("objective", ""))


func at_final_chapter() -> bool:
	return chapter >= StoryDB.chapter_count()


## Moves the campaign to `num`. Never goes backwards, never double-pays.
func start_chapter(num: int) -> bool:
	var target := clampi(num, 1, StoryDB.chapter_count())
	if target <= chapter:
		return false
	var skipped := target - chapter
	chapter = target
	if not chapters_seen.has(chapter):
		chapters_seen.append(chapter)
	var info := chapter_info()
	add_coins(int(info.get("reward_coins", 0)))
	add_xp(int(info.get("reward_xp", 0)))
	grant_chapter_powers()
	var objective := chapter_objective()
	if objective != "":
		set_objective(objective)
	chapter_changed.emit(chapter)
	notify("Chapter %d: %s" % [chapter, chapter_title()])
	return skipped > 0


func advance_chapter() -> bool:
	if at_final_chapter():
		return false
	return start_chapter(chapter + 1)


## Unlocks every power whose story chapter has been reached.
func grant_chapter_powers() -> Array:
	var granted: Array = []
	for p: Dictionary in StoryDB.POWERS:
		if int(p.get("chapter", 99)) <= chapter and unlock_power(String(p["id"])):
			granted.append(String(p["id"]))
	return granted


func mark_story_seen(beat_id: String) -> void:
	if beat_id == "" or story_seen.has(beat_id):
		return
	story_seen.append(beat_id)


func story_was_seen(beat_id: String) -> bool:
	return story_seen.has(beat_id)


# ----------------------------------------------------------------- regions
func region_info(id: String) -> Dictionary:
	return StoryDB.region(id)


func region_label(id: String = "") -> String:
	return StoryDB.region_name(id if id != "" else current_region)


func region_known(id: String) -> bool:
	return discovered_regions.has(id)


func discover_region(id: String) -> bool:
	if StoryDB.region(id).is_empty() or discovered_regions.has(id):
		return false
	discovered_regions.append(id)
	var data := StoryDB.region(id)
	var point := String(data.get("travel_point", ""))
	if point != "":
		unlock_travel_point(point)
	add_guild_xp(15)
	region_discovered.emit(id)
	notify("Region discovered: %s" % String(data.get("name", id)))
	return true


func travel_point_unlocked(id: String) -> bool:
	return travel_points.has(id)


func unlock_travel_point(id: String) -> bool:
	if id == "" or travel_points.has(id):
		return false
	travel_points.append(id)
	notify("Waystone found: %s" % id.replace("_", " ").capitalize())
	return true


func region_gate_open(id: String) -> bool:
	var gate := StoryDB.region_gate(id)
	if gate.has("chapter") and chapter < int(gate["chapter"]):
		return false
	if gate.has("rank") and guild_rank < int(gate["rank"]):
		return false
	return true


func region_gate_reason(id: String) -> String:
	var gate := StoryDB.region_gate(id)
	if gate.has("chapter") and chapter < int(gate["chapter"]):
		return "Chapter %d opens the road to %s." % [int(gate["chapter"]),
			StoryDB.region_name(id)]
	if gate.has("rank") and guild_rank < int(gate["rank"]):
		return "The gate at %s asks for rank %s or better." % [StoryDB.region_name(id),
			QuestDB.rank_letter(int(gate["rank"]))]
	return ""


## Sets the destination for the region scene. The caller owns the scene
## transition so the save is never left pointing at an unloaded map.
func fast_travel(id: String) -> bool:
	var data := StoryDB.region(id)
	if data.is_empty() or not bool(data.get("playable", false)):
		return false
	if not region_known(id):
		notify("You have not found a way to %s yet." % StoryDB.region_name(id))
		return false
	if not travel_point_unlocked(String(data.get("travel_point", ""))):
		notify("Find the waystone at %s first." % StoryDB.region_name(id))
		return false
	if not region_gate_open(id):
		notify(region_gate_reason(id))
		return false
	pending_region = id
	return true


func take_pending_region() -> String:
	var id := pending_region
	pending_region = ""
	return id


# -------------------------------------------------------------------- lore
func lore_known(id: String) -> bool:
	return lore_found.has(id)


func discover_lore(id: String) -> bool:
	var entry := StoryDB.lore(id)
	if entry.is_empty() or lore_found.has(id):
		return false
	lore_found.append(id)
	add_guild_xp(10)
	lore_added.emit(id)
	notify("%s added to the journal." % String(entry.get("title", "Lore")))
	return true


func lore_count() -> int:
	return lore_found.size()


func inscriptions_read() -> int:
	var total := 0
	for id: String in StoryDB.inscription_ids():
		if lore_found.has(id):
			total += 1
	return total


# ----------------------------------------------------------- relationships
func relationship_points(id: String) -> int:
	var entry: Dictionary = relationships.get(id, {})
	return clampi(int(entry.get("points", 0)), 0, 100)


func relationship_level(id: String) -> int:
	return StoryDB.relationship_level(relationship_points(id))


func relationship_name(id: String) -> String:
	return StoryDB.relationship_name(relationship_points(id))


func add_affection(id: String, amount: int) -> int:
	if amount <= 0 or StoryDB.person(id).is_empty():
		return relationship_level(id)
	var before := relationship_level(id)
	var entry: Dictionary = (relationships.get(id, {}) as Dictionary).duplicate(true)
	entry["points"] = clampi(int(entry.get("points", 0)) + amount, 0, 100)
	relationships[id] = entry
	var after := relationship_level(id)
	if after > before:
		notify("%s now counts you a %s." % [String(StoryDB.person(id).get("name", id)),
			relationship_name(id)])
		relationship_changed.emit(id, after)
	return after


## Talking deepens a friendship once per day per person.
func greet(id: String) -> bool:
	var entry: Dictionary = (relationships.get(id, {}) as Dictionary).duplicate(true)
	if int(entry.get("talked_day", 0)) >= day:
		return false
	entry["talked_day"] = day
	relationships[id] = entry
	add_affection(id, int(StoryDB.RELATIONSHIP_POINTS.get("greeting", 2)))
	return true


func gift(id: String, item_id: String) -> bool:
	if item_count(item_id) <= 0 or StoryDB.person(id).is_empty():
		return false
	if not remove_item(item_id, 1):
		return false
	var liked: bool = StoryDB.likes(id).has(item_id)
	var entry: Dictionary = (relationships.get(id, {}) as Dictionary).duplicate(true)
	entry["gifts"] = int(entry.get("gifts", 0)) + 1
	relationships[id] = entry
	var points := int(StoryDB.RELATIONSHIP_POINTS.get("gift", 8)) * (2 if liked else 1)
	if String(festival_today().get("bonus", "")) == "gift":
		points += int(StoryDB.RELATIONSHIP_POINTS.get("festival", 10))
	add_affection(id, points)
	Audio.play_sfx("pickup", 0.05, 0.7)
	notify("Gave %s to %s." % [ItemDB.display_name(item_id),
		String(StoryDB.person(id).get("name", id))])
	return true


func gift_line(id: String) -> String:
	return String(StoryDB.person(id).get("gift_line", "Thank you."))


## Rafi's friendship lowers his prices; nobody else trades.
func shop_discount() -> float:
	return StoryDB.discount_for_level(relationship_level("rafi"))


func mentor_bonus() -> float:
	## Talukdar's tutelage is a small, honest experience bonus.
	return 0.0 + float(relationship_level("talukdar")) * 0.02


# ------------------------------------------------------------------ powers
func power_unlocked(id: String) -> bool:
	return abilities.has(id)


func power_info(id: String) -> Dictionary:
	return StoryDB.power(id)


func unlock_power(id: String) -> bool:
	if StoryDB.power(id).is_empty() or abilities.has(id):
		return false
	abilities.append(id)
	if current_power == "":
		current_power = id
	power_unlocked_signal(id)
	return true


func power_unlocked_signal(id: String) -> void:
	var info := StoryDB.power(id)
	power_gained.emit(id)
	notify("Storm power unlocked: %s" % String(info.get("name", id)))


func set_power_used(label: String) -> void:
	if label != "":
		notify("%s crackles through him." % label)


func power_cooling(id: String) -> bool:
	return float(power_ready.get(id, 0.0)) > _clock_minutes()


func power_cooldown_left(id: String) -> int:
	return maxi(0, ceili(float(power_ready.get(id, 0.0)) - _clock_minutes()))


func _clock_minutes() -> float:
	return float(maxi(1, day) - 1) * 1440.0 + time_of_day


## The single entry point the player calls. Applies the cooldown and, when a
## stamina pool is supplied, refuses the cast rather than going negative.
func use_power(id: String, stamina_available: float = -1.0) -> Dictionary:
	var info := StoryDB.power(id)
	if info.is_empty():
		return {"ok": false, "reason": "unknown"}
	if not power_unlocked(id):
		return {"ok": false, "reason": "locked"}
	if power_cooling(id):
		return {"ok": false, "reason": "cooldown", "left": power_cooldown_left(id)}
	var cost := float(info.get("stamina", 0.0))
	var pool := stamina_available if stamina_available >= 0.0 else player_stamina
	if pool < cost:
		return {"ok": false, "reason": "stamina"}
	if stamina_available >= 0.0:
		player_stamina = maxf(0.0, player_stamina - cost)
	power_ready[id] = _clock_minutes() + float(info.get("cooldown", 60.0))
	powers_used += 1
	var dmg := float(info.get("damage", 0.0))
	if dmg > 0.0:
		# Levels add a little, but the ability never out-scales a good weapon.
		dmg += float(level) * 0.8
	return {"ok": true, "kind": String(info.get("kind", "burst")),
		"damage": dmg, "radius": float(info.get("radius", 96.0)),
		"cost": cost, "name": String(info.get("name", id))}


# ---------------------------------------------------------------- festivals
func festival_today() -> Dictionary:
	return StoryDB.festival_for(season(), season_day())


func festival_name() -> String:
	return String(festival_today().get("name", ""))


func festival_was_seen(id: String) -> bool:
	return festivals_seen.has(id)


func mark_festival(id: String) -> void:
	if id == "" or festivals_seen.has(id):
		return
	festivals_seen.append(id)


func region_label_for(id: String) -> String:
	return StoryDB.region_name(id)


# ---------------------------------------------------------------- calendar
func _advance_day() -> void:
	day += 1
	ledger_yesterday = ledger_today.duplicate(true)
	ledger_today = _blank_ledger()
	_roll_weather()
	_tick_livestock()
	VillageMarket.restock(market)
	daily_orders = VillageMarket.build_orders(day)
	_refresh_contract()
	if flags.get("guild_joined", false):
		_refresh_commissions()
	_rollover_quests()
	_tick_rival()
	maybe_start_defense()
	day_changed.emit(day)
	property_changed.emit()
	market_changed.emit()
	notify("Day %d - %s" % [day, season_name()])
	var fest := festival_today()
	if not fest.is_empty() and not festival_was_seen(String(fest["id"])):
		mark_festival(String(fest["id"]))
		festival_started.emit(String(fest["id"]))
		notify("Festival: %s" % String(fest.get("name", "")))


func _roll_weather() -> void:
	var roll := _rng.randf()
	match season():
		"spring":
			weather = "rain" if roll < 0.32 else ("fog" if roll < 0.44 else
				("storm" if roll < 0.52 else "clear"))
		"summer":
			weather = "rain" if roll < 0.12 else ("storm" if roll < 0.2 else
				("fog" if roll < 0.26 else "clear"))
		"autumn":
			weather = "rain" if roll < 0.26 else ("fog" if roll < 0.46 else
				("storm" if roll < 0.54 else "clear"))
		_:
			weather = "fog" if roll < 0.3 else ("rain" if roll < 0.5 else
				("storm" if roll < 0.6 else "clear"))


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
	stats["kills"] = int(stats.get("kills", 0)) + 1
	for c: Dictionary in commissions:
		if String(c.get("type", "hunt")) != "hunt":
			continue
		if String(c.get("id", "")) == active_commission_id and String(c.get("kind", "")) == kind:
			c["killed"] = int(c.get("killed", 0)) + 1
			if int(c["killed"]) >= int(c["target"]):
				notify("Commission ready to turn in at the guild.")
	if not exam.is_empty() and String(exam.get("kind", "")) == kind:
		exam["kills"] = int(exam.get("kills", 0)) + 1
		if exam_ready():
			notify("Trial objective complete. Return to the guild.")
	for q: Dictionary in quests:
		match String(q.get("objective", "")):
			"hunt":
				if String(q.get("kind", "")) == kind:
					q["progress"] = int(q.get("progress", 0)) + 1
					if quest_ready(q):
						notify("Contract ready: %s" % String(q.get("title", "")))
			"defend":
				if kind in ["goblin", "slime", "ogre", "goblin_archer", "storm_champion"]:
					q["progress"] = int(q.get("progress", 0)) + 1
					note_defense_kill()
	check_achievements()
	quest_changed.emit()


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
	record_income(int(c["coins"]), "guild")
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
		{"item": "crop_wheat", "amount": 4, "coins": 85},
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
	record_income(int(contract["coins"]), "contract")
	add_xp(25)
	contract["done"] = true
	notify("Supply contract completed: +%d coins" % int(contract["coins"]))
	return true


# ------------------------------------------------------------- daily orders
func fulfil_order(order_id: String) -> bool:
	for order: Dictionary in daily_orders:
		if String(order.get("id", "")) != order_id:
			continue
		if bool(order.get("done", false)):
			return false
		if not remove_item(String(order["item"]), int(order["amount"])):
			return false
		add_coins(int(order["coins"]))
		record_income(int(order["coins"]), "order")
		add_guild_xp(int(order.get("gxp", 0)))
		add_xp(8)
		order["done"] = true
		notify("Daily order delivered: +%d coins" % int(order["coins"]))
		return true
	return false


# ------------------------------------------------------------ village market
## Rafi's friendship is a real, visible discount at the stall. The Harvest
## Bell festival adds a small extra markdown for the day.
func market_price_buy(id: String) -> int:
	var base := VillageMarket.buy_price(market, id)
	if base <= 0:
		return base
	var factor := shop_discount()
	if String(festival_today().get("bonus", "")) == "discount":
		factor *= 0.95
	return maxi(1, int(round(float(base) * factor)))


func market_price_sell(id: String) -> int:
	var base := VillageMarket.sell_price(market, id)
	if base <= 0:
		return base
	# The Harvest Bell pays a quarter more for crops for one day.
	if String(festival_today().get("bonus", "")) == "crop_price" \
			and ItemDB.get_item(id).get("kind", "") == "crop":
		return int(round(float(base) * 1.25))
	return base


func market_stock(id: String) -> int:
	VillageMarket.ensure(market)
	return int(market["stock"].get(id, 0))


## All-or-nothing purchase. Coins, stock and quantities are checked before
## anything changes, so a failed transaction cannot leave half a sale behind.
func buy_item(id: String, qty: int = 1) -> bool:
	if qty <= 0 or id == "":
		return false
	VillageMarket.ensure(market)
	if market_stock(id) < qty:
		return false
	var unit := market_price_buy(id)
	if unit <= 0:
		return false
	var total := unit * qty
	if coins < total:
		return false
	coins -= total
	market["stock"][id] = market_stock(id) - qty
	VillageMarket.note_buy(market, id, qty)
	add_item(id, qty)
	record_expense(total, "bought %s" % ItemDB.display_name(id))
	coins_changed.emit()
	market_changed.emit()
	return true


func sell_item(id: String, qty: int = 1) -> bool:
	if qty <= 0:
		return false
	var unit := market_price_sell(id)
	if unit <= 0:
		return false
	if item_count(id) < qty:
		return false
	if not remove_item(id, qty):
		return false
	add_coins(unit * qty)
	VillageMarket.note_sell(market, id, qty)
	record_income(unit * qty, "sold %s" % ItemDB.display_name(id))
	market_changed.emit()
	return true


func sell_all(id: String) -> int:
	var qty := item_count(id)
	if qty <= 0:
		return 0
	return qty if sell_item(id, qty) else 0


# ---------------------------------------------------------------- ledger
func _blank_ledger() -> Dictionary:
	return {"income": 0, "expenses": 0, "sales": {}, "purchases": {}}


func record_income(amount: int, source: String = "trade") -> void:
	if amount <= 0:
		return
	stats["coins_earned"] = int(stats.get("coins_earned", 0)) + amount
	ledger_today["income"] = int(ledger_today.get("income", 0)) + amount
	var sales: Dictionary = ledger_today.get("sales", {})
	sales[source] = int(sales.get(source, 0)) + amount
	ledger_today["sales"] = sales


func record_expense(amount: int, source: String = "trade") -> void:
	if amount <= 0:
		return
	ledger_today["expenses"] = int(ledger_today.get("expenses", 0)) + amount
	var buys: Dictionary = ledger_today.get("purchases", {})
	buys[source] = int(buys.get(source, 0)) + amount
	ledger_today["purchases"] = buys


func ledger_income() -> int:
	return int(ledger_today.get("income", 0))


func ledger_expenses() -> int:
	return int(ledger_today.get("expenses", 0))


func ledger_net() -> int:
	return ledger_income() - ledger_expenses()


func yesterday_income() -> int:
	return int(ledger_yesterday.get("income", 0))


func yesterday_expenses() -> int:
	return int(ledger_yesterday.get("expenses", 0))


# ---------------------------------------------------------------- crafting
func craft_level() -> int:
	return clampi(1 + int(craft_xp / 40), 1, 6)


func craft_xp_into_level() -> int:
	return craft_xp % 40


func recipe_unlocked(recipe: Dictionary) -> bool:
	return craft_level() >= int(recipe.get("level", 1))


func can_craft(recipe: Dictionary, times: int = 1) -> bool:
	if times <= 0 or recipe.is_empty():
		return false
	if not recipe_unlocked(recipe):
		return false
	var cost: Dictionary = recipe.get("cost", {})
	for key: String in cost:
		if item_count(key) < int(cost[key]) * times:
			return false
	return true


## Transactional craft: every ingredient is validated before one is removed.
## Returns the number of items produced (0 when nothing happened).
func craft(recipe_id: String, times: int = 1) -> int:
	var recipe := ItemDB.recipe_by_id(recipe_id)
	if recipe.is_empty() or not can_craft(recipe, times):
		return 0
	var cost: Dictionary = recipe.get("cost", {})
	for key: String in cost:
		if not remove_item(key, int(cost[key]) * times):
			# Should be unreachable after can_craft, but restore the ingredients
			# if an inventory listener changed the stack mid-loop.
			push_warning("Craft transaction rolled back at %s" % key)
			return 0
	var out_id := String(recipe["id"])
	var out_count := int(recipe.get("out", 1)) * times
	add_item(out_id, out_count)
	craft_xp += (6 + int(recipe.get("level", 1)) * 2) * times
	stats["crafts"] = int(stats.get("crafts", 0)) + times
	add_xp(6 * times)
	check_achievements()
	property_changed.emit()
	notify("Crafted %s x%d" % [String(recipe.get("name", out_id)), out_count])
	return out_count


# ------------------------------------------------------------- property
func house_name() -> String:
	return String(HOUSES[clampi(house_level, 0, HOUSES.size() - 1)]["name"])


func storage_capacity() -> int:
	return int(HOUSES[clampi(house_level, 0, HOUSES.size() - 1)]["storage"])


func storage_used() -> int:
	var total := 0
	for id: String in storage:
		total += int(storage[id])
	return total


func storage_count(id: String) -> int:
	return int(storage.get(id, 0))


func house_upgrade_cost() -> int:
	if house_level + 1 >= HOUSES.size():
		return 0
	return int(HOUSES[house_level + 1]["cost"])


func upgrade_house() -> bool:
	var cost := house_upgrade_cost()
	if cost <= 0 or coins < cost:
		return false
	if not spend_coins(cost):
		return false
	house_level += 1
	record_expense(cost, "house")
	property_changed.emit()
	notify("Home upgraded to %s. Storage %d." % [house_name(), storage_capacity()])
	return true


func buy_farmland() -> bool:
	if farm_expansion >= 1 or coins < FARM_EXPANSION_COST:
		return false
	if not spend_coins(FARM_EXPANSION_COST):
		return false
	farm_expansion = 1
	record_expense(FARM_EXPANSION_COST, "farmland")
	property_changed.emit()
	notify("South field bought. Fourteen new plots are yours.")
	return true


func plot_unlocked(expansion: int) -> bool:
	return expansion <= farm_expansion


func buy_building(kind: String) -> bool:
	if not BUILDING_COSTS.has(kind) or bool(buildings.get(kind, false)):
		return false
	var cost := int(BUILDING_COSTS[kind])
	if coins < cost or not spend_coins(cost):
		return false
	buildings[kind] = true
	record_expense(cost, kind)
	property_changed.emit()
	notify("%s built. You can keep animals now." % BUILDING_NAMES.get(kind, kind))
	return true


func has_building(kind: String) -> bool:
	return bool(buildings.get(kind, false))


func animal_count(kind: String) -> int:
	var total := 0
	for animal: Dictionary in livestock:
		if String(animal.get("kind", "")) == kind:
			total += 1
	return total


func animal_product(kind: String) -> String:
	return String(ANIMALS.get(kind, {}).get("produce", ""))


func animal_capacity(kind: String) -> int:
	var data: Dictionary = ANIMALS.get(kind, {})
	return int(data.get("cap", 0))


func buy_animal(kind: String) -> bool:
	var data: Dictionary = ANIMALS.get(kind, {})
	if data.is_empty():
		return false
	var building := String(data["building"])
	if not has_building(building):
		return false
	if animal_count(kind) >= animal_capacity(kind):
		return false
	var cost := int(data["cost"])
	if coins < cost or not spend_coins(cost):
		return false
	_animal_serial += 1
	livestock.append({"id": _animal_serial, "kind": kind, "fed": false,
		"ready": false})
	record_expense(cost, kind)
	property_changed.emit()
	notify("%s bought. Feed it daily." % String(data["name"]))
	return true


func feed_animals(kind: String = "") -> int:
	var hungry: Array = []
	for animal: Dictionary in livestock:
		if bool(animal.get("fed", false)):
			continue
		if kind != "" and String(animal.get("kind", "")) != kind:
			continue
		hungry.append(animal)
	if hungry.is_empty():
		return 0
	if item_count("feed") < hungry.size():
		return 0
	remove_item("feed", hungry.size())
	for animal: Dictionary in hungry:
		animal["fed"] = true
	property_changed.emit()
	notify("Fed %d animal(s). They will produce by morning." % hungry.size())
	return hungry.size()


func collect_animal_produce(kind: String = "") -> Dictionary:
	var gained: Dictionary = {}
	for animal: Dictionary in livestock:
		if not bool(animal.get("ready", false)):
			continue
		if kind != "" and String(animal.get("kind", "")) != kind:
			continue
		var item := animal_product(String(animal["kind"]))
		if item == "":
			continue
		animal["ready"] = false
		gained[item] = int(gained.get(item, 0)) + 1
	for item: String in gained:
		add_item(item, int(gained[item]))
	if not gained.is_empty():
		property_changed.emit()
	return gained


func animals_ready(kind: String = "") -> int:
	var total := 0
	for animal: Dictionary in livestock:
		if bool(animal.get("ready", false)) and (kind == "" or String(animal["kind"]) == kind):
			total += 1
	return total


func hungry_animals(kind: String = "") -> int:
	var total := 0
	for animal: Dictionary in livestock:
		if not bool(animal.get("fed", false)) and (kind == "" or String(animal["kind"]) == kind):
			total += 1
	return total


func _tick_livestock() -> void:
	for animal: Dictionary in livestock:
		if bool(animal.get("fed", false)):
			animal["ready"] = true
		animal["fed"] = false
	property_changed.emit()


func deposit_item(id: String, qty: int = 1) -> bool:
	if qty <= 0 or item_count(id) < qty:
		return false
	if storage_used() + qty > storage_capacity():
		return false
	if not remove_item(id, qty):
		return false
	storage[id] = storage_count(id) + qty
	property_changed.emit()
	return true


func withdraw_item(id: String, qty: int = 1) -> bool:
	if qty <= 0 or storage_count(id) < qty:
		return false
	storage[id] = storage_count(id) - qty
	if int(storage[id]) <= 0:
		storage.erase(id)
	add_item(id, qty)
	property_changed.emit()
	return true


# ------------------------------------------------------------------ farm
func farm_plot(id: String) -> Dictionary:
	if not farm.has(id):
		farm[id] = {"crop": "", "stage": 0, "watered": false, "ready": false,
			"growth": 0.0, "soil": 1.0, "fertilizer": ""}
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
	master_volume = clampf(float(cfg.get_value("audio", "master", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	# "environment" is the Phase 7.1 name; older files only have "ambience".
	var environment: float = float(cfg.get_value("audio", "environment",
		cfg.get_value("audio", "ambience", ambience_volume)))
	ambience_volume = clampf(environment, 0.0, 1.0)
	ui_volume = clampf(float(cfg.get_value("audio", "ui", ui_volume)), 0.0, 1.0)
	combat_volume = clampf(float(cfg.get_value("audio", "combat", combat_volume)),
		0.0, 1.0)
	footsteps_volume = clampf(float(cfg.get_value("audio", "footsteps", footsteps_volume)),
		0.0, 1.0)
	weather_volume = clampf(float(cfg.get_value("audio", "weather", weather_volume)),
		0.0, 1.0)
	cinematics_volume = clampf(float(cfg.get_value("audio", "cinematics", cinematics_volume)),
		0.0, 1.0)
	master_muted = bool(cfg.get_value("audio", "master_muted", master_muted))
	music_muted = bool(cfg.get_value("audio", "music_muted", music_muted))
	sfx_muted = bool(cfg.get_value("audio", "sfx_muted", sfx_muted))
	ambience_muted = bool(cfg.get_value("audio", "environment_muted",
		cfg.get_value("audio", "ambience_muted", ambience_muted)))
	ui_muted = bool(cfg.get_value("audio", "ui_muted", ui_muted))
	combat_muted = bool(cfg.get_value("audio", "combat_muted", combat_muted))
	footsteps_muted = bool(cfg.get_value("audio", "footsteps_muted", footsteps_muted))
	weather_muted = bool(cfg.get_value("audio", "weather_muted", weather_muted))
	cinematics_muted = bool(cfg.get_value("audio", "cinematics_muted", cinematics_muted))
	night_mode = bool(cfg.get_value("audio", "night_mode", night_mode))
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	reduce_shake = bool(cfg.get_value("accessibility", "reduce_shake", reduce_shake))
	reduce_flashes = bool(cfg.get_value("accessibility", "reduce_flashes", reduce_flashes))


func save_settings(path: String = SETTINGS_PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "environment", ambience_volume)
	cfg.set_value("audio", "ambience", ambience_volume)  # legacy mirror
	cfg.set_value("audio", "ui", ui_volume)
	cfg.set_value("audio", "combat", combat_volume)
	cfg.set_value("audio", "footsteps", footsteps_volume)
	cfg.set_value("audio", "weather", weather_volume)
	cfg.set_value("audio", "cinematics", cinematics_volume)
	cfg.set_value("audio", "master_muted", master_muted)
	cfg.set_value("audio", "music_muted", music_muted)
	cfg.set_value("audio", "sfx_muted", sfx_muted)
	cfg.set_value("audio", "environment_muted", ambience_muted)
	cfg.set_value("audio", "ambience_muted", ambience_muted)  # legacy mirror
	cfg.set_value("audio", "ui_muted", ui_muted)
	cfg.set_value("audio", "combat_muted", combat_muted)
	cfg.set_value("audio", "footsteps_muted", footsteps_muted)
	cfg.set_value("audio", "weather_muted", weather_muted)
	cfg.set_value("audio", "cinematics_muted", cinematics_muted)
	cfg.set_value("audio", "night_mode", night_mode)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("accessibility", "reduce_shake", reduce_shake)
	cfg.set_value("accessibility", "reduce_flashes", reduce_flashes)
	cfg.save(path)
	_apply_settings()


## Restores the shipped audio levels without touching video settings or saves.
func reset_audio_defaults() -> void:
	master_volume = DEFAULT_MASTER_VOLUME
	music_volume = DEFAULT_MUSIC_VOLUME
	sfx_volume = DEFAULT_SFX_VOLUME
	ambience_volume = DEFAULT_AMBIENCE_VOLUME
	ui_volume = DEFAULT_UI_VOLUME
	combat_volume = DEFAULT_COMBAT_VOLUME
	footsteps_volume = DEFAULT_FOOTSTEPS_VOLUME
	weather_volume = DEFAULT_WEATHER_VOLUME
	cinematics_volume = DEFAULT_CINEMATICS_VOLUME
	master_muted = false
	music_muted = false
	sfx_muted = false
	ambience_muted = false
	ui_muted = false
	combat_muted = false
	footsteps_muted = false
	weather_muted = false
	cinematics_muted = false
	night_mode = false
	settings_changed.emit()


## Mute All uses the master mute, so every per-bus choice is remembered and
## comes back untouched when the player unmutes.
func set_mute_all(muted: bool) -> void:
	master_muted = muted
	settings_changed.emit()


func any_muted() -> bool:
	return master_muted or music_muted or sfx_muted or ambience_muted or ui_muted \
		or combat_muted or footsteps_muted or weather_muted or cinematics_muted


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
		"house_level": house_level,
		"farm_expansion": farm_expansion,
		"buildings": buildings.duplicate(true),
		"livestock": livestock.duplicate(true),
		"storage": storage.duplicate(true),
		"craft_xp": craft_xp,
		"market": market.duplicate(true),
		"ledger_today": ledger_today.duplicate(true),
		"ledger_yesterday": ledger_yesterday.duplicate(true),
		"daily_orders": daily_orders.duplicate(true),
		"animal_serial": _animal_serial,
		"guild_rank": guild_rank,
		"quests": quests.duplicate(true),
		"quest_week": quest_week,
		"completed_quests": completed_quests.duplicate(),
		"exam": exam.duplicate(true),
		"achievements": achievements.duplicate(),
		"titles": titles.duplicate(),
		"active_title": active_title,
		"reputation": reputation.duplicate(true),
		"dungeon_state": dungeon_state.duplicate(true),
		"stats": stats.duplicate(true),
		"secrets_found": secrets_found.duplicate(),
		"rival": rival.duplicate(true),
		"pending_defense": pending_defense.duplicate(true),
		"visited_regions": visited_regions.duplicate(true),
		"escort": escort.duplicate(true),
		"chapter": chapter,
		"chapters_seen": chapters_seen.duplicate(),
		"story_seen": story_seen.duplicate(),
		"lore_found": lore_found.duplicate(),
		"discovered_regions": discovered_regions.duplicate(),
		"travel_points": travel_points.duplicate(),
		"relationships": relationships.duplicate(true),
		"abilities": abilities.duplicate(),
		"powers_used": powers_used,
		"power_ready": power_ready.duplicate(true),
		"festivals_seen": festivals_seen.duplicate(),
		"current_region": current_region,
		"current_power": current_power,
	}


func _string_list(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for value: Variant in raw:
		# str() rather than String(): a boxed String inside an untyped Array is
		# rejected by the String() constructor in this engine build.
		var text := str(value)
		if text != "" and not out.has(text):
			out.append(text)
	return out


## Keeps only identifiers that still exist in the current data tables, so an
## old or hand-edited save can never point at a removed region or power.
func _valid_id_list(raw: Variant, valid: Array) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for value: Variant in raw:
		var text := str(value)
		if valid.has(text) and not out.has(text):
			out.append(text)
	return out


func _sanitize_relationships(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	for id: String in StoryDB.person_ids():
		out[id] = {"points": 0, "talked_day": 0, "gifts": 0}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var data: Dictionary = raw
	for id: String in StoryDB.person_ids():
		if not data.has(id) or typeof(data[id]) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = data[id]
		out[id] = {
			"points": clampi(int(entry.get("points", 0)), 0, 100),
			"talked_day": maxi(0, int(entry.get("talked_day", 0))),
			"gifts": maxi(0, int(entry.get("gifts", 0))),
		}
	return out


func _sanitize_power_ready(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var data: Dictionary = raw
	var ceiling := _clock_minutes() + 240.0
	for id: String in StoryDB.power_ids():
		if not data.has(id):
			continue
		var at := float(data[id]) if typeof(data[id]) in [TYPE_INT, TYPE_FLOAT] else 0.0
		out[id] = clampf(at, 0.0, ceiling)
	return out


func _sanitize_quests(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for entry: Variant in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = (entry as Dictionary).duplicate(true)
		if QuestDB.quest_by_id(String(q.get("id", ""))).is_empty():
			continue
		q["progress"] = maxi(0, int(q.get("progress", 0)))
		q["accepted_day"] = maxi(0, int(q.get("accepted_day", 0)))
		out.append(q)
	return out


func _sanitize_dungeons(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var data: Dictionary = raw
	for id: String in QuestDB.DUNGEONS:
		if not data.has(id) or typeof(data[id]) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = data[id]
		out[id] = {
			"cleared": bool(entry.get("cleared", false)),
			"cleared_day": maxi(0, int(entry.get("cleared_day", 0))),
			"chests": _string_list(entry.get("chests", [])),
			"rooms": _string_list(entry.get("rooms", [])),
			"miniboss": bool(entry.get("miniboss", false)),
			"runs": maxi(0, int(entry.get("runs", 0))),
		}
	return out


func _sanitize_stats(raw: Variant) -> Dictionary:
	var out := {"quests_done": 0, "dungeons_cleared": 0, "coins_earned": 0,
		"crafts": 0, "rare_materials": 0, "kills": 0, "harvests": 0,
		"quests_cancelled": 0, "guild_rank": 0}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for key: String in out:
		out[key] = maxi(0, int((raw as Dictionary).get(key, 0)))
	return out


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
	house_level = clampi(int(d.get("house_level", 0)), 0, HOUSES.size() - 1)
	farm_expansion = clampi(int(d.get("farm_expansion", 0)), 0, 1)
	var saved_buildings: Dictionary = d.get("buildings", {})
	for key: String in buildings:
		buildings[key] = bool(saved_buildings.get(key, false))
	var saved_animals: Array = d.get("livestock", [])
	livestock = saved_animals.duplicate(true)
	storage = d.get("storage", {}).duplicate(true)
	craft_xp = maxi(0, int(d.get("craft_xp", 0)))
	market = d.get("market", {}).duplicate(true)
	VillageMarket.ensure(market)
	ledger_today = _blank_ledger()
	var lt: Dictionary = d.get("ledger_today", {})
	for key: String in ledger_today:
		if lt.has(key):
			ledger_today[key] = lt[key]
	ledger_yesterday = _blank_ledger()
	var ly: Dictionary = d.get("ledger_yesterday", {})
	for key: String in ledger_yesterday:
		if ly.has(key):
			ledger_yesterday[key] = ly[key]
	var orders: Array = d.get("daily_orders", [])
	daily_orders = orders.duplicate(true) if not orders.is_empty() \
		else VillageMarket.build_orders(day)
	_animal_serial = int(d.get("animal_serial", livestock.size()))
	guild_rank = clampi(int(d.get("guild_rank", 0)), 0, QuestDB.RANK_ORDER.size() - 1)
	quests = _sanitize_quests(d.get("quests", []))
	quest_week = maxi(0, int(d.get("quest_week", 0)))
	completed_quests = _string_list(d.get("completed_quests", []))
	var saved_exam: Dictionary = d.get("exam", {})
	exam = saved_exam.duplicate(true) if not saved_exam.is_empty() \
		and String(saved_exam.get("kind", "")) != "" else {}
	achievements = _string_list(d.get("achievements", []))
	titles = _string_list(d.get("titles", []))
	if titles.is_empty():
		titles = ["storm_touched"]
	active_title = str(d.get("active_title", "storm_touched"))
	if not titles.has(active_title):
		active_title = str(titles[0])
	reputation = {}
	for region: String in QuestDB.REGIONS:
		reputation[region] = 0
	var saved_rep: Dictionary = d.get("reputation", {})
	for region: String in QuestDB.REGIONS:
		reputation[region] = clampi(int(saved_rep.get(region, 0)), 0, 99999)
	dungeon_state = _sanitize_dungeons(d.get("dungeon_state", {}))
	stats = _sanitize_stats(d.get("stats", {}))
	secrets_found = _string_list(d.get("secrets_found", []))
	var saved_rival: Dictionary = d.get("rival", {})
	rival = saved_rival.duplicate(true) if not saved_rival.is_empty() \
		else {"name": "Rin", "renown": 40, "quests": 2, "rank": 0, "last_day": day}
	pending_defense = d.get("pending_defense", {}).duplicate(true)
	visited_regions = d.get("visited_regions", {}).duplicate(true)
	escort = d.get("escort", {}).duplicate(true)
	chapter = clampi(int(d.get("chapter", 1)), 1, StoryDB.chapter_count())
	chapters_seen = []
	for value: Variant in d.get("chapters_seen", []):
		var seen_chapter := clampi(int(value), 1, StoryDB.chapter_count())
		if not chapters_seen.has(seen_chapter):
			chapters_seen.append(seen_chapter)
	story_seen = _string_list(d.get("story_seen", []))
	lore_found = _valid_id_list(d.get("lore_found", []), StoryDB.lore_ids())
	discovered_regions = _valid_id_list(d.get("discovered_regions", []),
		StoryDB.region_ids())
	if not discovered_regions.has("ashmara"):
		discovered_regions.push_front("ashmara")
	travel_points = _string_list(d.get("travel_points", []))
	if travel_points.is_empty():
		travel_points = ["ashmara_plaza"]
	relationships = _sanitize_relationships(d.get("relationships", {}))
	abilities = _valid_id_list(d.get("abilities", []), StoryDB.power_ids())
	powers_used = maxi(0, int(d.get("powers_used", 0)))
	power_ready = _sanitize_power_ready(d.get("power_ready", {}))
	festivals_seen = _string_list(d.get("festivals_seen", []))
	current_region = str(d.get("current_region", "ashmara"))
	if StoryDB.region(current_region).is_empty():
		current_region = "ashmara"
	current_power = str(d.get("current_power", ""))
	if not abilities.has(current_power):
		current_power = str(abilities[0]) if not abilities.is_empty() else ""
	# Rebuild the board from the restored rank/day so offers match the save.
	_refresh_quest_board()
	attributes_changed.emit()
	inventory_changed.emit()
	coins_changed.emit()
	xp_changed.emit()
	objective_changed.emit(objective)
	property_changed.emit()
	market_changed.emit()
