class_name Player
extends CharacterBody2D
## Ashraful: eight-directional movement, light/heavy attacks, dodge, tools,
## stamina and interaction. Driven by a small explicit state machine.

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal prompt_changed(text: String)
signal died
signal struck(at: Vector2, heavy: bool)

enum State { IDLE, MOVE, ATTACK, DODGE, HURT, DEAD }

const WALK_SPEED := 98.0
const RUN_SPEED := 164.0
const ACCEL := 1500.0
const FRICTION := 2000.0

const COMBO_WINDOW := 0.55
const DODGE_TIME := 0.30
const DODGE_SPEED := 250.0
const DODGE_COST := 16.0
const REGEN_DELAY := 0.55

const ATTACKS := {
	"light": [
		{"anim": "punch_light", "duration": 0.30, "hit_start": 0.06, "hit_end": 0.15,
		 "damage": 1.0, "reach": 24.0, "radius": 13.0, "stamina": 5.0,
		 "knockback": 120.0, "lunge": 70.0, "sfx": "punch_light", "heavy": false},
		{"anim": "punch_light", "duration": 0.32, "hit_start": 0.06, "hit_end": 0.16,
		 "damage": 1.1, "reach": 25.0, "radius": 13.0, "stamina": 5.0,
		 "knockback": 130.0, "lunge": 70.0, "sfx": "punch_light", "heavy": false},
		{"anim": "kick", "duration": 0.46, "hit_start": 0.10, "hit_end": 0.24,
		 "damage": 1.7, "reach": 30.0, "radius": 15.0, "stamina": 9.0,
		 "knockback": 260.0, "lunge": 100.0, "sfx": "kick", "heavy": false},
	],
	"heavy": [
		{"anim": "punch_heavy", "duration": 0.56, "hit_start": 0.18, "hit_end": 0.30,
		 "damage": 2.4, "reach": 31.0, "radius": 16.0, "stamina": 16.0,
		 "knockback": 300.0, "lunge": 110.0, "sfx": "punch_heavy", "heavy": true},
		{"anim": "kick", "duration": 0.52, "hit_start": 0.16, "hit_end": 0.28,
		 "damage": 2.2, "reach": 33.0, "radius": 16.0, "stamina": 15.0,
		 "knockback": 280.0, "lunge": 90.0, "sfx": "kick", "heavy": true},
	],
}

var state: State = State.IDLE
var facing := Vector2.DOWN
var health := 100.0
var stamina := 100.0
var controllable := true
var invulnerable := 0.0

var _attack_kind := "light"
var _attack_index := 0
var _attack_data: Dictionary = {}
var _attack_time := 0.0
var _attack_dir := Vector2.DOWN
var _hit_targets: Dictionary = {}
var _hitbox_on := false
var _queued_attack := ""
var _combo_timer := 0.0
var _heavy_alt := 0
var _dodge_time := 0.0
var _hurt_time := 0.0
var _regen_delay := 0.0
var _footstep := 0.0
var _prompt := ""
var _scan := 0.0
var _interact_cache: Array = []
var _action_anim := ""
var _action_time := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/Shape
@onready var interact_area: Area2D = $InteractArea
@onready var camera: ShakeCamera = $Camera
@onready var lantern: PointLight2D = $Lantern


func _ready() -> void:
	sprite.sprite_frames = SpriteLibrary.build("player")
	sprite.offset = SpriteLibrary.sprite_offset("player")
	attack_shape.shape = attack_shape.shape.duplicate()
	health = Game.player_health
	stamina = Game.player_stamina
	_play("idle")
	emit_signal("health_changed", health, Game.player_max_health)
	emit_signal("stamina_changed", stamina, Game.player_max_health)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if state == State.DEAD:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
		move_and_slide()
		_update_animation()
		return

	if not controllable:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
		_move_and_step(delta)
		_update_animation()
		_scan_interactables(delta)
		return

	match state:
		State.IDLE, State.MOVE:
			_handle_free_move(delta)
			_handle_actions()
		State.ATTACK:
			_handle_attack(delta)
		State.DODGE:
			_handle_dodge(delta)
		State.HURT:
			_handle_hurt(delta)

	_move_and_step(delta)
	_update_animation()
	_scan_interactables(delta)
	_update_light()


