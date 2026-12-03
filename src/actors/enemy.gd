class_name Enemy
extends CharacterBody2D
## Monsters with a small AI state machine: detection, pursuit with obstacle
## avoidance, spacing, telegraphed attacks and damage reactions.

signal died(enemy: Enemy)
signal health_changed(current: float, maximum: float)

enum State { IDLE, PATROL, CHASE, WINDUP, ATTACK, RECOVER, HURT, DEAD }

const TYPES := {
	"goblin": {"sheet": "goblin", "hp": 40.0, "speed": 68.0, "damage": 8.0,
		"range": 32.0, "windup": 0.34, "cooldown": 1.05, "detect": 185.0,
		"knockback": 150.0, "xp": 16, "coins": 4, "heavy": false,
		"loot": {"goblin_fang": 0.55}},
	"slime": {"sheet": "slime", "hp": 30.0, "speed": 54.0, "damage": 6.0,
		"range": 28.0, "windup": 0.42, "cooldown": 1.25, "detect": 150.0,
		"knockback": 110.0, "xp": 11, "coins": 2, "heavy": false,
		"loot": {"slime_gel": 0.7}},
	"ogre": {"sheet": "ogre", "hp": 120.0, "speed": 46.0, "damage": 16.0,
		"range": 38.0, "windup": 0.62, "cooldown": 1.7, "detect": 210.0,
		"knockback": 260.0, "xp": 45, "coins": 14, "heavy": true,
		"loot": {"ogre_horn": 0.85}},
	"boss": {"sheet": "boss", "hp": 320.0, "speed": 56.0, "damage": 22.0,
		"range": 46.0, "windup": 0.75, "cooldown": 1.5, "detect": 260.0,
		"knockback": 320.0, "xp": 160, "coins": 90, "heavy": true,
		"loot": {"gorehorn_trophy": 1.0, "ogre_horn": 0.6}},
}

@export var kind: String = "goblin"
@export var display_name: String = "Goblin"

var max_health := 40.0
var health := 40.0
var speed := 68.0
var damage := 8.0
var attack_range := 32.0
var windup_time := 0.34
var attack_cooldown := 1.05
var detect_range := 185.0
var knockback_force := 150.0
var xp_reward := 16
var coin_reward := 4
var is_heavy := false

var state: State = State.IDLE
var facing := Vector2.DOWN
var spawn_point := Vector2.ZERO
var patrol_target := Vector2.ZERO
var player: Player = null
var dead := false

var _state_time := 0.0
var _cooldown := 0.0
var _hit_targets: Dictionary = {}
var _hitbox_on := false
var _attacks_done := 0
var _special_next := false
var _patrol_wait := 0.0
var _flash := 0.0
var _knockback_scale := 1.0
var _healthbar_time := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/Shape
@onready var health_bar: Node2D = $HealthBar


func configure(enemy_kind: String) -> void:
	kind = enemy_kind
	var t: Dictionary = TYPES.get(kind, TYPES["goblin"])
	display_name = kind.capitalize()
	max_health = float(t["hp"])
	health = max_health
	speed = float(t["speed"])
	damage = float(t["damage"])
	attack_range = float(t["range"])
	windup_time = float(t["windup"])
	attack_cooldown = float(t["cooldown"])
	detect_range = float(t["detect"])
	knockback_force = float(t["knockback"])
	xp_reward = int(t["xp"])
	coin_reward = int(t["coins"])
	is_heavy = bool(t["heavy"])
	if kind == "boss":
		_knockback_scale = 0.18


func _ready() -> void:
	if max_health <= 40.0 and kind == "goblin":
		configure(kind)
	var t: Dictionary = TYPES.get(kind, TYPES["goblin"])
	sprite.sprite_frames = SpriteLibrary.build(String(t["sheet"]))
	sprite.offset = SpriteLibrary.sprite_offset(String(t["sheet"]))
	attack_shape.shape = attack_shape.shape.duplicate()
	spawn_point = global_position
	patrol_target = spawn_point
	player = get_tree().get_first_node_in_group("player") as Player
	add_to_group("enemies")
	_play("idle")
	health_bar.visible = false


