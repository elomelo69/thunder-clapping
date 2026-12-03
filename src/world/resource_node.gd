class_name ResourceNode
extends StaticBody2D
## Choppable tree, mineable rock or gatherable bush. Reusable in forest regions.

signal gathered(resource: String, amount: int)

enum Kind { TREE, ROCK, BUSH }

const DATA := {
	Kind.TREE: {"hp": 4, "prompt": "Chop tree", "respawn": 95.0, "prop": "tree"},
	Kind.ROCK: {"hp": 3, "prompt": "Break rock", "respawn": 75.0, "prop": "rock_mid"},
	Kind.BUSH: {"hp": 1, "prompt": "Gather fibers", "respawn": 45.0, "prop": "bush"},
}

var kind: Kind = Kind.TREE
var hp := 4
var max_hp := 4
var depleted := false
var respawn_left := 0.0
var variant := 0
var _art: Node2D
var _base_art_pos := Vector2.ZERO

@onready var shape: CollisionShape2D = $CollisionShape2D
@onready var zone: InteractZone = $InteractZone
@onready var shadow: Sprite2D = $Shadow


func setup(resource_kind: Kind, art_variant: int = 0) -> void:
	kind = resource_kind
	variant = art_variant
	var d: Dictionary = DATA[kind]
	max_hp = int(d["hp"])
	hp = max_hp


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var d: Dictionary = DATA[kind]
	var prop := String(d["prop"])
	var meta := PropArt.info(prop)
	_art = PropArt.make_node(prop, variant)
	if kind == Kind.TREE and _art is AnimatedSprite2D:
		(_art as AnimatedSprite2D).speed_scale = randf_range(0.7, 1.15)
	add_child(_art)
	_base_art_pos = _art.position
	_add_occluder(meta)
	var col: Array = meta.get("collision", [16, 10, 0, -4])
	var box := shape.shape as RectangleShape2D
	if box == null:
		box = RectangleShape2D.new()
		shape.shape = box
	box.size = Vector2(float(col[0]), float(col[1]))
	shape.position = Vector2(float(col[2]), float(col[3]))
	zone.used.connect(interact)
	zone.prompt = String(d["prompt"])
	shadow.scale = Vector2(1.0, 0.8) * clampf(float(col[0]) / 26.0, 0.7, 2.4)


func _add_occluder(meta: Dictionary) -> void:
	if not bool(meta.get("occluder", false)):
		return
	var occ := LightOccluder2D.new()
	var poly := OccluderPolygon2D.new()
	var col: Array = meta.get("collision", [16, 10, 0, -4])
	var w := float(col[0]) * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-w, float(col[3]) + float(col[1])),
		Vector2(w, float(col[3]) + float(col[1])),
		Vector2(w, float(col[3]) - float(col[1])),
		Vector2(-w, float(col[3]) - float(col[1])),
	])
	occ.occluder = poly
	occ.position = Vector2(0, -10)
	add_child(occ)


func _process(delta: float) -> void:
	if depleted:
		respawn_left -= delta
		if respawn_left <= 0.0:
			_respawn()


func get_prompt(_player: Node) -> String:
	if depleted:
		return ""
	if kind == Kind.TREE and Game.item_count("axe") <= 0 and Game.item_count("iron_axe") <= 0:
		return "Need an axe"
	return String(DATA[kind]["prompt"])


func interact(player: Node) -> void:
	if depleted:
		return
	if kind == Kind.TREE and Game.item_count("axe") <= 0 and Game.item_count("iron_axe") <= 0:
		Game.notify("You need an axe to chop trees.")
		Audio.play_sfx("ui_back", 0.05, 0.6)
		return
	if player is Player:
		(player as Player).swing_at(global_position + Vector2(0, -10),
			"chop" if kind == Kind.TREE else "hoe")
	var power := 1
	if Game.item_count("iron_axe") > 0:
		power = 2
	hp -= power
	Audio.play_sfx("punch_heavy" if kind == Kind.TREE else "kick", 0.12, 0.55)
	CombatFX.effect(get_parent(), global_position + Vector2(0, -20), "dust")
	CombatFX.popup(get_parent(), global_position + Vector2(0, -34),
		"%d/%d" % [maxi(0, hp), max_hp], UITheme.MUTED)
	var tw := create_tween()
	tw.tween_property(_art, "position:x", _base_art_pos.x + 3.0, 0.05)
	tw.tween_property(_art, "position:x", _base_art_pos.x - 2.0, 0.05)
	tw.tween_property(_art, "position:x", _base_art_pos.x, 0.06)
	if hp <= 0:
		_deplete()


func _deplete() -> void:
	depleted = true
	respawn_left = float(DATA[kind]["respawn"])
	shape.set_deferred("disabled", true)
	zone.enabled = false
	var amount := 0
	match kind:
		Kind.TREE:
			amount = 3
			Game.add_item("wood", amount)
			if randf() < 0.35:
				Game.add_item("fiber", 1)
		Kind.ROCK:
			amount = 2
			Game.add_item("stone", amount)
			if randf() < 0.3:
				Game.add_item("ore", 1)
		Kind.BUSH:
			amount = 2
			Game.add_item("fiber", amount)
			if randf() < 0.25:
				Game.add_item("wood", 1)
	Game.add_xp(4)
	gathered.emit(String(DATA[kind]["prop"]), amount)
	CombatFX.popup(get_parent(), global_position + Vector2(0, -40),
		"+%d %s" % [amount, _resource_label()], UITheme.GREEN)
	var tw := create_tween()
	tw.tween_property(_art, "modulate:a", 0.28, 0.25)
	if kind == Kind.TREE:
		var stump := PropArt.make_node("stump")
		stump.name = "Stump"
		add_child(stump)
		_art.queue_free()
		_art = stump
		_base_art_pos = stump.position


func _respawn() -> void:
	depleted = false
	shape.set_deferred("disabled", false)
	zone.enabled = true
	if _art != null:
		_art.queue_free()
	var d: Dictionary = DATA[kind]
	_art = PropArt.make_node(String(d["prop"]), variant)
	add_child(_art)
	_base_art_pos = _art.position
	_art.modulate.a = 0.0
	create_tween().tween_property(_art, "modulate:a", 1.0, 0.4)


func _resource_label() -> String:
	match kind:
		Kind.TREE:
			return "wood"
		Kind.ROCK:
			return "stone"
		_:
			return "fiber"
