class_name Player
extends CharacterBody2D
## Ashraful: eight-directional movement, weapon-driven combos, block/parry,
## dodge, stamina, tools and interaction. Driven by a small explicit state
## machine; the equipped weapon changes reach, speed, stamina and crit.

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal prompt_changed(text: String)
signal died
signal struck(at: Vector2, heavy: bool)
signal parried
signal blocked

enum State { IDLE, MOVE, ATTACK, DODGE, HURT, BLOCK, DEAD }

const WALK_SPEED := 98.0
const RUN_SPEED := 164.0
const BLOCK_SPEED := 46.0
const ACCEL := 1700.0
const FRICTION := 2400.0

const COMBO_WINDOW := 0.55
const DODGE_TIME := 0.28
const DODGE_SPEED := 250.0
const DODGE_COST := 14.0
const REGEN_DELAY := 0.55

const PARRY_WINDOW := 0.20
const BLOCK_DRAIN := 5.0
const GUARD_BREAK_TIME := 0.55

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
var block_time := 0.0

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
var _attack_style: Dictionary = {}
var _ranged_pending := false
var _guard_break := 0.0
var _cam_offset := Vector2.ZERO
var _equip_signature := ""

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/Shape
@onready var interact_area: Area2D = $InteractArea
@onready var camera: ShakeCamera = $Camera
@onready var lantern: PointLight2D = $Lantern

var _weapon_sprite: Sprite2D
var _armor_sprite: Sprite2D


func _ready() -> void:
	sprite.sprite_frames = SpriteLibrary.build("player")
	sprite.offset = SpriteLibrary.sprite_offset("player")
	attack_shape.shape = attack_shape.shape.duplicate()
	health = Game.player_health
	stamina = Game.player_stamina
	_build_equipment_layers()
	_play("idle")
	emit_signal("health_changed", health, Game.player_max_health)
	emit_signal("stamina_changed", stamina, Game.stamina_max())


func _build_equipment_layers() -> void:
	_armor_sprite = Sprite2D.new()
	_armor_sprite.name = "ArmorLayer"
	_armor_sprite.centered = true
	_armor_sprite.z_index = 1
	_armor_sprite.visible = false
	add_child(_armor_sprite)
	_weapon_sprite = Sprite2D.new()
	_weapon_sprite.name = "WeaponLayer"
	_weapon_sprite.centered = true
	_weapon_sprite.z_index = 2
	_weapon_sprite.visible = false
	add_child(_weapon_sprite)


func _physics_process(delta: float) -> void:
	_tick(delta)
	_refresh_equipment()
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
			_handle_actions(delta)
		State.BLOCK:
			_handle_block(delta)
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
	_update_camera(delta)
	_update_equipment_pose()


func _tick(delta: float) -> void:
	invulnerable = maxf(0.0, invulnerable - delta)
	_action_time = maxf(0.0, _action_time - delta)
	if _action_time <= 0.0:
		_action_anim = ""
	_combo_timer = maxf(0.0, _combo_timer - delta)
	_regen_delay = maxf(0.0, _regen_delay - delta)
	_guard_break = maxf(0.0, _guard_break - delta)
	if _guard_break > 0.0:
		pass
	elif _regen_delay <= 0.0 and state != State.DODGE and state != State.BLOCK:
		var before := stamina
		stamina = minf(Game.stamina_max(), stamina + 26.0 * delta)
		if int(before) != int(stamina):
			stamina_changed.emit(stamina, Game.stamina_max())
	Game.player_health = health
	Game.player_stamina = stamina


func _handle_free_move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var running := Input.is_action_pressed("sprint") and input.length() > 0.1
	var speed := (RUN_SPEED if running else WALK_SPEED) * Game.move_speed_scale()
	var target := input.normalized() * speed
	velocity = velocity.move_toward(target, ACCEL * delta)
	if input.length() > 0.15:
		facing = input.normalized()
		if state != State.MOVE:
			state = State.MOVE
	elif velocity.length() < 8.0:
		velocity = Vector2.ZERO
		state = State.IDLE
	_footsteps(delta, velocity.length(), running)


