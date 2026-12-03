class_name QuestDB
extends RefCounted
## Phase 6 data: guild ranks and promotion trials, the quest catalogue,
## dungeons, achievements, titles, regional reputation and the guild's
## adventurers. Game owns the mutable state; this file stays static data.

const RANK_ORDER := ["F", "E", "D", "C", "B", "A", "S"]

## A rank is a licence, not a number that ticks up on its own. Each entry
## describes what the promotion examination demands and what the rank opens.
const RANKS := [
	{"letter": "F", "title": "Novice", "renown": 0, "quests": 0, "level": 1,
	 "gear": 0, "exam_kind": "", "exam_kills": 0,
	 "threats": "Slimes, gathering and simple deliveries",
	 "exam": "Register at the guild desk."},
	{"letter": "E", "title": "Bronze", "renown": 150, "quests": 3, "level": 3,
	 "gear": 6, "exam_kind": "goblin", "exam_kills": 2,
	 "threats": "Goblins and beginner expeditions",
	 "exam": "Pass the Bronze trial: slay two goblins in front of the guild."},
	{"letter": "D", "title": "Iron", "renown": 400, "quests": 8, "level": 6,
	 "gear": 16, "exam_kind": "ogre", "exam_kills": 1,
	 "threats": "Ogre hunts and the dangerous east wood",
	 "exam": "Pass the Iron trial: put down an ogre without dying."},
	{"letter": "C", "title": "Silver", "renown": 800, "quests": 15, "level": 9,
	 "gear": 32, "exam_kind": "ruin_sentinel", "exam_kills": 1,
	 "threats": "Dungeon exploration and elite monsters",
	 "exam": "Pass the Silver trial: break a ruin sentinel."},
	{"letter": "B", "title": "Gold", "renown": 1400, "quests": 24, "level": 12,
	 "gear": 55, "exam_kind": "dungeon_warden", "exam_kills": 1,
	 "threats": "Regional threats and advanced expeditions",
	 "exam": "Pass the Gold trial: defeat a dungeon warden."},
	{"letter": "A", "title": "Platinum", "renown": 2200, "quests": 34, "level": 15,
	 "gear": 80, "exam_kind": "thunder_herald", "exam_kills": 1,
	 "threats": "Legendary monsters and major story missions",
	 "exam": "Pass the Platinum trial: silence the Thunder Herald."},
	{"letter": "S", "title": "Mythril", "renown": 3200, "quests": 46, "level": 18,
	 "gear": 105, "exam_kind": "world_breaker", "exam_kills": 1,
	 "threats": "World-threatening enemies and legendary quests",
	 "exam": "Pass the Mythril trial: face the World Breaker."},
]

const REGIONS := {
	"ashmara": "Ashmara Village",
	"eastwood": "The East Wood",
	"deeps": "The Whispering Deeps",
	"ruins": "The Sunken Court",
	"barrow": "The Storm Barrow",
}

