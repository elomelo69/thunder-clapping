class_name ShakeCamera
extends Camera2D
## Additive trauma-based shake that never fights the smoothing system.

var _time_left := 0.0
var _duration := 0.0
var _strength := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	process_priority = 10


func shake(strength: float, duration: float = 0.22) -> void:
	# Accessibility: the option scales the trauma, it does not disable feedback.
	if Game.reduce_shake:
		strength *= 0.35
	_strength = maxf(_strength * 0.6, strength)
	_duration = maxf(0.01, duration)
	_time_left = _duration


func _process(delta: float) -> void:
	if _time_left > 0.0:
		_time_left = maxf(0.0, _time_left - delta)
		var k := _time_left / _duration
		offset = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) \
			* _strength * k * k
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO
