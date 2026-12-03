class_name WeatherSystem
extends Node2D
## Rain, drifting fog and lightning. Follows the player so the weather reads
## everywhere in the region without baking it into the map.

signal lightning

var rain: CPUParticles2D
var splash: CPUParticles2D
var snow: CPUParticles2D
var _fog: Array[Sprite2D] = []
var _player: Node2D
var _bolt_timer := 6.0
var _current := "clear"
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	z_index = 30

	rain = CPUParticles2D.new()
	rain.name = "Rain"
	rain.amount = 340
	rain.lifetime = 1.05
	rain.preprocess = 1.0
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(380, 20)
	rain.direction = Vector2(0.22, 1.0)
	rain.spread = 4.0
	rain.gravity = Vector2(0, 90)
	rain.initial_velocity_min = 300.0
	rain.initial_velocity_max = 380.0
	rain.scale_amount_min = 0.8
	rain.scale_amount_max = 1.4
	rain.texture = load("res://assets/art/fx/rain.png")
	rain.emitting = false
	rain.z_index = 25
	add_child(rain)

	# Splashes on the ground sell the weight of the rain under the player.
	splash = CPUParticles2D.new()
	splash.name = "Splash"
	splash.amount = 34
	splash.lifetime = 0.55
	splash.preprocess = 0.5
	splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	splash.emission_rect_extents = Vector2(320, 140)
	splash.direction = Vector2(0, -1)
	splash.spread = 35.0
	splash.gravity = Vector2(0, 180)
	splash.initial_velocity_min = 14.0
	splash.initial_velocity_max = 46.0
	splash.scale_amount_min = 0.7
	splash.scale_amount_max = 1.3
	splash.texture = load("res://assets/art/fx/splash.png")
	splash.emitting = false
	splash.z_index = 3
	add_child(splash)

	# Snow is its own emitter: slow, drifting and additive, so Frostveil reads
	# as cold rather than as white rain.
	snow = CPUParticles2D.new()
	snow.name = "Snow"
	snow.amount = 240
	snow.lifetime = 6.0
	snow.preprocess = 3.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(400, 8)
	snow.direction = Vector2(0.3, 1.0)
	snow.spread = 10.0
	snow.gravity = Vector2(0, 70)
	snow.initial_velocity_min = 40.0
	snow.initial_velocity_max = 70.0
	snow.damping_min = 2.0
	snow.damping_max = 6.0
	snow.angular_velocity_min = -40.0
	snow.angular_velocity_max = 40.0
	snow.scale_amount_min = 0.7
	snow.scale_amount_max = 1.6
	snow.texture = load("res://assets/art/fx/snow.png")
	snow.emitting = false
	snow.z_index = 26
	add_child(snow)

	for i in 5:
		var fog := Sprite2D.new()
		fog.texture = load("res://assets/art/fx/fog.png")
		fog.region_enabled = true
		fog.region_rect = Rect2(96 * (i % 3), 0, 96, 48)
		fog.scale = Vector2(_rng.randf_range(2.4, 4.2), _rng.randf_range(1.4, 2.2))
		fog.modulate = Color(0.82, 0.88, 0.9, 0.0)
		fog.position = Vector2(_rng.randf_range(-280, 280), _rng.randf_range(-180, 180))
		fog.z_index = 18
		add_child(fog)
		_fog.append(fog)

	_player = get_tree().get_first_node_in_group("player") as Node2D


func set_weather(kind: String) -> void:
	_current = kind
	Game.weather = kind
	rain.emitting = kind == "rain" or kind == "storm"
	splash.emitting = rain.emitting
	snow.emitting = kind == "snow"
	if kind == "snow":
		rain.amount = 0
		splash.amount = 0
	elif kind == "storm":
		rain.amount = 420
		splash.amount = 44
	elif kind == "rain":
		rain.amount = 300
		splash.amount = 30
	_bolt_timer = _rng.randf_range(2.5, 6.0)


func current() -> String:
	return _current


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		return
	global_position = _player.global_position
	snow.emitting = _current == "snow"
	snow.position = Vector2(0, -200)
	rain.position = Vector2(0, -210)
	rain.emitting = _current == "rain" or _current == "storm"
	splash.emitting = rain.emitting
	splash.position = Vector2(0, 70)
	for i in _fog.size():
		var fog := _fog[i]
		fog.position.x += (6.0 + i * 1.7) * delta
		if fog.position.x > 300.0:
			fog.position.x = -300.0
			fog.position.y = _rng.randf_range(-170, 170)
	var fog_target := 0.0
	if _current == "fog" or Game.is_night():
		fog_target = 0.12
	if _current == "storm":
		fog_target = 0.07
	if _current == "snow":
		fog_target = 0.09
	for fog in _fog:
		fog.modulate.a = lerpf(fog.modulate.a, fog_target, delta * 0.8)
	if _current == "storm" and not Game.is_night():
		_bolt_timer -= delta
		if _bolt_timer <= 0.0:
			_bolt_timer = _rng.randf_range(7.0, 16.0)
			_strike()


func _strike() -> void:
	var bolt := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("fx")
	frames.set_animation_speed("fx", 18.0)
	frames.set_animation_loop("fx", false)
	var tex: Texture2D = load("res://assets/art/fx/bolt.png")
	for i in 3:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * 64, 0, 64, 160)
		frames.add_frame("fx", at)
	bolt.sprite_frames = frames
	bolt.position = Vector2(_rng.randf_range(-230, 230), -250)
	bolt.z_index = 24
	add_child(bolt)
	bolt.play("fx")
	bolt.animation_finished.connect(bolt.queue_free)
	lightning.emit()
	Audio.play_sfx("thunder", 0.05, 0.9)
