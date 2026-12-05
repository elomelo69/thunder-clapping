class_name Enemy
extends CharacterBody2D
## Monsters with a small AI state machine: detection, pursuit with obstacle
## avoidance, spacing, telegraphed attacks and damage reactions.

signal died(enemy: Enemy)
signal health_changed(current: float, maximum: float)

enum State { IDLE, PATROL, ALERT, CHASE, WINDUP, ATTACK, RECOVER, HURT, RETREAT, DEAD }

## Boss phases: each threshold changes speed, attack choice and recovery so the
## fight escalates without ever becoming unreadable.
const BOSS_PHASE_2 := 0.66
const BOSS_PHASE_3 := 0.33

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
	# --- Phase 6: dungeon and expedition monsters. Sheets are reused with a
	# scale and tint so every threat reads as a distinct creature without a
	# second art pipeline.
	"cave_slime": {"sheet": "slime", "hp": 48.0, "speed": 56.0, "damage": 7.0,
		"range": 28.0, "windup": 0.4, "cooldown": 1.15, "detect": 170.0,
		"knockback": 110.0, "xp": 18, "coins": 5, "heavy": false,
		"tint": [0.6, 0.94, 0.9, 1.0],
		"loot": {"slime_gel": 0.55, "cave_crystal": 0.12}},
	"cave_bat": {"sheet": "goblin", "hp": 28.0, "speed": 108.0, "damage": 6.0,
		"range": 24.0, "windup": 0.22, "cooldown": 0.8, "detect": 230.0,
		"knockback": 90.0, "xp": 14, "coins": 3, "heavy": false,
		"scale": 0.72, "tint": [0.78, 0.74, 1.0, 1.0],
		"loot": {"beast_hide": 0.3, "venom_sac": 0.18}},
	"goblin_archer": {"sheet": "goblin", "hp": 44.0, "speed": 62.0, "damage": 9.0,
		"range": 96.0, "windup": 0.46, "cooldown": 1.25, "detect": 240.0,
		"knockback": 120.0, "xp": 22, "coins": 6, "heavy": false,
		"tint": [0.82, 1.0, 0.76, 1.0],
		"loot": {"goblin_fang": 0.5, "beast_hide": 0.25}},
	"cave_guardian": {"sheet": "ogre", "hp": 150.0, "speed": 48.0, "damage": 15.0,
		"range": 40.0, "windup": 0.6, "cooldown": 1.5, "detect": 250.0,
		"knockback": 220.0, "xp": 70, "coins": 26, "heavy": true,
		"scale": 1.22, "tint": [0.78, 0.88, 0.98, 1.0],
		"loot": {"cave_crystal": 0.8, "ogre_horn": 0.45}},
	"ruin_sentinel": {"sheet": "ogre", "hp": 175.0, "speed": 42.0, "damage": 19.0,
		"range": 44.0, "windup": 0.66, "cooldown": 1.7, "detect": 235.0,
		"knockback": 240.0, "xp": 55, "coins": 18, "heavy": true,
		"scale": 1.12, "tint": [0.7, 0.78, 1.0, 1.0],
		"loot": {"ancient_relic": 0.35, "ruins_tablet": 0.2, "stone_fine": 0.4}},
	"ruin_wraith": {"sheet": "boss", "hp": 115.0, "speed": 80.0, "damage": 14.0,
		"range": 34.0, "windup": 0.4, "cooldown": 1.1, "detect": 250.0,
		"knockback": 130.0, "xp": 48, "coins": 16, "heavy": false,
		"scale": 0.62, "tint": [0.8, 0.72, 1.0, 1.0],
		"loot": {"wraith_essence": 0.3, "ancient_relic": 0.25}},
	"ogre_brute": {"sheet": "ogre", "hp": 240.0, "speed": 52.0, "damage": 22.0,
		"range": 42.0, "windup": 0.62, "cooldown": 1.45, "detect": 260.0,
		"knockback": 300.0, "xp": 80, "coins": 30, "heavy": true,
		"scale": 1.16, "tint": [1.0, 0.82, 0.76, 1.0],
		"loot": {"ogre_horn": 0.9, "beast_hide": 0.5}},
	"barrow_wraith": {"sheet": "boss", "hp": 215.0, "speed": 82.0, "damage": 18.0,
		"range": 36.0, "windup": 0.44, "cooldown": 1.15, "detect": 270.0,
		"knockback": 150.0, "xp": 90, "coins": 34, "heavy": false,
		"scale": 0.76, "tint": [0.62, 0.94, 1.0, 1.0],
		"loot": {"wraith_essence": 0.5, "ruins_tablet": 0.2}},
	"storm_champion": {"sheet": "ogre", "hp": 320.0, "speed": 60.0, "damage": 24.0,
		"range": 46.0, "windup": 0.56, "cooldown": 1.3, "detect": 285.0,
		"knockback": 330.0, "xp": 140, "coins": 60, "heavy": true,
		"scale": 1.2, "tint": [1.0, 0.94, 0.6, 1.0],
		"loot": {"thunder_core": 0.25, "beast_hide": 0.6, "ogre_horn": 0.5}},
	"dungeon_warden": {"sheet": "boss", "hp": 480.0, "speed": 58.0, "damage": 24.0,
		"range": 48.0, "windup": 0.66, "cooldown": 1.4, "detect": 300.0,
		"knockback": 330.0, "xp": 220, "coins": 120, "heavy": true,
		"tint": [0.66, 0.9, 0.86, 1.0],
		"loot": {"ruins_tablet": 0.8, "ancient_relic": 0.6, "thunder_core": 0.1}},
	"thunder_herald": {"sheet": "boss", "hp": 660.0, "speed": 64.0, "damage": 28.0,
		"range": 50.0, "windup": 0.7, "cooldown": 1.35, "detect": 320.0,
		"knockback": 360.0, "xp": 340, "coins": 180, "heavy": true,
		"scale": 1.08, "tint": [1.0, 0.96, 0.62, 1.0],
		"loot": {"thunder_core": 0.9, "wraith_essence": 0.6}},
	"world_breaker": {"sheet": "boss", "hp": 1000.0, "speed": 62.0, "damage": 32.0,
		"range": 52.0, "windup": 0.62, "cooldown": 1.2, "detect": 340.0,
		"knockback": 380.0, "xp": 600, "coins": 400, "heavy": true,
		"scale": 1.3, "tint": [0.98, 0.62, 0.6, 1.0],
		"loot": {"thunder_core": 1.0, "gorehorn_trophy": 0.5}},
	"exam_champion": {"sheet": "ogre", "hp": 260.0, "speed": 62.0, "damage": 20.0,
		"range": 44.0, "windup": 0.5, "cooldown": 1.2, "detect": 300.0,
		"knockback": 260.0, "xp": 90, "coins": 0, "heavy": true,
		"scale": 1.06, "tint": [0.9, 0.94, 1.0, 1.0],
		"loot": {}},
	# Phase 7 regional wildlife. The far roads reuse the existing sheets with a
	# scale/tint pass so each region reads as its own ecosystem without a second
	# sprite pipeline; the tint keeps the hit flash visible.
	"mire_toad": {"sheet": "slime", "hp": 130.0, "speed": 52.0, "damage": 13.0,
		"range": 34.0, "windup": 0.46, "cooldown": 1.2, "detect": 220.0,
		"knockback": 150.0, "xp": 52, "coins": 18, "heavy": false,
		"scale": 1.16, "tint": [0.66, 0.94, 0.7, 1.0],
		"loot": {"bog_pearl": 0.35, "slime_gel": 0.5}},
	"bog_wisp": {"sheet": "boss", "hp": 100.0, "speed": 94.0, "damage": 12.0,
		"range": 32.0, "windup": 0.38, "cooldown": 1.0, "detect": 260.0,
		"knockback": 110.0, "xp": 58, "coins": 20, "heavy": false,
		"scale": 0.56, "tint": [0.62, 1.0, 0.86, 1.0],
		"loot": {"bog_pearl": 0.3, "wraith_essence": 0.2}},
	"swamp_lurker": {"sheet": "goblin", "hp": 195.0, "speed": 76.0, "damage": 18.0,
		"range": 38.0, "windup": 0.5, "cooldown": 1.15, "detect": 250.0,
		"knockback": 190.0, "xp": 74, "coins": 26, "heavy": false,
		"scale": 1.1, "tint": [0.64, 0.9, 0.62, 1.0],
		"loot": {"beast_hide": 0.5, "venom_sac": 0.4}},
	"frost_wolf": {"sheet": "goblin", "hp": 165.0, "speed": 112.0, "damage": 17.0,
		"range": 34.0, "windup": 0.34, "cooldown": 0.95, "detect": 280.0,
		"knockback": 160.0, "xp": 82, "coins": 28, "heavy": false,
		"scale": 0.96, "tint": [0.8, 0.92, 1.0, 1.0],
		"loot": {"frost_shard": 0.4, "beast_hide": 0.5}},
	"ice_wraith": {"sheet": "boss", "hp": 175.0, "speed": 84.0, "damage": 20.0,
		"range": 36.0, "windup": 0.44, "cooldown": 1.1, "detect": 270.0,
		"knockback": 150.0, "xp": 96, "coins": 34, "heavy": false,
		"scale": 0.7, "tint": [0.66, 0.92, 1.0, 1.0],
		"loot": {"frost_shard": 0.45, "wraith_essence": 0.3}},
	"frost_giant": {"sheet": "ogre", "hp": 340.0, "speed": 50.0, "damage": 27.0,
		"range": 46.0, "windup": 0.66, "cooldown": 1.4, "detect": 290.0,
		"knockback": 330.0, "xp": 150, "coins": 64, "heavy": true,
		"scale": 1.24, "tint": [0.86, 0.96, 1.0, 1.0],
		"loot": {"frost_shard": 0.7, "ogre_horn": 0.5}},
	"ember_imp": {"sheet": "goblin", "hp": 150.0, "speed": 100.0, "damage": 18.0,
		"range": 32.0, "windup": 0.34, "cooldown": 0.95, "detect": 270.0,
		"knockback": 140.0, "xp": 90, "coins": 32, "heavy": false,
		"scale": 0.82, "tint": [1.0, 0.72, 0.52, 1.0],
		"loot": {"ember_core": 0.35, "goblin_fang": 0.4}},
	"ash_hound": {"sheet": "goblin", "hp": 215.0, "speed": 108.0, "damage": 21.0,
		"range": 36.0, "windup": 0.36, "cooldown": 1.0, "detect": 285.0,
		"knockback": 200.0, "xp": 112, "coins": 40, "heavy": false,
		"scale": 1.02, "tint": [1.0, 0.62, 0.5, 1.0],
		"loot": {"ember_core": 0.45, "beast_hide": 0.5}},
	"magma_brute": {"sheet": "ogre", "hp": 400.0, "speed": 54.0, "damage": 29.0,
		"range": 48.0, "windup": 0.68, "cooldown": 1.45, "detect": 300.0,
		"knockback": 350.0, "xp": 190, "coins": 78, "heavy": true,
		"scale": 1.26, "tint": [1.0, 0.66, 0.48, 1.0],
		"loot": {"ember_core": 0.75, "ogre_horn": 0.55}},
	"stone_choir": {"sheet": "boss", "hp": 260.0, "speed": 58.0, "damage": 22.0,
		"range": 42.0, "windup": 0.6, "cooldown": 1.25, "detect": 300.0,
		"knockback": 220.0, "xp": 165, "coins": 66, "heavy": true,
		"scale": 0.98, "tint": [0.9, 0.9, 0.98, 1.0],
		"loot": {"rune_fragment": 0.5, "ruins_tablet": 0.3}},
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
var _alert_delay := 0.26
var _retreat_time := 0.0
var _detour_time := 0.0
var _detour_dir := Vector2.ZERO
var _stuck_time := 0.0
var _last_pos := Vector2.ZERO
var _attack_variant := "basic"
var _charge_time := 0.0
var _vulnerable := 0.0
var _regen_timer := 0.0
var phase := 1
var _telegraph: Sprite2D = null
var _sprite_scale := 1.0
var _sprite_tint := Color.WHITE
var is_exam := false
## Set by the world for monsters that share the opening escort corridor. A
## passive monster keeps breathing and patrolling but never hunts the player
## until the introduction is over or the player hits it first.
var passive := false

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
	_sprite_scale = float(t.get("scale", 1.0))
	if t.has("tint"):
		var c: Array = t["tint"]
		if c.size() >= 3:
			_sprite_tint = Color(float(c[0]), float(c[1]), float(c[2]))