## Quests are plain dictionaries so they can be duplicated into the save file
## and compared without resource loading.
## objective: hunt | gather | deliver | clear | explore | defend | travel
const QUESTS := [
	# ---------------------------------------------------------- main storyline
	{"id": "m1", "title": "A Badge and a Blade", "type": "main", "rank": "F",
	 "objective": "gather", "item": "wood", "amount": 4, "region": "ashmara",
	 "desc": "Lina needs timber to repair the guild's quest board before the next commission posting.",
	 "coins": 60, "gxp": 60, "xp": 30, "rep": {"ashmara": 4}, "requires": []},
	{"id": "m2", "title": "Slimes in the Paddies", "type": "main", "rank": "F",
	 "objective": "hunt", "kind": "slime", "target": 6, "region": "eastwood",
	 "desc": "Gel has flooded the irrigation channels south of the east road. Thin the slimes.",
	 "coins": 90, "gxp": 80, "xp": 45, "rep": {"ashmara": 6}, "requires": ["m1"]},
	{"id": "m3", "title": "The Goblin Ledger", "type": "main", "rank": "E",
	 "objective": "hunt", "kind": "goblin", "target": 8, "region": "eastwood",
	 "desc": "The goblins keep a stolen ledger. Kill the raiders and recover what the village lost.",
	 "coins": 140, "gxp": 120, "xp": 70, "rep": {"eastwood": 8}, "requires": ["m2"]},
	{"id": "m4", "title": "Horns on the Old Road", "type": "main", "rank": "D",
	 "objective": "hunt", "kind": "ogre", "target": 2, "region": "eastwood",
	 "desc": "Two ogres have claimed the old road. The guild will not open the deeps until it is clear.",
	 "coins": 220, "gxp": 180, "xp": 110, "rep": {"eastwood": 10}, "requires": ["m3"]},
	{"id": "m5", "title": "The Whispering Cave", "type": "main", "rank": "D",
	 "objective": "clear", "dungeon": "whispering_cave", "region": "deeps",
	 "desc": "Something answers from inside the cave mouth. Map it, loot it and come back.",
	 "coins": 260, "gxp": 200, "xp": 120, "rep": {"deeps": 12}, "requires": ["m4"]},
	{"id": "m6", "title": "Seal of the Sunken Court", "type": "main", "rank": "C",
	 "objective": "clear", "dungeon": "sunken_ruins", "region": "ruins",
	 "desc": "The Sunken Court holds a seal that keeps older things asleep. Find it.",
	 "coins": 420, "gxp": 320, "xp": 190, "rep": {"ruins": 14}, "requires": ["m5"]},
	{"id": "m7", "title": "The Warden Below", "type": "main", "rank": "B",
	 "objective": "hunt", "kind": "dungeon_warden", "target": 1, "region": "ruins",
	 "desc": "The seal is guarded by a warden that has not slept in centuries.",
	 "coins": 600, "gxp": 460, "xp": 260, "rep": {"ruins": 18}, "requires": ["m6"]},
	{"id": "m8", "title": "Storm Over Ashmara", "type": "main", "rank": "A",
	 "objective": "hunt", "kind": "thunder_herald", "target": 1, "region": "barrow",
	 "desc": "The storm that dropped you in Ashmara has a herald. It is calling your name.",
	 "coins": 900, "gxp": 640, "xp": 380, "rep": {"ashmara": 25}, "requires": ["m7"]},
	{"id": "m9", "title": "The Edge of the World", "type": "main", "rank": "S",
	 "objective": "hunt", "kind": "world_breaker", "target": 1, "region": "barrow",
	 "desc": "Whatever sent the storm is waking under the barrow. End it before it ends Ashmara.",
	 "coins": 1500, "gxp": 900, "xp": 600, "rep": {"ashmara": 40}, "requires": ["m8"]},

	# ------------------------------------------------------------ daily board
	{"id": "d_slimes", "title": "Gel in the Channels", "type": "daily", "rank": "F",
	 "objective": "hunt", "kind": "slime", "target": 5, "region": "eastwood",
	 "desc": "Clear slimes from the paddies before they spoil the water.",
	 "coins": 55, "gxp": 40, "xp": 20, "rep": {"eastwood": 2}},
	{"id": "d_goblins", "title": "Goblin Pickets", "type": "daily", "rank": "E",
	 "objective": "hunt", "kind": "goblin", "target": 6, "region": "eastwood",
	 "desc": "A goblin picket line is watching the road. Break it.",
	 "coins": 85, "gxp": 60, "xp": 30, "rep": {"eastwood": 3}},
	{"id": "d_wood", "title": "Firewood for the Hall", "type": "daily", "rank": "F",
	 "objective": "gather", "item": "wood", "amount": 8, "region": "ashmara",
	 "desc": "The guild hearth eats more wood than the whole village.",
	 "coins": 60, "gxp": 45, "xp": 18, "rep": {"ashmara": 2}},
	{"id": "d_carrots", "title": "Stew for the Watch", "type": "daily", "rank": "F",
	 "objective": "gather", "item": "crop_carrot", "amount": 5, "region": "ashmara",
	 "desc": "The night watch wants carrots, not another lecture about rations.",
	 "coins": 65, "gxp": 40, "xp": 18, "rep": {"ashmara": 2}},
	{"id": "d_herbs", "title": "A Runner for the Infirmary", "type": "daily", "rank": "E",
	 "objective": "deliver", "item": "herb", "amount": 4, "npc": "Lina",
	 "region": "ashmara",
	 "desc": "Deliver four wild herbs to Lina at the reception desk.",
	 "coins": 80, "gxp": 55, "xp": 24, "rep": {"ashmara": 4}},
	{"id": "d_escort", "title": "Walk the Seed Merchant", "type": "daily", "rank": "E",
	 "objective": "travel", "region": "eastwood", "place": "eastwood",
	 "desc": "Escort Rafi's cousin as far as the east wood marker and see her safely on the road.",
	 "coins": 95, "gxp": 65, "xp": 30, "rep": {"eastwood": 4}},
	{"id": "d_ogres", "title": "An Ogre at the Ford", "type": "daily", "rank": "D",
	 "objective": "hunt", "kind": "ogre", "target": 1, "region": "eastwood",
	 "desc": "An ogre has taken the ford. Caravans are already turning back.",
	 "coins": 130, "gxp": 95, "xp": 45, "rep": {"eastwood": 5}},
	{"id": "d_cave", "title": "Map the Whispering Cave", "type": "daily", "rank": "D",
	 "objective": "clear", "dungeon": "whispering_cave", "region": "deeps",
	 "desc": "The guild wants a fresh survey of the cave and its guardian.",
	 "coins": 150, "gxp": 110, "xp": 55, "rep": {"deeps": 5}},
	{"id": "d_sentinels", "title": "Sentinels of the Court", "type": "daily", "rank": "C",
	 "objective": "hunt", "kind": "ruin_sentinel", "target": 2, "region": "ruins",
	 "desc": "Two stone sentinels woke in the sunken ruins. Put them back to sleep.",
	 "coins": 210, "gxp": 160, "xp": 80, "rep": {"ruins": 6}},
	{"id": "d_relics", "title": "Relics for the Archive", "type": "daily", "rank": "C",
	 "objective": "gather", "item": "ancient_relic", "amount": 2, "region": "ruins",
	 "desc": "The archive pays well for relics pulled from the Sunken Court.",
	 "coins": 240, "gxp": 150, "xp": 70, "rep": {"ruins": 5}},
	{"id": "d_champion", "title": "The Storm Champion", "type": "daily", "rank": "B",
	 "objective": "hunt", "kind": "storm_champion", "target": 1, "region": "barrow",
	 "desc": "A champion of the barrow is calling out the guild. Answer it.",
	 "coins": 330, "gxp": 240, "xp": 120, "rep": {"barrow": 8}},
	{"id": "d_wraiths", "title": "Wraiths on the Barrow Road", "type": "daily", "rank": "B",
	 "objective": "hunt", "kind": "barrow_wraith", "target": 2, "region": "barrow",
	 "desc": "The dead walk the barrow road at dusk. Thin them before they reach the farms.",
	 "coins": 300, "gxp": 220, "xp": 110, "rep": {"barrow": 7}},

	# ----------------------------------------------------------- weekly board
	{"id": "w_expedition", "title": "Weekly Expedition: Sunken Court", "type": "weekly",
	 "rank": "D", "objective": "clear", "dungeon": "sunken_ruins", "region": "ruins",
	 "desc": "A full survey of the Sunken Court, guardian included.",
	 "coins": 420, "gxp": 300, "xp": 160, "rep": {"ruins": 10}},
	{"id": "w_ogres", "title": "Weekly Cull: Old Road Ogres", "type": "weekly",
	 "rank": "D", "objective": "hunt", "kind": "ogre", "target": 3, "region": "eastwood",
	 "desc": "Three ogres have come down from the hills this week.",
	 "coins": 380, "gxp": 280, "xp": 150, "rep": {"eastwood": 10}},
	{"id": "w_crystals", "title": "Weekly Survey: Cave Crystal", "type": "weekly",
	 "rank": "C", "objective": "gather", "item": "cave_crystal", "amount": 5,
	 "region": "deeps",
	 "desc": "The forge needs cave crystal for the new guild blades.",
	 "coins": 400, "gxp": 300, "xp": 160, "rep": {"deeps": 10}},
	{"id": "w_warden", "title": "Weekly Bounty: The Warden", "type": "weekly",
	 "rank": "B", "objective": "hunt", "kind": "dungeon_warden", "target": 2,
	 "region": "ruins",
	 "desc": "The wardens keep waking. The bounty stays open until they stop.",
	 "coins": 620, "gxp": 460, "xp": 260, "rep": {"ruins": 14}},
	{"id": "w_herald", "title": "Weekly Legend: Storm Herald", "type": "weekly",
	 "rank": "A", "objective": "hunt", "kind": "thunder_herald", "target": 1,
	 "region": "barrow",
	 "desc": "A herald of the storm walks the barrow. End the omen.",
	 "coins": 900, "gxp": 620, "xp": 360, "rep": {"barrow": 20}},
	{"id": "w_defense", "title": "Weekly Watch: Village Defense", "type": "weekly",
	 "rank": "C", "objective": "defend", "target": 6, "region": "ashmara",
	 "desc": "Stand the night watch. Raiders count toward this order.",
	 "coins": 360, "gxp": 280, "xp": 150, "rep": {"ashmara": 12}},

	# ------------------------------------------------------------- hidden
	{"id": "h_shrine", "title": "The Forgotten Shrine", "type": "hidden", "rank": "F",
	 "objective": "gather", "item": "ancient_relic", "amount": 1, "region": "ashmara",
	 "desc": "A shrine behind the pond still answers when someone remembers it.",
	 "coins": 120, "gxp": 90, "xp": 50, "rep": {"ashmara": 8}},
	{"id": "h_pond", "title": "Moonlit Water", "type": "hidden", "rank": "E",
	 "objective": "gather", "item": "crop_moonbell", "amount": 2, "region": "ashmara",
	 "desc": "Moonbell only blooms for someone who knows where to look.",
	 "coins": 140, "gxp": 100, "xp": 60, "rep": {"ashmara": 6}},
	{"id": "h_cache", "title": "The Miner's Cache", "type": "hidden", "rank": "D",
	 "objective": "gather", "item": "cave_crystal", "amount": 3, "region": "deeps",
	 "desc": "A dead miner's cache lies somewhere in the whispering cave.",
	 "coins": 260, "gxp": 190, "xp": 100, "rep": {"deeps": 8}},
	{"id": "h_rival", "title": "Rin's Challenge", "type": "hidden", "rank": "C",
	 "objective": "hunt", "kind": "ogre", "target": 5, "region": "eastwood",
	 "desc": "Rin bet five ogres that you cannot out-hunt her this month.",
	 "coins": 340, "gxp": 260, "xp": 180, "rep": {"eastwood": 12}},
]