func _handle_block(delta: float) -> void:
	# Guarding is a commitment: slow shuffle, no sprint, steady stamina drain.
	block_time += delta
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = velocity.move_toward(input.normalized() * BLOCK_SPEED, ACCEL * 0.6 * delta)
	if input.length() > 0.15:
		facing = input.normalized()
	stamina -= BLOCK_DRAIN * delta
	stamina_changed.emit(maxf(0.0, stamina), Game.stamina_max())
	if stamina <= 0.0:
		stamina = 0.0
		_break_guard()
		return
	if not Input.is_action_pressed("block"):
		state = State.IDLE
		block_time = 0.0


func _move_and_step(_delta: float) -> void:
	move_and_slide()


func _footsteps(delta: float, speed: float, running: bool = false) -> void:
	if speed < 20.0:
		return
	_footstep -= delta
	if _footstep <= 0.0:
		_footstep = 0.34 if not running else 0.24
		Audio.play_sfx("footstep_%d" % randi_range(0, 2), 0.12, 0.5)
		if running:
			CombatFX.effect(get_parent(), global_position + Vector2(0, -2), "dust")


func _handle_actions(_delta: float) -> void:
	if Input.is_action_pressed("block") and _guard_break <= 0.0 and stamina > 4.0:
		state = State.BLOCK
		block_time = 0.0
		_combo_timer = 0.0
		return
	if Input.is_action_just_pressed("light_attack"):
		_start_attack("light")
	elif Input.is_action_just_pressed("heavy_attack"):
		_start_attack("heavy")
	elif Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("ui_accept"):
		_start_dodge()
	elif Input.is_action_just_pressed("interact"):
		_interact()
	elif Input.is_action_just_pressed("power"):
		_cast_power()


## Storm powers are deliberately gated behind the campaign and paid for with
## stamina and a long cooldown, so a sword is still the reliable answer.
func _cast_power() -> void:
	if Game.abilities.is_empty():
		Game.notify("His hands are still only hands. The storm has not taught him yet.")
		Audio.play_sfx("ui_back", 0.06, 0.5)
		return
	var id := Game.current_power
	if id == "" or not Game.power_unlocked(id):
		id = str(Game.abilities[0])
	var result := Game.use_power(id, stamina)
	if not bool(result.get("ok", false)):
		match String(result.get("reason", "")):
			"cooldown":
				Game.notify("%s is still gathering: %d min." % [String(result.get("name", "Power")),
					int(result.get("left", 0))])
			"stamina":
				Game.notify("Not enough stamina for that.")
			_:
				Game.notify("The storm will not answer that.")
		Audio.play_sfx("ui_back", 0.06, 0.5)
		return
	stamina = maxf(0.0, stamina - float(result.get("cost", 0.0)))
	stamina_changed.emit(stamina, Game.stamina_max())
	_regen_delay = REGEN_DELAY
	Audio.play_sfx("spark", 0.04, 0.9)
	invulnerable = maxf(invulnerable, 0.35)
	Game.set_power_used(String(result.get("name", "Storm power")))
	match String(result.get("kind", "burst")):
		"reveal":
			_reveal_nearby(float(result.get("radius", 220.0)))
		"dash":
			_lightning_dash(facing, float(result.get("damage", 0.0)),
				float(result.get("radius", 120.0)))
		_:
			_lightning_burst(float(result.get("damage", 0.0)),
				float(result.get("radius", 96.0)))


func _lightning_burst(damage: float, radius: float) -> void:
	var hit := 0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.dead:
			continue
		if enemy.global_position.distance_to(global_position) > radius:
			continue
		enemy.receive_hit(damage, global_position, 120.0, true)
		hit += 1
	_bolt_fx(global_position, radius)
	if hit > 0:
		Game.notify("Static Spark arcs through %d enemies." % hit)
	else:
		Game.notify("Static Spark cracks over empty air.")


func _lightning_dash(direction: Vector2, damage: float, radius: float) -> void:
	var move := direction.normalized() * 92.0
	var collision := move_and_collide(move)
	if collision != null:
		global_position -= direction.normalized() * 18.0
	_lightning_burst(damage, radius)