func _ready() -> void:
	if max_health <= 40.0 and kind == "goblin":
		configure(kind)
	var t: Dictionary = TYPES.get(kind, TYPES["goblin"])
	sprite.sprite_frames = SpriteLibrary.build(String(t["sheet"]))
	sprite.offset = SpriteLibrary.sprite_offset(String(t["sheet"]))
	sprite.scale = Vector2(_sprite_scale, _sprite_scale)
	sprite.self_modulate = _sprite_tint
	attack_shape.shape = attack_shape.shape.duplicate()
	if kind == "boss":
		_knockback_scale = 0.18
		phase = 1
	_telegraph = Sprite2D.new()
	var tpath := "res://assets/art/fx/light.png"
	if ResourceLoader.exists(tpath):
		_telegraph.texture = load(tpath)
	_telegraph.modulate = Color(1.0, 0.3, 0.24, 0.6)
	_telegraph.position = Vector2(0, -6)
	_telegraph.scale = Vector2(1.7, 0.85)
	_telegraph.visible = false
	_telegraph.z_index = 5
	add_child(_telegraph)
	spawn_point = global_position
	patrol_target = spawn_point
	player = get_tree().get_first_node_in_group("player") as Player
	add_to_group("enemies")
	_play("idle")
	health_bar.visible = false