func _physics_process(delta: float) -> void:
	_state_time += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_flash = maxf(0.0, _flash - delta)
	_healthbar_time = maxf(0.0, _healthbar_time - delta)
	health_bar.visible = _healthbar_time > 0.0
	if dead:
		move_and_slide()
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player
	match state:
		State.IDLE, State.PATROL:
			_handle_idle(delta)
		State.CHASE:
			_handle_chase(delta)
		State.WINDUP:
			_handle_windup(delta)
		State.ATTACK:
			_handle_attack(delta)
		State.RECOVER:
			_handle_recover(delta)
		State.HURT:
			_handle_hurt(delta)
	_apply_flash()
	move_and_slide()
	_update_animation()


func _handle_idle(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
	if player != null and _player_alive() and global_position.distance_to(player.global_position) < detect_range:
		state = State.CHASE
		Audio.play_sfx("alert", 0.12, 0.35)
		return
	_patrol_wait -= delta
	if _patrol_wait <= 0.0:
		_patrol_wait = randf_range(1.4, 3.2)
		patrol_target = spawn_point + Vector2(randf_range(-70, 70), randf_range(-50, 50))
	if global_position.distance_to(patrol_target) > 12.0:
		_move_towards(patrol_target, speed * 0.45, delta)
		state = State.PATROL
	else:
		state = State.IDLE


func _handle_chase(delta: float) -> void:
	if player == null or not _player_alive():
		state = State.IDLE
		return
	var dist := global_position.distance_to(player.global_position)
	if dist > detect_range * 1.9:
		state = State.IDLE
		return
	facing = (player.global_position - global_position).normalized()
	if dist <= attack_range and _cooldown <= 0.0:
		_begin_attack()
		return
	if dist <= attack_range * 1.1:
		velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	else:
		_move_towards(player.global_position, speed, delta)


func _move_towards(target: Vector2, move_speed: float, delta: float) -> void:
	var dir := (target - global_position)
	if dir.length() < 1.0:
		return
	dir = dir.normalized()
	dir = _avoid_obstacles(dir) + _separation()
	if dir.length() > 1.0:
		dir = dir.normalized()
	velocity = velocity.move_toward(dir * move_speed, 700.0 * delta)
	if dir.length() > 0.1:
		facing = dir.normalized()


func _avoid_obstacles(dir: Vector2) -> Vector2:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(0, -8)
	for angle in [0.0, 0.55, -0.55]:
		var probe := dir.rotated(angle) * 22.0
		var q := PhysicsRayQueryParameters2D.create(from, from + probe, 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return dir
	var left := dir.rotated(1.1)
	var q2 := PhysicsRayQueryParameters2D.create(from, from + left * 26.0, 1)
	if get_world_2d().direct_space_state.intersect_ray(q2).is_empty():
		return left
	return dir.rotated(-1.1)


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for other: Node in get_tree().get_nodes_in_group("enemies"):
		if other == self or not is_instance_valid(other):
			continue
		var e := other as Enemy
		if e == null or e.dead:
			continue
		var d := global_position - e.global_position
		var dist := d.length()
		if dist > 0.1 and dist < 26.0:
			push += d.normalized() * (1.0 - dist / 26.0) * 0.9
	return push


func _begin_attack() -> void:
	state = State.WINDUP
	_state_time = 0.0
	velocity = Vector2.ZERO
	_special_next = kind == "boss" and _attacks_done >= 2 and health < max_health * 0.7
	_play("idle")
	_flash = windup_time
	if _special_next:
		Audio.play_sfx("alert", 0.1, 0.4)


func _handle_windup(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
	var w := windup_time * (1.5 if _special_next else 1.0)
	if _state_time >= w:
		state = State.ATTACK
		_state_time = 0.0
		_attacks_done += 1
		_hit_targets.clear()
		_play("special" if _special_next else "attack")
		Audio.play_sfx("boss_swing" if is_heavy else "whiff", 0.1, 0.8)
		if _special_next:
			_special_next = false
			_attacks_done = 0
			_slam()


func _slam() -> void:
	CombatFX.effect(get_parent(), global_position - Vector2(0, 8), "dust")
	CombatFX.effect(get_parent(), global_position - Vector2(0, 12), "slash")
	var cam := get_tree().get_first_node_in_group("shake_camera") as ShakeCamera
	if cam:
		cam.shake(7.0, 0.4)
	if player != null and is_instance_valid(player):
		var d := player.global_position.distance_to(global_position)
		if d < 78.0:
			player.receive_hit(damage * 0.8, global_position, knockback_force, true)


func _handle_attack(_delta: float) -> void:
	var active := _state_time < 0.16
	_enable_hitbox(active)
	if active:
		_collect_hits()
	if _state_time >= 0.34:
		_enable_hitbox(false)
		state = State.RECOVER
		_state_time = 0.0
		_cooldown = attack_cooldown * (0.65 if kind == "boss" else 1.0)
	if _state_time > 0.05:
		velocity = facing * 40.0 if not is_heavy else velocity


func _handle_recover(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	if _state_time >= 0.28:
		state = State.CHASE
		_state_time = 0.0


func _handle_hurt(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
	if _state_time >= 0.24:
		state = State.CHASE
		_state_time = 0.0


func _enable_hitbox(on: bool) -> void:
	if on == _hitbox_on:
		return
	_hitbox_on = on
	attack_shape.disabled = not on
	attack_area.monitoring = on
	if on:
		attack_area.position = Vector2(0, -12) + facing * (attack_range * 0.55)
		var shape := attack_shape.shape as CircleShape2D
		shape.radius = 15.0 if not is_heavy else 20.0


func _collect_hits() -> void:
	for area: Area2D in attack_area.get_overlapping_areas():
		if area is not Hurtbox:
			continue
		var hb := area as Hurtbox
		var target := hb.actor
		if target == null or target == self or _hit_targets.has(target):
			continue
		if not target.has_method("receive_hit"):
			continue
		_hit_targets[target] = true
		target.call("receive_hit", damage, global_position, knockback_force, is_heavy)


func receive_hit(amount: float, from: Vector2, knockback: float, heavy: bool = false) -> void:
	if dead:
		return
	health -= amount
	health_changed.emit(health, max_health)
	_healthbar_time = 2.2
	_flash = 0.14
	var dir := (global_position - from).normalized()
	if dir == Vector2.ZERO:
		dir = -facing
	velocity = dir * knockback * _knockback_scale
	state = State.HURT
	_state_time = 0.0
	CombatFX.popup(get_parent(), global_position - Vector2(0, 30),
		"%d" % int(round(amount)), UITheme.INK)
	for c in range(4):
		var ang := TAU * c / 4.0 + randf()
		CombatFX.effect(get_parent(), global_position + Vector2(cos(ang), sin(ang)) * 8.0
			- Vector2(0, 12), "dust")
	if health <= 0.0:
		_die()


func _die() -> void:
	dead = true
	state = State.DEAD
	_disable_hurtbox()
	_enable_hitbox(false)
	_play("death")
	collision_layer = 0
	collision_mask = 0
	Audio.play_sfx("death", 0.1, 0.8)
	Game.add_xp(xp_reward)
	Game.register_kill(kind)
	if coin_reward > 0:
		Game.add_coins(coin_reward)
		CombatFX.popup(get_parent(), global_position - Vector2(0, 40),
			"+%d c" % coin_reward, UITheme.GOLD)
	var loot: Dictionary = TYPES.get(kind, {}).get("loot", {})
	for item_id: String in loot:
		if randf() <= float(loot[item_id]):
			Game.add_item(item_id, 1)
			CombatFX.popup(get_parent(),
				global_position + Vector2(10, -52), "+" + ItemDB.display_name(item_id),
				UITheme.GREEN)
	died.emit(self)
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.7)
	tw.tween_callback(queue_free)


func _disable_hurtbox() -> void:
	hurtbox.monitorable = false
	var shape := hurtbox.get_node_or_null("Shape") as CollisionShape2D
	if shape:
		shape.set_deferred("disabled", true)


func _apply_flash() -> void:
	if _flash > 0.0:
		sprite.modulate = Color(1.7, 1.55, 1.5)
	else:
		sprite.modulate = Color.WHITE


func _play(anim: String) -> void:
	var key := "%s_%s" % [anim, SpriteLibrary.dir_name(facing)]
	if sprite.sprite_frames.has_animation(key) and sprite.animation != key:
		sprite.play(key)


func _update_animation() -> void:
	if dead:
		return
	match state:
		State.IDLE:
			_play("idle")
		State.PATROL, State.CHASE, State.WINDUP:
			if velocity.length() > 6.0:
				_play("walk")
			else:
				_play("idle")
		State.HURT:
			_play("hurt")
		_:
			pass


func _player_alive() -> bool:
	return player != null and is_instance_valid(player) and player.state != Player.State.DEAD
