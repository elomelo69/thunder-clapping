class_name ItemDB
extends RefCounted
## Item catalogue, shop prices, tools, crop definitions and crafting recipes.
## Crop seeds, yields and their quality tiers are generated from CROPS so the
## data stays in one place.

## Growth stages, per-stage seconds, seed cost, base sell value and the seasons
## a crop thrives in. Off-season planting still grows, just slowly and poorly.
const CROPS := {
	"rice": {"name": "Rice", "stages": 4, "stage_time": 13.0, "seed_price": 14,
		"sell": 20, "seasons": ["spring", "summer"]},
	"wheat": {"name": "Wheat", "stages": 4, "stage_time": 12.0, "seed_price": 12,
		"sell": 18, "seasons": ["spring", "summer", "autumn"]},
	"potato": {"name": "Potato", "stages": 3, "stage_time": 14.0, "seed_price": 15,
		"sell": 23, "seasons": ["spring", "autumn"]},
	"carrot": {"name": "Carrot", "stages": 4, "stage_time": 12.0, "seed_price": 10,
		"sell": 16, "seasons": ["spring", "summer"]},
	"tomato": {"name": "Tomato", "stages": 4, "stage_time": 15.0, "seed_price": 18,
		"sell": 27, "seasons": ["summer"]},
	"cabbage": {"name": "Cabbage", "stages": 3, "stage_time": 16.0, "seed_price": 12,
		"sell": 24, "seasons": ["spring", "autumn"]},
	"onion": {"name": "Onion", "stages": 3, "stage_time": 13.0, "seed_price": 11,
		"sell": 19, "seasons": ["spring", "summer", "autumn"]},
	"pumpkin": {"name": "Pumpkin", "stages": 4, "stage_time": 20.0, "seed_price": 22,
		"sell": 42, "seasons": ["autumn"]},
	"moonbell": {"name": "Moonbell", "stages": 3, "stage_time": 24.0, "seed_price": 40,
		"sell": 80, "seasons": ["autumn"]},
}

