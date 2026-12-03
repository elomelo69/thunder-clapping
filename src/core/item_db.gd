class_name ItemDB
extends RefCounted
## Item catalogue, shop prices and crafting recipes.

const ITEMS := {
	"wood": {"name": "Wood", "buy": 12, "sell": 5, "kind": "resource"},
	"stone": {"name": "Stone", "buy": 14, "sell": 6, "kind": "resource"},
	"fiber": {"name": "Fiber", "buy": 8, "sell": 3, "kind": "resource"},
	"ore": {"name": "Iron Ore", "buy": 30, "sell": 14, "kind": "resource"},
	"crop_rice": {"name": "Rice", "buy": 0, "sell": 20, "kind": "crop"},
	"crop_carrot": {"name": "Carrots", "buy": 0, "sell": 16, "kind": "crop"},
	"crop_cabbage": {"name": "Cabbage", "buy": 0, "sell": 24, "kind": "crop"},
	"seed_rice": {"name": "Rice Seeds", "buy": 14, "sell": 5, "kind": "seed", "crop": "rice"},
	"seed_carrot": {"name": "Carrot Seeds", "buy": 10, "sell": 4, "kind": "seed", "crop": "carrot"},
	"seed_cabbage": {"name": "Cabbage Seeds", "buy": 12, "sell": 4, "kind": "seed", "crop": "cabbage"},
	"potion": {"name": "Herbal Tonic", "buy": 40, "sell": 12, "kind": "consumable", "heal": 40.0},
	"hoe": {"name": "Hoe", "buy": 0, "sell": 0, "kind": "tool"},
	"water": {"name": "Watering Can", "buy": 0, "sell": 0, "kind": "tool"},
	"axe": {"name": "Woodcutter's Axe", "buy": 0, "sell": 0, "kind": "tool", "power": 1},
	"iron_axe": {"name": "Iron Axe", "buy": 0, "sell": 0, "kind": "tool", "power": 2},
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
	"leather_vest": {"name": "Leather Vest", "buy": 0, "sell": 18, "kind": "armor",
		"slot": "armor", "defense": 2.0},
	"iron_vest": {"name": "Iron Cuirass", "buy": 0, "sell": 70, "kind": "armor",
		"slot": "armor", "defense": 5.0},
	"goblin_fang": {"name": "Goblin Fang", "buy": 0, "sell": 9, "kind": "trophy"},
	"slime_gel": {"name": "Slime Gel", "buy": 0, "sell": 6, "kind": "trophy"},
	"ogre_horn": {"name": "Ogre Horn", "buy": 0, "sell": 28, "kind": "trophy"},
	"gorehorn_trophy": {"name": "Gorehorn's Horn", "buy": 0, "sell": 120, "kind": "trophy"},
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

const CROPS := {
	"rice": {"seed": "seed_rice", "yield": "crop_rice", "stages": 4, "name": "Rice"},
	"carrot": {"seed": "seed_carrot", "yield": "crop_carrot", "stages": 4, "name": "Carrot"},
	"cabbage": {"seed": "seed_cabbage", "yield": "crop_cabbage", "stages": 3, "name": "Cabbage"},
}

const RECIPES := [
	{"id": "iron_axe", "name": "Iron Axe", "cost": {"wood": 3, "stone": 2, "ore": 1},
	 "desc": "Chops trees in one fewer swing."},
	{"id": "sword", "name": "Iron Sword", "cost": {"wood": 2, "stone": 3, "ore": 2},
	 "desc": "A real blade: +6 attack."},
	{"id": "potion", "name": "Herbal Tonic", "cost": {"fiber": 2, "crop_cabbage": 1},
	 "desc": "Restores 40 health."},
	{"id": "leather_vest", "name": "Leather Vest", "cost": {"fiber": 4, "wood": 2},
	 "desc": "Sturdy hide: +2 defence while equipped."},
	{"id": "dagger", "name": "Iron Dagger", "cost": {"wood": 1, "ore": 2, "fiber": 2},
	 "desc": "Fast four-hit flurry with a high critical chance."},
	{"id": "war_axe", "name": "War Axe", "cost": {"wood": 4, "stone": 3, "ore": 3},
	 "desc": "Slow, wide, and heavy. Two-hit cleave."},
	{"id": "spear", "name": "Boar Spear", "cost": {"wood": 5, "fiber": 3, "ore": 3},
	 "desc": "Long thrust that outranges most monsters."},
	{"id": "bow", "name": "Hunter's Bow", "cost": {"wood": 6, "fiber": 5, "ore": 1},
	 "desc": "Fires arrows. Costs stamina per shot."},
	{"id": "iron_vest", "name": "Iron Cuirass", "cost": {"ore": 6, "stone": 2, "fiber": 2},
	 "desc": "Forged plate: +5 defence."},
]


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