const SECRETS := {
	"shrine": {"quest": "h_shrine", "name": "Old Shrine",
		"text": "A stone shrine, almost swallowed by moss. Someone left offerings here."},
	"pond_glow": {"quest": "h_pond", "name": "Moonlit Pool",
		"text": "The pond glows where moonbells grow in a ring under the reeds."},
	"cave_cache": {"quest": "h_cache", "name": "Miner's Cache",
		"text": "A rotted pack wedged between cave stones. The guild never found this one."},
}

const ACHIEVEMENTS := [
	{"id": "first_harvest", "name": "First Furrow", "stat": "harvests", "value": 1,
	 "desc": "Harvest a crop."},
	{"id": "green_hand", "name": "Green Hand", "stat": "harvests", "value": 25,
	 "desc": "Harvest twenty-five crops."},
	{"id": "first_blood", "name": "First Blood", "stat": "kills", "value": 10,
	 "desc": "Defeat ten monsters."},
	{"id": "slimebane", "name": "Slimebane", "stat": "slime_kills", "value": 25,
	 "desc": "Defeat twenty-five slimes."},
	{"id": "goblin_bane", "name": "Goblin Bane", "stat": "goblin_kills", "value": 25,
	 "desc": "Defeat twenty-five goblins."},
	{"id": "ogre_slayer", "name": "Ogre Slayer", "stat": "ogre_kills", "value": 10,
	 "desc": "Defeat ten ogres."},
	{"id": "guild_member", "name": "Card Carrying", "stat": "quests_done", "value": 1,
	 "desc": "Complete a guild quest."},
	{"id": "guild_veteran", "name": "Guild Veteran", "stat": "quests_done", "value": 20,
	 "desc": "Complete twenty guild quests."},
	{"id": "delver", "name": "Delver", "stat": "dungeons_cleared", "value": 1,
	 "desc": "Clear a dungeon."},
	{"id": "deep_delver", "name": "Deep Delver", "stat": "dungeons_cleared", "value": 3,
	 "desc": "Clear all three dungeons."},
	{"id": "silver_rank", "name": "Silver Tongue", "stat": "guild_rank", "value": 3,
	 "desc": "Reach C rank."},
	{"id": "gold_rank", "name": "Gold Standard", "stat": "guild_rank", "value": 4,
	 "desc": "Reach B rank."},
	{"id": "artisan", "name": "Artisan", "stat": "crafts", "value": 30,
	 "desc": "Craft thirty items."},
	{"id": "prosperous", "name": "Prosperous", "stat": "coins_earned", "value": 4000,
	 "desc": "Earn four thousand coins over your career."},
	{"id": "collector", "name": "Collector", "stat": "rare_materials", "value": 5,
	 "desc": "Find five rare monster materials."},
	{"id": "level_ten", "name": "Seasoned", "stat": "level", "value": 10,
	 "desc": "Reach level ten."},
]

