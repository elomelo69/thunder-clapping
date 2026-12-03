class_name VillageMarket
extends RefCounted
## Village price model: base prices, merchant stock, supply/demand heat and the
## daily orders board. Pure functions so the economy can be tested headlessly.
##
## Heat rises when the player buys an item and falls when they flood the stall
## with it. It decays by half each day, which makes hoarding-and-dumping a real
## trade-off instead of an infinite-money loop.

const HEAT_MIN := -0.35
const HEAT_MAX := 0.45

## Restock ceiling per item. Only these items are sold by Rafi.
const STOCK := {
	"seed_rice": 10, "seed_wheat": 10, "seed_potato": 8, "seed_carrot": 10,
	"seed_tomato": 6, "seed_cabbage": 8, "seed_onion": 8, "seed_pumpkin": 5,
	"seed_moonbell": 3,
	"compost": 5, "feed": 10, "potion": 3, "bread": 4,
	"wood": 20, "stone": 15, "fiber": 20, "herb": 3, "mushroom": 3,
	"firewood": 12, "plank": 4, "flour": 6, "ingot": 2,
	"hoe": 1, "iron_hoe": 1, "water": 1, "iron_can": 1,
	"axe": 1, "pickaxe": 1, "fishing_rod": 1, "bow": 1,
}

const ORDER_POOL := [
	"crop_rice", "crop_wheat", "crop_potato", "crop_carrot", "crop_tomato",
	"crop_cabbage", "crop_onion", "crop_pumpkin", "crop_rice_fine",
	"crop_wheat_fine", "crop_tomato_fine", "crop_pumpkin_prime",
	"crop_moonbell", "fish", "trout", "egg", "milk", "cheese", "flour",
	"firewood", "plank", "bread", "stew",
]


static func ensure(market: Dictionary) -> void:
	if not market.has("stock") or typeof(market["stock"]) != TYPE_DICTIONARY:
		market["stock"] = {}
	if not market.has("heat") or typeof(market["heat"]) != TYPE_DICTIONARY:
		market["heat"] = {}
	for id: String in STOCK:
		if not market["stock"].has(id):
			market["stock"][id] = int(STOCK[id])
		if not market["heat"].has(id):
			market["heat"][id] = 0.0


static func shop_items() -> Array[String]:
	var ids: Array[String] = []
	for id: String in STOCK:
		ids.append(id)
	ids.sort()
	return ids


static func base_stock(id: String) -> int:
	return int(STOCK.get(id, 0))


static func heat(market: Dictionary, id: String) -> float:
	ensure(market)
	return clampf(float(market["heat"].get(id, 0.0)), HEAT_MIN, HEAT_MAX)


static func buy_price(market: Dictionary, id: String) -> int:
	var base := ItemDB.buy_price(id)
	if base <= 0:
		return 0
	var h := heat(market, id)
	return maxi(1, int(ceil(float(base) * (1.0 + h))))


static func sell_price(market: Dictionary, id: String) -> int:
	var base := ItemDB.sell_price(id)
	if base <= 0:
		return 0
	var h := heat(market, id)
	return maxi(1, int(floor(float(base) * (1.0 + h * 0.7))))


static func note_buy(market: Dictionary, id: String, qty: int) -> void:
	ensure(market)
	market["heat"][id] = clampf(heat(market, id) + 0.018 * float(maxi(1, qty)),
		HEAT_MIN, HEAT_MAX)


static func note_sell(market: Dictionary, id: String, qty: int) -> void:
	ensure(market)
	market["heat"][id] = clampf(heat(market, id) - 0.028 * float(maxi(1, qty)),
		HEAT_MIN, HEAT_MAX)


static func restock(market: Dictionary) -> void:
	ensure(market)
	for id: String in STOCK:
		var cap := int(STOCK[id])
		var current := int(market["stock"].get(id, 0))
		# Restock to the ceiling, but only half the gap per day so a buying
		# spree still leaves the stall thin for a while.
		market["stock"][id] = mini(cap, current + maxi(1, int(ceil(float(cap - current) * 0.6))))
	for id: String in market["heat"]:
		market["heat"][id] = float(market["heat"][id]) * 0.5


static func build_orders(day: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7013 + day * 977
	var orders: Array = []
	var used: Dictionary = {}
	while orders.size() < 2:
		var id: String = ORDER_POOL[rng.randi_range(0, ORDER_POOL.size() - 1)]
		if used.has(id):
			continue
		used[id] = true
		var base := maxi(2, ItemDB.sell_price(id))
		var amount := rng.randi_range(2, 5)
		var reward := int(round(float(base) * float(amount) * 1.55))
		orders.append({
			"id": "order_%d_%d" % [day, orders.size()],
			"item": id,
			"amount": amount,
			"coins": reward,
			"gxp": 8 + amount * 2,
			"title": "Daily order: %d %s" % [amount, ItemDB.display_name(id)],
			"done": false,
		})
	return orders