const BASE_ITEMS := {
	"wood": {"name": "Wood", "buy": 12, "sell": 5, "kind": "resource"},
	"wood_fine": {"name": "Heartwood", "buy": 24, "sell": 11, "kind": "resource",
		"fine": true},
	"stone": {"name": "Stone", "buy": 14, "sell": 6, "kind": "resource"},
	"stone_fine": {"name": "Cut Stone", "buy": 28, "sell": 13, "kind": "resource",
		"fine": true},
	"fiber": {"name": "Fiber", "buy": 8, "sell": 3, "kind": "resource"},
	"fiber_fine": {"name": "Silk Fiber", "buy": 18, "sell": 8, "kind": "resource",
		"fine": true},
	"ore": {"name": "Iron Ore", "buy": 30, "sell": 14, "kind": "resource"},
	"ore_fine": {"name": "Rich Ore", "buy": 56, "sell": 27, "kind": "resource",
		"fine": true},
	"herb": {"name": "Wild Herb", "buy": 16, "sell": 8, "kind": "resource"},
	"mushroom": {"name": "Cave Mushroom", "buy": 14, "sell": 7, "kind": "resource"},
	"fish": {"name": "River Fish", "buy": 0, "sell": 18, "kind": "resource"},
	"trout": {"name": "Silver Trout", "buy": 0, "sell": 31, "kind": "resource"},
	"carp": {"name": "Mud Carp", "buy": 0, "sell": 24, "kind": "resource"},
	"firewood": {"name": "Firewood", "buy": 6, "sell": 3, "kind": "material"},
	"plank": {"name": "Plank", "buy": 26, "sell": 13, "kind": "material"},
	"flour": {"name": "Flour", "buy": 24, "sell": 12, "kind": "material"},
	"ingot": {"name": "Iron Ingot", "buy": 60, "sell": 32, "kind": "material"},
	"compost": {"name": "Compost", "buy": 18, "sell": 6, "kind": "material"},
	"feed": {"name": "Animal Feed", "buy": 12, "sell": 4, "kind": "material"},
	"egg": {"name": "Egg", "buy": 0, "sell": 14, "kind": "produce"},
	"milk": {"name": "Milk", "buy": 0, "sell": 22, "kind": "produce"},
	"cheese": {"name": "Goat Cheese", "buy": 0, "sell": 38, "kind": "produce"},
	"bread": {"name": "Fresh Bread", "buy": 26, "sell": 12, "kind": "consumable",
		"heal": 20.0},
	"stew": {"name": "Harvest Stew", "buy": 0, "sell": 42, "kind": "consumable",
		"heal": 55.0},
	"fish_soup": {"name": "Fish Soup", "buy": 0, "sell": 38, "kind": "consumable",
		"heal": 45.0},
	"pumpkin_pie": {"name": "Pumpkin Pie", "buy": 0, "sell": 62, "kind": "consumable",
		"heal": 65.0},
	"moon_tea": {"name": "Moonbell Tea", "buy": 0, "sell": 55, "kind": "consumable",
		"heal": 30.0, "stamina": 40.0},
	"potion": {"name": "Herbal Tonic", "buy": 40, "sell": 12, "kind": "consumable",
		"heal": 40.0},
	# Tools carry a power tier; gathering and tilling read it.
	"hoe": {"name": "Hoe", "buy": 0, "sell": 0, "kind": "tool", "power": 1},
	"iron_hoe": {"name": "Iron Hoe", "buy": 120, "sell": 40, "kind": "tool", "power": 2},
	"steel_hoe": {"name": "Steel Hoe", "buy": 0, "sell": 90, "kind": "tool", "power": 3},
	"water": {"name": "Watering Can", "buy": 0, "sell": 0, "kind": "tool", "power": 1},
	"iron_can": {"name": "Iron Watering Can", "buy": 140, "sell": 45, "kind": "tool",
		"power": 2},
	"axe": {"name": "Woodcutter's Axe", "buy": 0, "sell": 0, "kind": "tool", "power": 1},
	"iron_axe": {"name": "Iron Axe", "buy": 0, "sell": 55, "kind": "tool", "power": 2},
	"steel_axe": {"name": "Steel Axe", "buy": 0, "sell": 110, "kind": "tool", "power": 3},
	"pickaxe": {"name": "Pickaxe", "buy": 90, "sell": 30, "kind": "tool", "power": 1},
	"iron_pickaxe": {"name": "Iron Pickaxe", "buy": 0, "sell": 85, "kind": "tool",
		"power": 2},
	"fishing_rod": {"name": "Fishing Rod", "buy": 60, "sell": 20, "kind": "tool",
		"power": 1},
	"fine_rod": {"name": "Fine Rod", "buy": 0, "sell": 95, "kind": "tool", "power": 2},
	"sword": {"name": "Iron Sword", "buy": 0, "sell": 0, "kind": "weapon",
		"slot": "weapon", "attack": 6.0, "style": "sword"},
	"dagger": {"name": "Iron Dagger", "buy": 140, "sell": 55, "kind": "weapon",
		"slot": "weapon", "attack": 3.0, "style": "dagger"},
	"war_axe": {"name": "War Axe", "buy": 260, "sell": 95, "kind": "weapon",
		"slot": "weapon", "attack": 9.0, "style": "axe"},
	"spear": {"name": "Boar Spear", "buy": 320, "sell": 120, "kind": "weapon",
		"slot": "weapon", "attack": 7.0, "style": "spear"},
	"bow": {"name": "Hunter's Bow", "buy": 380, "sell": 140, "kind": "weapon",
		"slot": "weapon", "attack": 5.0, "style": "bow"},
	"steel_sword": {"name": "Steel Sword", "buy": 0, "sell": 210, "kind": "weapon",
		"slot": "weapon", "attack": 12.0, "style": "sword"},
	"leather_vest": {"name": "Leather Vest", "buy": 0, "sell": 18, "kind": "armor",
		"slot": "armor", "defense": 2.0},
	"iron_vest": {"name": "Iron Cuirass", "buy": 0, "sell": 70, "kind": "armor",
		"slot": "armor", "defense": 5.0},
	"goblin_fang": {"name": "Goblin Fang", "buy": 0, "sell": 9, "kind": "trophy"},
	"slime_gel": {"name": "Slime Gel", "buy": 0, "sell": 6, "kind": "trophy"},
	"ogre_horn": {"name": "Ogre Horn", "buy": 0, "sell": 28, "kind": "trophy"},
	"gorehorn_trophy": {"name": "Gorehorn's Horn", "buy": 0, "sell": 120,
		"kind": "trophy"},
	# Phase 6: dungeon and expedition materials. They feed the high-tier forge
	# recipes, so difficult missions are also how gear progression is paid for.
	"cave_crystal": {"name": "Cave Crystal", "buy": 0, "sell": 36,
		"kind": "material", "rare": true},
	"wraith_essence": {"name": "Wraith Essence", "buy": 0, "sell": 48,
		"kind": "material", "rare": true},
	"ancient_relic": {"name": "Ancient Relic", "buy": 0, "sell": 55,
		"kind": "material", "rare": true},
	"ruins_tablet": {"name": "Ruins Tablet", "buy": 0, "sell": 70,
		"kind": "material", "rare": true},
	"beast_hide": {"name": "Beast Hide", "buy": 0, "sell": 22, "kind": "material"},
	"venom_sac": {"name": "Venom Sac", "buy": 0, "sell": 26, "kind": "material"},
	"thunder_core": {"name": "Thunder Core", "buy": 0, "sell": 140,
		"kind": "material", "rare": true},
	# Rare equipment: only craftable from monster drops and dungeon finds.
	"fang_dagger": {"name": "Fang Dagger", "buy": 0, "sell": 90, "kind": "weapon",
		"slot": "weapon", "attack": 5.5, "style": "dagger", "rare": true},
	"bone_spear": {"name": "Bone Spear", "buy": 0, "sell": 150, "kind": "weapon",
		"slot": "weapon", "attack": 10.0, "style": "spear", "rare": true},
	"guild_blade": {"name": "Guild Blade", "buy": 0, "sell": 230, "kind": "weapon",
		"slot": "weapon", "attack": 11.0, "style": "sword", "rare": true},
	"wraith_blade": {"name": "Wraith Blade", "buy": 0, "sell": 320, "kind": "weapon",
		"slot": "weapon", "attack": 14.0, "style": "sword", "rare": true},
	"crystal_vest": {"name": "Crystal Vest", "buy": 0, "sell": 210, "kind": "armor",
		"slot": "armor", "defense": 7.0, "rare": true},
	"expedition_cloak": {"name": "Expedition Cloak", "buy": 0, "sell": 120,
		"kind": "armor", "slot": "armor", "defense": 4.0, "rare": true},
	# Phase 7: regional materials from the far roads and the gear they forge.
	"bog_pearl": {"name": "Bog Pearl", "buy": 0, "sell": 42,
		"kind": "material", "rare": true},
	"frost_shard": {"name": "Frost Shard", "buy": 0, "sell": 46,
		"kind": "material", "rare": true},
	"ember_core": {"name": "Ember Core", "buy": 0, "sell": 50,
		"kind": "material", "rare": true},
	"rune_fragment": {"name": "Rune Fragment", "buy": 0, "sell": 64,
		"kind": "material", "rare": true},
	"capital_seal": {"name": "Capital Seal", "buy": 0, "sell": 78,
		"kind": "material", "rare": true},
	"stormfang": {"name": "Stormfang", "buy": 0, "sell": 360, "kind": "weapon",
		"slot": "weapon", "attack": 15.5, "style": "sword", "rare": true},
	"wayfarer_coat": {"name": "Wayfarer Coat", "buy": 0, "sell": 220,
		"kind": "armor", "slot": "armor", "defense": 6.0, "rare": true},
}