const TITLES := [
	{"id": "storm_touched", "name": "The Storm-Touched", "achievement": "",
	 "desc": "You arrived on a lightning bolt. People remember.", "bonus": "none"},
	{"id": "slimebane", "name": "Slimebane", "achievement": "slimebane",
	 "desc": "Gel does not frighten you.", "bonus": "+5% quest coins"},
	{"id": "goblin_bane", "name": "Goblin Bane", "achievement": "goblin_bane",
	 "desc": "The goblin camps know your name.", "bonus": "+5% quest coins"},
	{"id": "ogre_slayer", "name": "Ogre Slayer", "achievement": "ogre_slayer",
	 "desc": "You have learned where the knees are.", "bonus": "+8% quest coins"},
	{"id": "guild_veteran", "name": "Guild Veteran", "achievement": "guild_veteran",
	 "desc": "Twenty contracts and still standing.", "bonus": "+10% quest coins"},
	{"id": "deep_delver", "name": "Deep Delver", "achievement": "deep_delver",
	 "desc": "Three dungeons, three seals, no excuses.", "bonus": "+15% dungeon loot"},
	{"id": "edge_walker", "name": "Edge Walker", "achievement": "", "quest": "m9",
	 "desc": "You stood at the edge of the world and came back.", "bonus": "+20% quest coins"},
]