func _reveal_nearby(radius: float) -> void:
	var found := 0
	for node: Node in get_tree().get_nodes_in_group("interactable"):
		var other := node as Node2D
		if other == null:
			continue
		if other.global_position.distance_to(global_position) <= radius:
			found += 1
	var region := Game.current_region
	var lore_still_hidden := false
	var lore_id := String(StoryDB.region(region).get("lore", ""))
	if lore_id != "" and not Game.lore_known(lore_id):
		lore_still_hidden = true
	_bolt_fx(global_position, radius * 0.6)
	if lore_still_hidden:
		Game.notify("Storm Sight: something written is close by. Look for the old stone.")
	else:
		Game.notify("Storm Sight: %d points of interest within reach." % found)


func _bolt_fx(at: Vector2, radius: float) -> void:
	var bolt := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("fx")
	frames.set_animation_speed("fx", 18.0)
	frames.set_animation_loop("fx", false)
	var tex: Texture2D = load("res://assets/art/fx/power_bolt.png")
	for i in 3:
		var slice := AtlasTexture.new()
		slice.atlas = tex
		slice.region = Rect2(i * 64, 0, 64, 160)
		frames.add_frame("fx", slice)
	bolt.sprite_frames = frames
	bolt.position = at + Vector2(0, -46)
	bolt.z_index = 40
	bolt.scale = Vector2(clampf(radius / 120.0, 0.7, 1.6), clampf(radius / 120.0, 0.7, 1.6))
	get_parent().add_child(bolt)
	bolt.play("fx")
	bolt.animation_finished.connect(bolt.queue_free)
	var cam := get_viewport().get_camera_2d()
	if cam != null and cam.has_method("shake"):
		cam.call("shake", 3.0, 0.35)
	Router.flash(Color(0.72, 0.86, 1.0, 0.35), 0.18)


func _start_attack(kind: String) -> void:
	if state == State.DODGE or state == State.HURT or state == State.DEAD:
		return
	var style := Game.weapon_style()
	_attack_style = style
	var max_combo := int(style.get("combo", 3))
	if _combo_timer > 0.0 and kind == "light" and _attack_kind == "light":
		_attack_index = mini(_attack_index + 1, mini(max_combo, ATTACKS["light"].size()) - 1)
	else:
		_attack_index = 0
	var list: Array = ATTACKS[kind]
	var idx := _attack_index
	if kind == "heavy":
		idx = _heavy_alt % ATTACKS["heavy"].size()
		_heavy_alt += 1
	_attack_data = list[idx].duplicate(true)
	var speed := maxf(0.5, float(style.get("speed", 1.0)))
	_attack_data["duration"] = float(_attack_data["duration"]) / speed
	_attack_data["hit_start"] = float(_attack_data["hit_start"]) / speed
	_attack_data["hit_end"] = float(_attack_data["hit_end"]) / speed
	if String(style.get("anim", "punch")) == "shoot":
		_attack_data["anim"] = "shoot"
	elif String(style.get("anim", "punch")) == "chop" and kind == "heavy":
		_attack_data["anim"] = "chop"
	var cost := float(_attack_data["stamina"]) * (0.6 + float(style.get("stamina", 5.0)) / 12.0)
	if stamina < cost:
		Audio.play_sfx("ui_back", 0.06, 0.5)
		Game.notify("Too tired to attack.")
		return
	stamina = maxf(0.0, stamina - cost)
	stamina_changed.emit(stamina, Game.stamina_max())
	_regen_delay = REGEN_DELAY
	state = State.ATTACK
	_attack_kind = kind
	_attack_time = 0.0
	_hit_targets.clear()
	_hitbox_on = false
	_ranged_pending = bool(style.get("ranged", false))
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
	if _ranged_pending and _attack_time >= float(_attack_data["hit_start"]):
		_ranged_pending = false
		_fire_arrow()
	if not Game.weapon_style().get("ranged", false):
		if _attack_time >= float(_attack_data["hit_start"]) \
				and _attack_time <= float(_attack_data["hit_end"]):
			_enable_hitbox(true)
			_collect_hits()
		else:
			_enable_hitbox(false)
	if _attack_time >= dur:
		_enable_hitbox(false)
		state = State.IDLE
		var combo_cap := mini(int(_attack_style.get("combo", 3)), 3)
		_combo_timer = COMBO_WINDOW if _attack_kind == "light" and _attack_index < combo_cap - 1 else 0.0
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


