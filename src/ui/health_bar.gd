class_name WorldHealthBar
extends Node2D
## Tiny world-space health bar drawn above monsters.

var ratio: float = 1.0
var max_width: float = 26.0


func _ready() -> void:
	var parent := get_parent()
	if parent is Enemy:
		var e := parent as Enemy
		e.health_changed.connect(func(cur: float, mx: float) -> void:
			ratio = clampf(cur / maxf(1.0, mx), 0.0, 1.0)
			queue_redraw())
	queue_redraw()


func _draw() -> void:
	var w := max_width
	draw_rect(Rect2(-w * 0.5 - 1, -1, w + 2, 5), Color(0.06, 0.05, 0.07, 0.85))
	draw_rect(Rect2(-w * 0.5, 0, w * ratio, 3), Color(0.82, 0.25, 0.22))
	draw_rect(Rect2(-w * 0.5, 0, w * ratio, 1), Color(0.96, 0.55, 0.42))