## Guild adventurers: personality, schedule (hour, tile x, tile y) and small
## talk. Schedules are applied by the world and the guild hall.
const ADVENTURERS := [
	{"id": "rin", "name": "Rin", "title": "The Unbroken", "sheet": "npc_villager",
	 "personality": "brash rival",
	 "home": [34.0, 25.6],
	 "schedule": [[7, 34.0, 25.6], [11, 25.0, 33.0], [15, 50.0, 36.0], [20, 34.0, 25.6]],
	 "lines": [
		"Rin. Top of the E-rank board. You must be the farmer who fell out of the sky.",
		"Karim says you have promise. Promise does not pay for a new bowstring.",
		"Keep up and I might let you carry my spare quiver.",
	 ],
	 "rival_lines": [
		"Still alive? Good. A dead rival is a boring one.",
		"I took three contracts while you were watering turnips.",
		"Rank is a licence. Reputation is what people say when you leave the room.",
	 ]},
	{"id": "sable", "name": "Sable", "title": "Nightblade", "sheet": "npc_receptionist",
	 "personality": "quiet and exact",
	 "home": [36.6, 25.2],
	 "schedule": [[6, 36.6, 25.2], [12, 22.0, 32.0], [18, 36.6, 25.2], [22, 31.0, 33.0]],
	 "lines": [
		"Sable. I work nights. The guild pays extra for things nobody wants to see.",
		"You leave footprints. Learn to stop leaving footprints.",
		"The cave mouth east of the pond has a second exit. Nobody believes me.",
	 ]},
	{"id": "bram", "name": "Bram", "title": "Shield of the Reach", "sheet": "npc_farmer",
	 "personality": "jovial veteran",
	 "home": [32.4, 27.2],
	 "schedule": [[6, 32.4, 27.2], [10, 29.0, 35.0], [14, 33.0, 26.0], [19, 29.0, 35.0]],
	 "lines": [
		"Bram. Twenty years on the road and the knees still work. Mostly.",
		"Eat before a dungeon. A hungry hero is a dead hero.",
		"Bring a shield or bring a friend. Preferably both.",
	 ]},
]

