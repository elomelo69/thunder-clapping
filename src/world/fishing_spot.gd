class_name FishingSpot
extends Area2D
## A quiet stretch of the pond. Cast with a rod; better rods and kind weather
## land better fish. The spot rests for a few seconds between casts.

var spot_id := ""
var cooldown := 0.0
var _bobber := Vector2.ZERO
var _time := 0.0
var _catch_flash := 0.0

const CATCH_TABLE := {
	"clear": ["fish", "fish", "carp", "trout"],
	"rain": ["fish", "carp", "carp", "trout"],
	"storm": ["carp", "carp", "trout", "trout"],
	"fog": ["fish", "trout", "trout", "trout"],
}


func _ready() -> void:
	add_to_group("fishing")
	collision_layer = 128
	collision_mask = 0
	monitoring = false
	monitorable = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 26.0
	shape.shape = circle
	add_child(shape)
	z_index = 2


func get_prompt(_player: Node) -> String:
	if cooldown > 0.0:
		return "The water settles..."
	if not Game.has_tool("fishing"):
		return "Need a fishing rod"
	return "Cast line (rod %d)" % Game.tool_power("fishing")


func interact(player: Node) -> void:
	if cooldown > 0.0:
		Game.notify("Wait for the water to settle.")
		return
	if not Game.has_tool("fishing"):
		Game.notify("Craft or buy a fishing rod first.")
		Audio.play_sfx("ui_back", 0.05, 0.6)
		return
	if player is Player:
		(player as Player).swing_at(global_position, "interact")
	cooldown = 6.0
	var table: Array = CATCH_TABLE.get(Game.weather, CATCH_TABLE["clear"])
	var roll: String = table[randi_range(0, table.size() - 1)]
	var power := Game.tool_power("fishing")
	if power >= 2 and randf() < 0.35:
		roll = "trout"
	if Game.crop_in_season("moonbell") and randf() < 0.12:
		roll = "trout"
	Game.add_item(roll, 1)
	Audio.play_sfx("fish", 0.1, 0.7)
	Game.add_xp(5 + power * 2)
	_catch_flash = 0.6
	Audio.play_sfx("pickup", 0.08, 0.8)
	CombatFX.effect(get_parent(), global_position, "dust")
	CombatFX.popup(get_parent(), global_position - Vector2(0, 34),
		"+%s" % ItemDB.display_name(roll), UITheme.GREEN)
	Game.notify("Caught %s!" % ItemDB.display_name(roll))


func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	_catch_flash = maxf(0.0, _catch_flash - delta)
	_time += delta
	queue_redraw()


func _draw() -> void:
	# A tiny bobber with a lazy ripple: no extra art dependency.
	var bob := Vector2(0, -8 + sin(_time * 2.2) * 1.5)
	draw_circle(Vector2(0, 2), 10.0, Color(0.55, 0.78, 0.86, 0.10))
	draw_circle(Vector2(0, 2), 6.0, Color(0.62, 0.84, 0.9, 0.12))
	draw_line(bob, bob + Vector2(0, -4), Color(0.9, 0.9, 0.86, 0.9), 1.0)
	draw_circle(bob, 2.4, Color(0.92, 0.28, 0.24, 1.0))
	draw_circle(bob + Vector2(0, -1), 1.2, Color(0.98, 0.96, 0.9, 1.0))
	if _catch_flash > 0.0:
		var a := _catch_flash / 0.6
		draw_arc(Vector2(0, 2), 14.0 * (1.0 - a) + 4.0, 0.0, TAU, 16,
			Color(0.85, 0.95, 1.0, a * 0.8), 1.0)
