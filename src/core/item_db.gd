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
		"slot": "weapon", "attack": 6.0},
	"leather_vest": {"name": "Leather Vest", "buy": 0, "sell": 18, "kind": "armor",
		"slot": "armor", "defense": 2.0},
	"goblin_fang": {"name": "Goblin Fang", "buy": 0, "sell": 9, "kind": "trophy"},
	"slime_gel": {"name": "Slime Gel", "buy": 0, "sell": 6, "kind": "trophy"},
	"ogre_horn": {"name": "Ogre Horn", "buy": 0, "sell": 28, "kind": "trophy"},
	"gorehorn_trophy": {"name": "Gorehorn's Horn", "buy": 0, "sell": 120, "kind": "trophy"},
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
]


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