func _fire_arrow() -> void:
	var style := Game.weapon_style()
	var base := Game.attack_damage() + Game.weapon_bonus()
	var dmg := base * float(style.get("damage", 1.0))
	var crit := randf() < Game.crit_chance()
	if crit:
		dmg *= Game.crit_multiplier()
	var arrow := ArrowProjectile.new()
	arrow.position = global_position + Vector2(0, -14)
	get_parent().add_child(arrow)
	arrow.setup(arrow.position, _attack_dir, dmg,
		float(style.get("knockback", 60.0)), crit, self)
	arrow.z_index = 12
	Audio.play_sfx("whiff", 0.12, 0.4)
	CombatFX.effect(get_parent(), global_position - Vector2(0, 12), "dust")


func _enable_hitbox(on: bool) -> void:
	if on == _hitbox_on:
		return
	_hitbox_on = on
	attack_shape.disabled = not on
	attack_area.monitoring = on
	if on:
		var style := Game.weapon_style()
		var reach := float(_attack_data["reach"]) * (float(style.get("reach", 24.0)) / 24.0)
		var radius := float(_attack_data["radius"]) * (float(style.get("radius", 13.0)) / 13.0)
		var shape := attack_shape.shape as CircleShape2D
		shape.radius = radius
		attack_area.position = Vector2(0, -14) + _attack_dir * reach * 0.6


func _collect_hits() -> void:
	if not _hitbox_on:
		return
	var style := Game.weapon_style()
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
		var dmg := base * float(_attack_data["damage"]) * float(style.get("damage", 1.0))
		if _attack_kind == "heavy" and Game.has_skill("Power Strike"):
			dmg += 6.0
		if _attack_kind == "light" and Game.has_skill("Thunder Fist"):
			dmg += 4.0
		var crit := randf() < Game.crit_chance()
		if crit:
			dmg *= Game.crit_multiplier()
		var heavy := bool(_attack_data["heavy"]) or _attack_index == 2
		target.call("receive_hit", dmg, global_position,
			float(_attack_data["knockback"]) * (float(style.get("knockback", 120.0)) / 120.0),
			heavy, self)
		if crit:
			CombatFX.popup(get_parent(), target.global_position - Vector2(0, 34),
				"CRIT", UITheme.GOLD)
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
	stamina_changed.emit(stamina, Game.stamina_max())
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
		CombatFX.effect(get_parent(), global_position - Vector2(0, 2), "dust")
		camera.shake(1.2, 0.12)


func _handle_hurt(delta: float) -> void:
	_hurt_time -= delta
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	if _hurt_time <= 0.0:
		state = State.IDLE


func _break_guard() -> void:
	state = State.HURT
	_hurt_time = GUARD_BREAK_TIME
	_guard_break = 0.9
	block_time = 0.0
	Audio.play_sfx("ui_back", 0.05, 0.7)
	Game.notify("Guard broken!")
	CombatFX.popup(get_parent(), global_position - Vector2(0, 30), "GUARD BREAK",
		UITheme.MUTED)


func receive_hit(amount: float, from: Vector2, knockback: float, heavy: bool = false,
		attacker: Node = null) -> void:
	if state == State.DEAD or invulnerable > 0.0:
		return
	if state == State.BLOCK:
		var dir_to_attacker := (from - global_position).normalized()
		var facing_them := facing.dot(dir_to_attacker) > 0.1
		if facing_them:
			if block_time <= PARRY_WINDOW:
				_perfect_parry(attacker)
				return
			var cost := 8.0 + amount * 0.8
			if stamina >= cost:
				stamina -= cost
				stamina_changed.emit(stamina, Game.stamina_max())
				_regen_delay = REGEN_DELAY
				health = maxf(0.0, health - amount * 0.25)
				Game.player_health = health
				health_changed.emit(health, Game.player_max_health)
				velocity = dir_to_attacker * knockback * 0.35
				invulnerable = 0.2
				blocked.emit()
				Audio.play_sfx("hit_flesh", 0.12, 0.6)
				camera.shake(2.2, 0.18)
				CombatFX.effect(get_parent(), global_position - Vector2(0, 14), "spark")
				CombatFX.popup(get_parent(), global_position - Vector2(0, 30),
					"BLOCK", UITheme.MUTED)
				return
			_break_guard()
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