const RUMORS := [
	"A caravan saw a light under the Sunken Court. The guild says it is only marsh gas.",
	"Rin claims she cleared the barrow alone. Sable says she was there too.",
	"The cave guardian has been quieter since the last expedition. That worries Bram.",
	"Someone is buying cave crystal in bulk. The forge will not say who.",
	"A farmer south of the plaza swears his scarecrow moved during the storm.",
	"The east wood ogres have started wearing bones. Nobody taught them that.",
	"Lina keeps a second ledger. She says it is for adventurers who do not come back.",
	"The pond glows on clear nights. Mitu says it is moonbells. Adults say it is fish.",
]

const DUNGEONS := {
	"whispering_cave": {
		"name": "The Whispering Cave", "rank": "F", "region": "deeps",
		"desc": "Damp stone, dripping water and a guardian that hates lanterns.",
		"enemies": ["cave_slime", "cave_bat", "goblin_archer"],
		"miniboss": "cave_guardian", "miniboss_name": "The Cave Guardian",
		"reward_coins": 150, "reward_gxp": 100, "reward_xp": 70,
		"rare": "cave_crystal", "respawn_days": 2, "seed": 6101,
	},
	"sunken_ruins": {
		"name": "The Sunken Court", "rank": "C", "region": "ruins",
		"desc": "A drowned court of pale stone, held together by old seals.",
		"enemies": ["ruin_sentinel", "ruin_wraith", "goblin_archer"],
		"miniboss": "dungeon_warden", "miniboss_name": "Court Warden",
		"reward_coins": 430, "reward_gxp": 320, "reward_xp": 190,
		"rare": "ancient_relic", "respawn_days": 3, "seed": 6202,
	},
	"storm_barrow": {
		"name": "The Storm Barrow", "rank": "B", "region": "barrow",
		"desc": "A burial mound split by lightning, humming with something awake.",
		"enemies": ["barrow_wraith", "storm_champion", "ogre_brute"],
		"miniboss": "thunder_herald", "miniboss_name": "The Thunder Herald",
		"reward_coins": 780, "reward_gxp": 540, "reward_xp": 320,
		"rare": "wraith_essence", "respawn_days": 4, "seed": 6303,
	},
}