## Combat styles. Every weapon maps to one of these profiles; fists are the
## baseline so an unequipped Ashraful can still fight, badly.
const STYLES := {
	"fist": {"name": "Fists", "damage": 1.0, "stamina": 5.0, "reach": 24.0,
		"radius": 13.0, "knockback": 120.0, "combo": 3, "crit": 0.0,
		"speed": 1.0, "anim": "punch", "ranged": false, "range": 0.0},
	"sword": {"name": "Sword", "damage": 1.18, "stamina": 6.0, "reach": 27.0,
		"radius": 14.0, "knockback": 155.0, "combo": 3, "crit": 0.03,
		"speed": 1.0, "anim": "punch", "ranged": false, "range": 0.0},
	"dagger": {"name": "Dagger", "damage": 0.72, "stamina": 3.2, "reach": 21.0,
		"radius": 11.0, "knockback": 80.0, "combo": 4, "crit": 0.14,
		"speed": 1.45, "anim": "punch", "ranged": false, "range": 0.0},
	"axe": {"name": "War Axe", "damage": 1.55, "stamina": 10.0, "reach": 29.0,
		"radius": 18.0, "knockback": 290.0, "combo": 2, "crit": 0.02,
		"speed": 0.72, "anim": "chop", "ranged": false, "range": 0.0},
	"spear": {"name": "Spear", "damage": 1.1, "stamina": 6.5, "reach": 48.0,
		"radius": 9.0, "knockback": 180.0, "combo": 2, "crit": 0.05,
		"speed": 0.9, "anim": "punch", "ranged": false, "range": 0.0},
	"bow": {"name": "Bow", "damage": 1.0, "stamina": 7.0, "reach": 0.0,
		"radius": 0.0, "knockback": 60.0, "combo": 1, "crit": 0.06,
		"speed": 0.8, "anim": "shoot", "ranged": true, "range": 300.0},
}