func _tick(delta: float) -> void:
	invulnerable = maxf(0.0, invulnerable - delta)
	_action_time = maxf(0.0, _action_time - delta)
	if _action_time <= 0.0:
		_action_anim = ""
	_combo_timer = maxf(0.0, _combo_timer - delta)
	_regen_delay = maxf(0.0, _regen_delay - delta)
	if _regen_delay <= 0.0 and state != State.DODGE and not Game.is_night():
		var before := stamina
		stamina = minf(Game.player_max_health, stamina + 26.0 * delta)
		if int(before) != int(stamina):
			stamina_changed.emit(stamina, Game.player_max_health)
	Game.player_health = health
	Game.player_stamina = stamina


func _handle_free_move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var running := Input.is_action_pressed("sprint") and input.length() > 0.1
	var speed := RUN_SPEED if running else WALK_SPEED
	var target := input.normalized() * speed
	velocity = velocity.move_toward(target, ACCEL * delta)
	if input.length() > 0.15:
		facing = input.normalized()
		if state != State.MOVE:
			state = State.MOVE
	elif velocity.length() < 8.0:
		state = State.IDLE
	_footsteps(delta, velocity.length())


func _move_and_step(_delta: float) -> void:
	move_and_slide()


func _footsteps(delta: float, speed: float) -> void:
	if speed < 20.0:
		return
	_footstep -= delta
	if _footstep <= 0.0:
		_footstep = 0.34 if speed < RUN_SPEED * 0.8 else 0.24
		Audio.play_sfx("footstep_%d" % randi_range(0, 2), 0.12, 0.5)


func _handle_actions() -> void:
	if Input.is_action_just_pressed("light_attack"):
		_start_attack("light")
	elif Input.is_action_just_pressed("heavy_attack"):
		_start_attack("heavy")
	elif Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("ui_accept"):
		_start_dodge()
	elif Input.is_action_just_pressed("interact"):
		_interact()


func _start_attack(kind: String) -> void:
	if state == State.DODGE or state == State.HURT or state == State.DEAD:
		return
	if _combo_timer > 0.0 and kind == "light" and _attack_kind == "light":
		_attack_index = mini(_attack_index + 1, ATTACKS["light"].size() - 1)
	else:
		_attack_index = 0
	var list: Array = ATTACKS[kind]
	var idx := _attack_index
	if kind == "heavy":
		idx = _heavy_alt % ATTACKS["heavy"].size()
		_heavy_alt += 1
	_attack_data = list[idx]
	var cost := float(_attack_data["stamina"])
	if stamina < cost:
		Audio.play_sfx("ui_back", 0.06, 0.5)
		Game.notify("Too tired to attack.")
		return
	stamina = maxf(0.0, stamina - cost)
	stamina_changed.emit(stamina, Game.player_max_health)
	_regen_delay = REGEN_DELAY
	state = State.ATTACK
	_attack_kind = kind
	_attack_time = 0.0
	_hit_targets.clear()
	_hitbox_on = false
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_attack_dir = input.normalized() if input.length() > 0.2 else facing
	facing = _attack_dir
	Audio.play_sfx("whiff", 0.1, 0.45)
	_play(String(_attack_data["anim"]))
	sprite.frame = 0