func _perfect_parry(attacker: Node) -> void:
	invulnerable = 0.3
	stamina = maxf(0.0, stamina - 6.0)
	stamina_changed.emit(stamina, Game.stamina_max())
	_guard_break = 0.0
	parried.emit()
	Audio.play_sfx("ui_confirm", 0.05, 1.0)
	camera.shake(3.0, 0.2)
	CombatFX.hitstop(0.09, 0.05)
	CombatFX.effect(get_parent(), global_position + facing * 18.0 - Vector2(0, 14), "spark")
	CombatFX.popup(get_parent(), global_position - Vector2(0, 34), "PARRY", UITheme.GOLD)
	if attacker != null and is_instance_valid(attacker) \
			and attacker.has_method("stagger"):
		attacker.call("stagger", 0.85)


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
		State.BLOCK:
			anim = "block"
		State.DEAD:
			anim = "death"
		_:
			anim = "idle"
	if _action_time > 0.0 and state in [State.IDLE, State.MOVE] and _action_anim != "":
		anim = _action_anim
	_play(anim)
	# Movement clips follow the actual speed so footfalls line up with motion.
	if anim == "walk" or anim == "run":
		sprite.speed_scale = clampf(velocity.length() / WALK_SPEED, 0.55, 1.9)
	else:
		sprite.speed_scale = 1.0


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


func _update_camera(delta: float) -> void:
	if camera == null:
		return
	var target := velocity * 0.085
	target = target.limit_length(26.0)
	_cam_offset = _cam_offset.lerp(target, clampf(delta * 6.0, 0.0, 1.0))
	camera.offset = _cam_offset


func _refresh_equipment() -> void:
	var weapon := String(Game.equipment.get("weapon", ""))
	var armor := String(Game.equipment.get("armor", ""))
	var sig := weapon + "|" + armor
	if sig == _equip_signature:
		return
	_equip_signature = sig
	if _weapon_sprite != null:
		var wpath := "res://assets/art/weapons/%s.png" % (weapon if weapon != "" else "fist")
		if weapon != "" and ResourceLoader.exists(wpath):
			_weapon_sprite.texture = load(wpath)
			_weapon_sprite.visible = true
		else:
			_weapon_sprite.visible = false
	if _armor_sprite != null:
		var apath := "res://assets/art/armor/%s.png" % armor
		if armor != "" and ResourceLoader.exists(apath):
			_armor_sprite.texture = load(apath)
			_armor_sprite.visible = true
			_armor_sprite.offset = SpriteLibrary.sprite_offset("player")
		else:
			_armor_sprite.visible = false


func _update_equipment_pose() -> void:
	if _weapon_sprite == null or not _weapon_sprite.visible:
		return
	var dir_name := SpriteLibrary.dir_name(facing)
	var side := 1.0 if facing.x >= 0.0 else -1.0
	var base := Vector2(side * 7.0, -13.0)
	var angle := facing.angle()
	if state == State.ATTACK:
		var t := clampf(_attack_time / maxf(0.01, float(_attack_data.get("duration", 0.3))), 0.0, 1.0)
		angle += lerpf(-0.9, 0.9, t) * side
		base += facing * lerpf(4.0, 16.0, t)
	elif state == State.BLOCK:
		angle = facing.angle() + PI * 0.5 * side
		base = Vector2(side * 5.0, -16.0)
	elif dir_name == "n":
		base.y -= 3.0
	_weapon_sprite.position = base
	_weapon_sprite.rotation = angle
	_weapon_sprite.flip_v = side < 0.0


func facing_name() -> String:
	return SpriteLibrary.dir_name(facing)