## Station recipes. "level" gates a recipe behind crafting experience so the
## workbench, kitchen and forge open up over a run.
const RECIPES := [
	# Workbench: processing, tools and simple gear.
	{"id": "firewood", "name": "Split Firewood", "station": "workbench", "level": 1,
	 "cost": {"wood": 1}, "out": 3, "desc": "Three bundles of fuel for the kitchen."},
	{"id": "plank", "name": "Saw Plank", "station": "workbench", "level": 1,
	 "cost": {"wood": 2}, "out": 1, "desc": "Straight timber for tools and repairs."},
	{"id": "flour", "name": "Mill Flour", "station": "workbench", "level": 1,
	 "cost": {"crop_wheat": 2}, "out": 1, "desc": "Stone-ground wheat for the kitchen."},
	{"id": "feed", "name": "Mix Animal Feed", "station": "workbench", "level": 1,
	 "cost": {"crop_wheat": 1}, "out": 3, "desc": "Enough feed for one animal day."},
	{"id": "compost", "name": "Heap Compost", "station": "workbench", "level": 1,
	 "cost": {"fiber": 3, "mushroom": 1}, "out": 2,
	 "desc": "Rich fertilizer: faster growth and better crops."},
	{"id": "potion", "name": "Brew Herbal Tonic", "station": "workbench", "level": 1,
	 "cost": {"fiber": 2, "crop_cabbage": 1}, "out": 1, "desc": "Restores 40 health."},
	{"id": "iron_axe", "name": "Forge Iron Axe", "station": "workbench", "level": 1,
	 "cost": {"wood": 3, "stone": 2, "ore": 1}, "out": 1,
	 "desc": "Chops trees in one fewer swing."},
	{"id": "iron_hoe", "name": "Forge Iron Hoe", "station": "workbench", "level": 2,
	 "cost": {"wood": 2, "ore": 2}, "out": 1,
	 "desc": "Tills deeper soil: better crop quality."},
	{"id": "iron_can", "name": "Forge Iron Can", "station": "workbench", "level": 2,
	 "cost": {"ore": 2, "fiber": 2}, "out": 1, "desc": "Watering holds for two days."},
	{"id": "pickaxe", "name": "Forge Pickaxe", "station": "workbench", "level": 1,
	 "cost": {"wood": 2, "stone": 3}, "out": 1, "desc": "Mines rock in fewer swings."},
	{"id": "fishing_rod", "name": "Whittle Fishing Rod", "station": "workbench",
	 "level": 1, "cost": {"wood": 3, "fiber": 3}, "out": 1,
	 "desc": "Cast for river fish at the pond."},
	{"id": "sword", "name": "Forge Iron Sword", "station": "workbench", "level": 2,
	 "cost": {"wood": 2, "stone": 3, "ore": 2}, "out": 1, "desc": "A real blade: +6 attack."},
	{"id": "leather_vest", "name": "Stitch Leather Vest", "station": "workbench",
	 "level": 1, "cost": {"fiber": 4, "wood": 2}, "out": 1,
	 "desc": "Sturdy hide: +2 defence while equipped."},
	{"id": "dagger", "name": "Forge Iron Dagger", "station": "workbench", "level": 2,
	 "cost": {"wood": 1, "ore": 2, "fiber": 2}, "out": 1,
	 "desc": "Fast four-hit flurry with a high critical chance."},
	{"id": "war_axe", "name": "Forge War Axe", "station": "workbench", "level": 3,
	 "cost": {"wood": 4, "stone": 3, "ore": 3}, "out": 1,
	 "desc": "Slow, wide, and heavy. Two-hit cleave."},
	{"id": "spear", "name": "Forge Boar Spear", "station": "workbench", "level": 3,
	 "cost": {"wood": 5, "fiber": 3, "ore": 3}, "out": 1,
	 "desc": "Long thrust that outranges most monsters."},
	{"id": "bow", "name": "Till Hunter's Bow", "station": "workbench", "level": 3,
	 "cost": {"wood": 6, "fiber": 5, "ore": 1}, "out": 1,
	 "desc": "Fires arrows. Costs stamina per shot."},
	# Kitchen: flour, crops, fish and animal produce become meals.
	{"id": "bread", "name": "Bake Bread", "station": "kitchen", "level": 1,
	 "cost": {"flour": 2, "firewood": 1}, "out": 2, "desc": "Hearty bread. Heals 20."},
	{"id": "stew", "name": "Cook Harvest Stew", "station": "kitchen", "level": 1,
	 "cost": {"crop_potato": 1, "crop_carrot": 1, "crop_onion": 1}, "out": 1,
	 "desc": "A full meal. Heals 55."},
	{"id": "fish_soup", "name": "Simmer Fish Soup", "station": "kitchen", "level": 2,
	 "cost": {"fish": 1, "crop_onion": 1, "herb": 1}, "out": 1,
	 "desc": "Warm and restoring. Heals 45."},
	{"id": "pumpkin_pie", "name": "Bake Pumpkin Pie", "station": "kitchen", "level": 3,
	 "cost": {"crop_pumpkin": 1, "flour": 2, "egg": 1}, "out": 1,
	 "desc": "A festival treat. Heals 65."},
	{"id": "moon_tea", "name": "Steep Moonbell Tea", "station": "kitchen", "level": 2,
	 "cost": {"crop_moonbell": 1, "herb": 2}, "out": 1,
	 "desc": "Calming tea. Heals 30 and restores stamina."},
	# Forge: ingots and the advanced gear that needs them.
	{"id": "ingot", "name": "Smelt Iron Ingot", "station": "forge", "level": 1,
	 "cost": {"ore": 2, "firewood": 1}, "out": 1, "desc": "Refined metal for smithing."},
	{"id": "iron_vest", "name": "Forge Iron Cuirass", "station": "forge", "level": 2,
	 "cost": {"ingot": 4, "fiber": 2}, "out": 1, "desc": "Forged plate: +5 defence."},
	{"id": "iron_pickaxe", "name": "Forge Iron Pickaxe", "station": "forge",
	 "level": 2, "cost": {"ingot": 2, "wood": 2}, "out": 1,
	 "desc": "Cracks rock in one swing and finds richer ore."},
	{"id": "steel_axe", "name": "Forge Steel Axe", "station": "forge", "level": 3,
	 "cost": {"ingot": 3, "plank": 2}, "out": 1, "desc": "Fells a tree in one swing."},
	{"id": "steel_hoe", "name": "Forge Steel Hoe", "station": "forge", "level": 3,
	 "cost": {"ingot": 2, "plank": 1}, "out": 1, "desc": "The finest soil, every time."},
	{"id": "fine_rod", "name": "Build Fine Rod", "station": "forge", "level": 3,
	 "cost": {"ingot": 1, "fiber_fine": 2, "plank": 1}, "out": 1,
	 "desc": "Land silver trout more often."},
	{"id": "steel_sword", "name": "Forge Steel Sword", "station": "forge", "level": 4,
	 "cost": {"ingot": 5, "plank": 2, "firewood": 2}, "out": 1,
	 "desc": "A masterwork blade: +12 attack."},
	# Phase 6: monster-drop smithing. These recipes are the bridge between
	# hunting dangerous ranks and surviving them.
	{"id": "fang_dagger", "name": "Bone the Fang Dagger", "station": "workbench",
	 "level": 3, "cost": {"goblin_fang": 4, "plank": 1, "fiber": 2}, "out": 1,
	 "desc": "A quick, cruel blade: +5 attack, four-hit flurry."},
	{"id": "expedition_cloak", "name": "Stitch Expedition Cloak", "station": "workbench",
	 "level": 3, "cost": {"beast_hide": 3, "fiber_fine": 3}, "out": 1,
	 "desc": "Light travel gear: +4 defence for long expeditions."},
	{"id": "bone_spear", "name": "Bone the Ogre Spear", "station": "forge", "level": 3,
	 "cost": {"ogre_horn": 2, "plank": 2, "fiber_fine": 2}, "out": 1,
	 "desc": "A reach weapon cut from ogre horn: +10 attack."},
	{"id": "guild_blade", "name": "Forge Guild Blade", "station": "forge", "level": 4,
	 "cost": {"ingot": 4, "cave_crystal": 2, "plank": 2}, "out": 1,
	 "desc": "The guild's mark on good steel: +11 attack."},
	{"id": "crystal_vest", "name": "Forge Crystal Vest", "station": "forge", "level": 4,
	 "cost": {"cave_crystal": 3, "ingot": 3, "fiber_fine": 2}, "out": 1,
	 "desc": "Crystal-lattice plate: +7 defence."},
	{"id": "wraith_blade", "name": "Forge Wraith Blade", "station": "forge", "level": 5,
	 "cost": {"wraith_essence": 3, "ingot": 5, "ancient_relic": 1}, "out": 1,
	 "desc": "A blade that hums near the dead: +14 attack."},
	# Phase 7: the far regions pay for the last tier of gear. Stormfang is the
	# reward for surviving Frostveil and Thunder cores, not for farming slimes.
	{"id": "wayfarer_coat", "name": "Stitch Wayfarer Coat", "station": "workbench",
	 "level": 4, "cost": {"beast_hide": 4, "ember_core": 1, "fiber_fine": 3},
	 "out": 1, "desc": "Ash-cured travel leather: +6 defence."},
	{"id": "stormfang", "name": "Forge Stormfang", "station": "forge", "level": 6,
	 "cost": {"thunder_core": 1, "frost_shard": 2, "ingot": 4}, "out": 1,
	 "desc": "Storm iron that answers the weather: +15 attack."},
]