## Hostile engagement requires a live, controllable player. Dialogues,
## cutscenes, panels and the opening escort all lock control, which used to
## leave monsters free to chew on a player who could not answer.
func _hunting_allowed() -> bool:
	if passive or dead:
		return false
	if player == null or not is_instance_valid(player):
		return false
	if not _player_alive():
		return false
	return player.controllable


func _physics_process(delta: float) -> void:
	_state_time += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_flash = maxf(0.0, _flash - delta)
	_healthbar_time = maxf(0.0, _healthbar_time - delta)
	_vulnerable = maxf(0.0, _vulnerable - delta)
	_detour_time = maxf(0.0, _detour_time - delta)
	health_bar.visible = _healthbar_time > 0.0
	_telegraph.visible = state == State.WINDUP
	if _telegraph.visible:
		var pulse := 0.75 + sin(_state_time * 22.0) * 0.25
		_telegraph.modulate.a = 0.32 + 0.35 * pulse
		if kind == "boss" and _attack_variant == "quake":
			_telegraph.scale = Vector2(3.0, 3.0) * pulse
		else:
			_telegraph.scale = Vector2(1.7, 0.85) * (0.9 + 0.2 * pulse)
	if dead:
		move_and_slide()
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player
	# A wind-up or chase that loses its right to fight (dialogue, panel, the
	# escort) is cancelled instead of landing a free hit on a locked player.
	if not _hunting_allowed() and state in [State.ALERT, State.CHASE, State.WINDUP,
			State.ATTACK, State.RETREAT]:
		state = State.IDLE
		_state_time = 0.0
		velocity = Vector2.ZERO
		_enable_hitbox(false)
		_telegraph.visible = false
	match state:
		State.IDLE, State.PATROL:
			_handle_idle(delta)
		State.ALERT:
			_handle_alert(delta)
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
		State.RETREAT:
			_handle_retreat(delta)
	_check_stuck(delta)
	_apply_flash()
	move_and_slide()
	_update_animation()