const CHEST_LOOT := {
	"common": {"wood": 0.5, "stone": 0.4, "herb": 0.4, "potion": 0.2},
	"rare": {"cave_crystal": 0.5, "ancient_relic": 0.35, "wraith_essence": 0.25,
		"potion": 0.4},
}

const EXAM_REWARD_COINS := 140


static func rank_index(letter: String) -> int:
	return maxi(0, RANK_ORDER.find(letter))


static func rank_letter(index: int) -> String:
	return RANK_ORDER[clampi(index, 0, RANK_ORDER.size() - 1)]


static func rank_info(index: int) -> Dictionary:
	return RANKS[clampi(index, 0, RANKS.size() - 1)]


static func quest_by_id(quest_id: String) -> Dictionary:
	for q: Dictionary in QUESTS:
		if String(q["id"]) == quest_id:
			return q
	return {}


static func quests_of_type(kind: String, rank_letter: String = "") -> Array:
	var out: Array = []
	var cap := rank_index(rank_letter) if rank_letter != "" else RANK_ORDER.size() - 1
	for q: Dictionary in QUESTS:
		if String(q.get("type", "")) != kind:
			continue
		if rank_index(String(q.get("rank", "F"))) > cap:
			continue
		out.append(q)
	return out


## Quest instance for the active log / board. Instances carry their own
## progress so a cancelled and re-accepted contract cannot keep old credit.
static func instance(def: Dictionary, instance_id: String = "") -> Dictionary:
	var q: Dictionary = def.duplicate(true)
	q["qid"] = instance_id if instance_id != "" else String(def.get("id", ""))
	q["progress"] = 0
	q["accepted_day"] = 0
	q["failed"] = false
	return q


static func title_by_id(title_id: String) -> Dictionary:
	for t: Dictionary in TITLES:
		if String(t["id"]) == title_id:
			return t
	return {}


static func achievement_by_id(ach_id: String) -> Dictionary:
	for a: Dictionary in ACHIEVEMENTS:
		if String(a["id"]) == ach_id:
			return a
	return {}


static func adventurer_by_id(npc_id: String) -> Dictionary:
	for a: Dictionary in ADVENTURERS:
		if String(a["id"]) == npc_id:
			return a
	return {}


## Deterministic daily rumour so every load of the same day agrees.
static func rumor_for_day(day: int) -> String:
	if RUMORS.is_empty():
		return ""
	return String(RUMORS[posmod(day * 7 + 3, RUMORS.size())])


static func rank_requirements(index: int) -> Dictionary:
	return rank_info(index)


## Objective text used by the HUD, the board and the tracker.
static func objective_text(q: Dictionary, progress: int = -1) -> String:
	var p := progress
	if p < 0:
		p = int(q.get("progress", 0))
	match String(q.get("objective", "hunt")):
		"hunt":
			return "Slay %s %d/%d" % [String(q.get("kind", "")).capitalize(),
				mini(p, int(q.get("target", 1))), int(q.get("target", 1))]
		"gather", "deliver":
			return "Collect %s %d/%d" % [ItemDB.display_name(String(q.get("item", ""))),
				mini(p, int(q.get("amount", 1))), int(q.get("amount", 1))]
		"clear":
			return "Clear %s%s" % [
				String(DUNGEONS.get(String(q.get("dungeon", "")), {}).get("name", "the dungeon")),
				"" if p > 0 else " (not yet cleared)"]
		"travel":
			return "Reach %s" % String(REGIONS.get(String(q.get("place", "eastwood")), "the marker"))
		"defend":
			return "Defend the village %d/%d" % [mini(p, int(q.get("target", 1))),
				int(q.get("target", 1))]
	return "Complete the contract"