const STATION_NAMES := {"workbench": "Workbench", "kitchen": "Kitchen",
	"forge": "Forge"}

static var ITEMS: Dictionary = {}


static func _static_init() -> void:
	ITEMS = BASE_ITEMS.duplicate(true)
	for crop_id: String in CROPS:
		var crop: Dictionary = CROPS[crop_id]
		var label := String(crop["name"])
		var seed_id := "seed_%s" % crop_id
		var yield_id := "crop_%s" % crop_id
		ITEMS[seed_id] = {"name": "%s Seeds" % label, "buy": int(crop["seed_price"]),
			"sell": maxi(1, int(round(float(crop["seed_price"]) * 0.35))),
			"kind": "seed", "crop": crop_id}
		ITEMS[yield_id] = {"name": label, "buy": 0, "sell": int(crop["sell"]),
			"kind": "crop", "crop": crop_id, "quality": 0}
		ITEMS[yield_id + "_fine"] = {"name": "Fine %s" % label, "buy": 0,
			"sell": int(round(float(crop["sell"]) * 1.55)), "kind": "crop",
			"crop": crop_id, "quality": 1}
		ITEMS[yield_id + "_prime"] = {"name": "Prime %s" % label, "buy": 0,
			"sell": int(round(float(crop["sell"]) * 2.1)), "kind": "crop",
			"crop": crop_id, "quality": 2}