func _handle_idle(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
	if _hunting_allowed() and global_position.distance_to(player.global_position) < detect_range:
		_begin_alert()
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


func _begin_alert() -> void:
	state = State.ALERT
	_state_time = 0.0
	velocity = Vector2.ZERO
	Audio.play_sfx("alert", 0.12, 0.35)
	CombatFX.popup(get_parent(), global_position - Vector2(0, 30), "!", UITheme.RED)


func _handle_alert(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
	if player != null and is_instance_valid(player):
		facing = (player.global_position - global_position).normalized()
	if _state_time >= _alert_delay:
		state = State.CHASE
		_state_time = 0.0


func _handle_chase(delta: float) -> void:
	if player == null or not _player_alive():
		state = State.IDLE
		return
	if kind == "boss":
		_update_boss_phase()
	if not _hunting_allowed():
		state = State.IDLE
		return
	var dist := global_position.distance_to(player.global_position)
	if dist > detect_range * 1.9:
		state = State.IDLE
		return
	# Wounded monsters break off instead of fighting to the death.
	if kind != "boss" and health < max_health * 0.3 and _retreat_time <= 0.0 \
			and randf() < delta * 0.9:
		_begin_retreat()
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
	if _detour_time > 0.0 and _detour_dir != Vector2.ZERO:
		dir = _detour_dir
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
		var probe := dir.rotated(angle) * 24.0
		var q := PhysicsRayQueryParameters2D.create(from, from + probe, 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return dir
	# Both shoulders are blocked: pick the clearer side and commit to a short
	# sidestep so monsters slide around trees and stall fences instead of grinding.
	var left := dir.rotated(1.1)
	var q2 := PhysicsRayQueryParameters2D.create(from, from + left * 30.0, 1)
	if space.intersect_ray(q2).is_empty():
		_detour_dir = left
		_detour_time = maxf(_detour_time, 0.3)
		return left
	var right := dir.rotated(-1.1)
	var q3 := PhysicsRayQueryParameters2D.create(from, from + right * 30.0, 1)
	if space.intersect_ray(q3).is_empty():
		_detour_dir = right
		_detour_time = maxf(_detour_time, 0.3)
		return right
	return dir.rotated(-1.1)


func _check_stuck(delta: float) -> void:
	if state != State.CHASE:
		_stuck_time = 0.0
		_last_pos = global_position
		return
	var moved := global_position.distance_to(_last_pos)
	if moved < 1.2 and velocity.length() > 4.0:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	_last_pos = global_position
	if _stuck_time > 0.55:
		_stuck_time = 0.0
		var away := (global_position - player.global_position).normalized() if player else Vector2.DOWN
		_detour_dir = away.rotated(PI * (0.5 if randf() < 0.5 else -0.5))
		_detour_time = 0.5


func _begin_retreat() -> void:
	state = State.RETREAT
	_state_time = 0.0
	_retreat_time = 0.0
	_regen_timer = 0.0
	velocity = Vector2.ZERO
	CombatFX.popup(get_parent(), global_position - Vector2(0, 30), "!?", UITheme.MUTED)


func _handle_retreat(delta: float) -> void:
	_retreat_time += delta
	if player == null or not is_instance_valid(player):
		state = State.IDLE
		return
	var away := (global_position - player.global_position).normalized()
	_move_towards(global_position + away * 60.0, speed * 1.15, delta)
	# Catching its breath: slowly recovers a little health while it backs off.
	_regen_timer += delta
	if _regen_timer >= 0.5 and health < max_health:
		_regen_timer = 0.0
		health = minf(max_health, health + 1.5)
		health_changed.emit(health, max_health)
	if _retreat_time > 1.8 or health > max_health * 0.45:
		state = State.CHASE
		_state_time = 0.0


func _update_boss_phase() -> void:
	var ratio := health / maxf(1.0, max_health)
	var wanted := 1
	if ratio <= BOSS_PHASE_3:
		wanted = 3
	elif ratio <= BOSS_PHASE_2:
		wanted = 2
	if wanted > phase:
		# Phases only ever escalate; healing or an odd reset cannot walk the
		# fight backwards into an easier pattern set.
		phase = wanted
		_enter_boss_phase()


func _enter_boss_phase() -> void:
	state = State.RECOVER
	_state_time = 0.0
	velocity = Vector2.ZERO
	_telegraph.visible = false
	Audio.play_sfx("boss_roar", 0.08, 1.0)
	CombatFX.effect(get_parent(), global_position - Vector2(0, 20), "dust")
	CombatFX.effect(get_parent(), global_position - Vector2(0, 20), "slash")
	CombatFX.popup(get_parent(), global_position - Vector2(0, 44),
		"PHASE %d" % phase, UITheme.GOLD)
	var cam := get_tree().get_first_node_in_group("shake_camera") as ShakeCamera
	if cam:
		cam.shake(9.0, 0.5)
	_vulnerable = 0.9


func stagger(duration: float = 0.6) -> void:
	if dead:
		return
	state = State.HURT
	_state_time = 0.0
	vulnerable_time(duration + 0.3)
	velocity = -facing * 70.0
	_flash = 0.2
	CombatFX.popup(get_parent(), global_position - Vector2(0, 34), "STAGGER", UITheme.GOLD)


func vulnerable_time(seconds: float) -> void:
	_vulnerable = maxf(_vulnerable, seconds)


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
	_attack_variant = "basic"
	if kind == "boss":
		_attack_variant = _pick_boss_attack()
	_special_next = _attack_variant != "basic"
	_play("idle")
	_flash = windup_time
	if _special_next:
		Audio.play_sfx("alert", 0.1, 0.4)


func _pick_boss_attack() -> String:
	var roll := randf()
	match phase:
		1:
			return "slam" if roll < 0.28 else "basic"
		2:
			if roll < 0.3:
				return "charge"
			if roll < 0.55:
				return "slam"
			return "basic"
		_:
			if roll < 0.33:
				return "quake"
			if roll < 0.58:
				return "charge"
			if roll < 0.8:
				return "slam"
			return "basic"


func _handle_windup(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
	if player != null and is_instance_valid(player) and _attack_variant != "quake":
		var desired := (player.global_position - global_position).normalized()
		facing = facing.lerp(desired, clampf(delta * 4.0, 0.0, 1.0)).normalized()
	var mult := 1.0
	match _attack_variant:
		"slam":
			mult = 1.45
		"charge":
			mult = 1.2
		"quake":
			mult = 1.7
	var w := windup_time * mult
	if _state_time >= w:
		state = State.ATTACK
		_state_time = 0.0
		_attacks_done += 1
		_hit_targets.clear()
		_play("special" if _special_next else "attack")
		Audio.play_sfx("boss_swing" if is_heavy else "whiff", 0.1, 0.8)
		match _attack_variant:
			"slam":
				_slam()
			"charge":
				_begin_charge()
			"quake":
				_begin_quake()
			_:
				pass
		_special_next = false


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


func _begin_charge() -> void:
	velocity = facing * 430.0
	_charge_time = 0.42
	CombatFX.effect(get_parent(), global_position - Vector2(0, 6), "dust")
	CombatFX.popup(get_parent(), global_position - Vector2(0, 40), "CHARGE", UITheme.RED)


func _begin_quake() -> void:
	velocity = Vector2.ZERO
	CombatFX.effect(get_parent(), global_position - Vector2(0, 8), "dust")
	var cam := get_tree().get_first_node_in_group("shake_camera") as ShakeCamera
	if cam:
		cam.shake(11.0, 0.55)
	if player != null and is_instance_valid(player):
		var d := player.global_position.distance_to(global_position)
		if d < 118.0:
			player.receive_hit(damage * 0.9, global_position, knockback_force * 0.8, true, self)
	for i in 10:
		var ang := TAU * i / 10.0
		CombatFX.effect(get_parent(), global_position + Vector2(cos(ang), sin(ang)) * 46.0
			- Vector2(0, 8), "dust")


func _handle_attack(delta: float) -> void:
	if _attack_variant == "charge":
		_charge_time -= delta
		_enable_hitbox(true)
		_collect_hits()
		if _charge_time <= 0.0:
			_enable_hitbox(false)
			state = State.RECOVER
			_state_time = 0.0
			_cooldown = attack_cooldown * 1.2
			velocity = Vector2.ZERO
			_vulnerable = 1.0
			CombatFX.popup(get_parent(), global_position - Vector2(0, 42), "OPEN", UITheme.GOLD)
		return
	if _attack_variant == "quake":
		velocity = Vector2.ZERO
		if _state_time >= 0.3:
			state = State.RECOVER
			_state_time = 0.0
			_cooldown = attack_cooldown * 1.3
			_vulnerable = 1.4
			CombatFX.popup(get_parent(), global_position - Vector2(0, 42), "OPEN", UITheme.GOLD)
		return
	var active := _state_time < 0.16
	_enable_hitbox(active)
	if active:
		_collect_hits()
	if _state_time >= 0.34:
		_enable_hitbox(false)
		state = State.RECOVER
		_state_time = 0.0
		_cooldown = attack_cooldown * (0.65 if kind == "boss" else 1.0)
		if _attack_variant == "slam":
			_vulnerable = 1.0
	if _state_time > 0.05:
		velocity = facing * 40.0 if not is_heavy else velocity


func _handle_recover(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	var limit := 0.28
	if _attack_variant != "basic":
		limit = 0.95
	if kind == "boss" and _vulnerable > 0.0:
		limit = 1.2
	# Resting phases do not chain attacks; the opening is the reward.
	if _state_time >= limit:
		state = State.CHASE
		_state_time = 0.0


func _handle_hurt(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
	var limit := 0.24
	if kind == "boss":
		limit = 0.12
	if _state_time >= limit:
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


func receive_hit(amount: float, from: Vector2, knockback: float, heavy: bool = false,
		_attacker: Node = null) -> void:
	if dead:
		return
	# Hitting a dozing monster ends its grace period immediately.
	passive = false
	if _vulnerable > 0.0:
		amount *= 1.5
		CombatFX.popup(get_parent(), global_position - Vector2(0, 46), "WEAK", UITheme.GOLD)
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
	Audio.play_sfx_at("death", global_position, 0.1, 0.8, "Combat")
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
	if kind == "boss":
		CombatFX.popup(get_parent(), global_position - Vector2(0, 56),
			"GOREHORN FALLS", UITheme.GOLD)
		var cam := get_tree().get_first_node_in_group("shake_camera") as ShakeCamera
		if cam:
			cam.shake(14.0, 1.2)
		CombatFX.hitstop(0.22, 0.02)
	var tw := create_tween()
	tw.tween_interval(1.4 if kind != "boss" else 2.6)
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
	elif _vulnerable > 0.0:
		sprite.modulate = Color(1.15, 1.05, 0.85)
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
		State.ALERT:
			_play("walk" if velocity.length() > 6.0 else "idle")
		State.PATROL, State.CHASE, State.WINDUP, State.RETREAT:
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