func _handle_attack(delta: float) -> void:
	_attack_time += delta
	velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta * 0.6)
	if _attack_time < 0.13:
		velocity += _attack_dir * float(_attack_data["lunge"]) * delta * 8.0
	var dur := float(_attack_data["duration"])
	if _attack_time >= float(_attack_data["hit_start"]) and _attack_time <= float(_attack_data["hit_end"]):
		_enable_hitbox(true)
		_collect_hits()
	else:
		_enable_hitbox(false)
	if _attack_time >= dur:
		_enable_hitbox(false)
		state = State.IDLE
		_combo_timer = COMBO_WINDOW if _attack_kind == "light" and _attack_index < 2 else 0.0
		if _combo_timer <= 0.0:
			_attack_index = 0
		if Input.is_action_just_pressed("light_attack"):
			_queued_attack = "light"
		elif Input.is_action_just_pressed("heavy_attack"):
			_queued_attack = "heavy"
		if _queued_attack != "":
			var q := _queued_attack
			_queued_attack = ""
			_start_attack(q)


func _enable_hitbox(on: bool) -> void:
	if on == _hitbox_on:
		return
	_hitbox_on = on
	attack_shape.disabled = not on
	attack_area.monitoring = on
	if on:
		var radius := float(_attack_data["radius"])
		var shape := attack_shape.shape as CircleShape2D
		shape.radius = radius
		attack_area.position = Vector2(0, -14) + _attack_dir * float(_attack_data["reach"]) * 0.6


func _collect_hits() -> void:
	if not _hitbox_on:
		return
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
		var base := Game.attack_damage() + Game.weapon_bonus()
		var dmg := base * float(_attack_data["damage"])
		if _attack_kind == "heavy" and Game.has_skill("Power Strike"):
			dmg += 6.0
		if _attack_kind == "light" and Game.has_skill("Thunder Fist"):
			dmg += 4.0
		var heavy := bool(_attack_data["heavy"]) or _attack_index == 2
		target.call("receive_hit", dmg, global_position,
			float(_attack_data["knockback"]), heavy)
		struck.emit(global_position, heavy)
		Audio.play_sfx("hit_flesh", 0.1, 0.9)
		CombatFX.effect(get_parent(), global_position + _attack_dir * 18.0 - Vector2(0, 14), "spark")
		CombatFX.effect(get_parent(), global_position + _attack_dir * 14.0 - Vector2(0, 14), "slash")
		camera.shake(3.4 if heavy else 2.0, 0.2)
		CombatFX.hitstop(0.075 if heavy else 0.05)


func _start_dodge() -> void:
	if state == State.DODGE:
		return
	var cost := DODGE_COST * (0.6 if Game.has_skill("Nimble Step") else 1.0)
	if stamina < cost:
		return
	stamina -= cost
	stamina_changed.emit(stamina, Game.player_max_health)
	_regen_delay = REGEN_DELAY
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := input.normalized() if input.length() > 0.15 else facing
	facing = dir
	velocity = dir * DODGE_SPEED
	_dodge_time = DODGE_TIME
	invulnerable = maxf(invulnerable, 0.22)
	state = State.DODGE
	Audio.play_sfx("dodge", 0.08, 0.7)
	CombatFX.effect(get_parent(), global_position - Vector2(0, 6), "dust")


func _handle_dodge(delta: float) -> void:
	_dodge_time -= delta
	velocity = velocity.move_toward(Vector2.ZERO, 540.0 * delta)
	if _dodge_time <= 0.0:
		state = State.IDLE


func _handle_hurt(delta: float) -> void:
	_hurt_time -= delta
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	if _hurt_time <= 0.0:
		state = State.IDLE