static func style_for(style: String) -> Dictionary:
	return STYLES.get(style, STYLES["fist"])


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {"name": id, "buy": 0, "sell": 0, "kind": "misc"})


static func display_name(id: String) -> String:
	return String(get_item(id).get("name", id))


static func icon(id: String) -> Texture2D:
	var path := "res://assets/art/ui/items/%s.png" % id
	if ResourceLoader.exists(path):
		return load(path)
	return null


static func sell_price(id: String) -> int:
	return int(get_item(id).get("sell", 0))


static func buy_price(id: String) -> int:
	return int(get_item(id).get("buy", 0))


static func is_crop_seed(id: String) -> bool:
	return String(get_item(id).get("kind", "")) == "seed"


static func crop_of(id: String) -> String:
	return String(get_item(id).get("crop", ""))


static func quality_of(id: String) -> int:
	return int(get_item(id).get("quality", 0))


static func recipes_for(station: String) -> Array:
	var out: Array = []
	for recipe: Dictionary in RECIPES:
		if String(recipe.get("station", "workbench")) == station:
			out.append(recipe)
	return out


static func recipe_by_id(recipe_id: String) -> Dictionary:
	for recipe: Dictionary in RECIPES:
		if String(recipe["id"]) == recipe_id:
			return recipe
	return {}