func receive_hit(amount: float, from: Vector2, knockback: float, heavy: bool = false) -> void:
	if state == State.DEAD or invulnerable > 0.0:
		return
	amount = maxf(1.0, amount - Game.defense())
	health = maxf(0.0, health - amount)
	Game.player_health = health
	health_changed.emit(health, Game.player_max_health)
	var dir := (global_position - from).normalized()
	if dir == Vector2.ZERO:
		dir = -facing
	velocity = dir * knockback
	state = State.HURT
	_hurt_time = 0.26 if not heavy else 0.36
	invulnerable = 0.55
	Audio.play_sfx("hit_flesh", 0.12, 1.0)
	camera.shake(4.5 if heavy else 3.0, 0.26)
	CombatFX.effect(get_parent(), global_position - Vector2(0, 14), "spark")
	CombatFX.popup(get_parent(), global_position - Vector2(0, 30),
		"-%d" % int(amount), UITheme.RED)
	if health <= 0.0:
		_die()


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	_set_hurtbox(false)
	_play("death")
	Audio.play_sfx("death", 0.05, 1.0)
	Game.deaths += 1
	died.emit()


func heal(amount: float) -> void:
	health = minf(Game.player_max_health, health + amount)
	Game.player_health = health
	health_changed.emit(health, Game.player_max_health)
	Audio.play_sfx("heal", 0.05, 0.8)
	CombatFX.effect(get_parent(), global_position - Vector2(0, 16), "dust")


func _set_hurtbox(on: bool) -> void:
	hurtbox.monitorable = on
	var shape := hurtbox.get_node_or_null("Shape") as CollisionShape2D
	if shape:
		shape.set_deferred("disabled", not on)


func _scan_interactables(delta: float) -> void:
	_scan -= delta
	if _scan > 0.0:
		return
	_scan = 0.12
	_interact_cache.clear()
	for area: Area2D in interact_area.get_overlapping_areas():
		if area.has_method("interact"):
			_interact_cache.append(area)
	var text := ""
	if not _interact_cache.is_empty():
		var best: Area2D = _interact_cache[0]
		var best_dist := global_position.distance_to(best.global_position)
		for a: Area2D in _interact_cache:
			var d := global_position.distance_to(a.global_position)
			if d < best_dist:
				best = a
				best_dist = d
		_interact_cache = [best]
		if best.has_method("get_prompt"):
			text = String(best.call("get_prompt", self))
		else:
			text = "Interact"
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)


func _interact() -> void:
	if _interact_cache.is_empty():
		return
	var area: Area2D = _interact_cache[0]
	if not is_instance_valid(area):
		return
	facing = (area.global_position - global_position).normalized()
	_action_anim = "interact"
	_action_time = 0.28
	_play("interact")
	sprite.frame = 0
	area.call("interact", self)
	_update_animation()


func swing_at(target: Vector2, anim: String = "chop") -> void:
	## Used by farming and gathering interactions so the tool swing reads.
	facing = (target - global_position).normalized()
	_action_anim = anim if sprite.sprite_frames.has_animation("%s_s" % anim) else "punch_heavy"
	_action_time = 0.42
	_play(_action_anim)
	sprite.frame = 0
	Audio.play_sfx("whiff", 0.1, 0.5)


func _update_animation() -> void:
	var anim := "idle"
	match state:
		State.MOVE:
			anim = "run" if velocity.length() > WALK_SPEED * 1.15 else "walk"
		State.ATTACK:
			anim = String(_attack_data.get("anim", "punch_light"))
		State.DODGE:
			anim = "dodge"
		State.HURT:
			anim = "hurt"
		State.DEAD:
			anim = "death"
		_:
			anim = "idle"
	if _action_time > 0.0 and state in [State.IDLE, State.MOVE] and _action_anim != "":
		anim = _action_anim
	_play(anim)


func _play(anim: String) -> void:
	var key := "%s_%s" % [anim, SpriteLibrary.dir_name(facing)]
	if not sprite.sprite_frames.has_animation(key):
		return
	if sprite.animation != key:
		sprite.play(key)


func _update_light() -> void:
	if lantern == null:
		return
	var target := 0.0
	if Game.is_night():
		target = 1.1
	lantern.energy = lerpf(lantern.energy, target, 0.05)


func facing_name() -> String:
	return SpriteLibrary.dir_name(facing)
