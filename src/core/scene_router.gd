extends Node
## Full-screen fade transitions between scenes.

var _layer: CanvasLayer
var _fade: ColorRect
var transitioning := false
var _quitting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 128
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.035, 0.03, 0.06, 1.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_fade)
	await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, 0.7)


func change_scene(path: String, hold: float = 0.35) -> void:
	if transitioning:
		return
	transitioning = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, hold)
	await tw.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "modulate:a", 0.0, hold + 0.1)
	await tw2.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transitioning = false


func quit_game() -> void:
	## Stop audio, let the audio server release its playbacks, then quit cleanly.
	## Calling SceneTree.quit() in the same frame leaves those objects behind.
	if _quitting:
		return
	_quitting = true
	Audio.shutdown()
	await get_tree().process_frame
	get_tree().quit()


func fade_out(duration: float = 0.4) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, duration)
	await tw.finished


func fade_in(duration: float = 0.4) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, duration)
	await tw.finished


func flash(color: Color = Color(1, 1, 1, 0.8), duration: float = 0.12) -> void:
	var rect := ColorRect.new()
	if Game.reduce_flashes:
		color.a *= 0.35
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(rect)
	var tw := create_tween()
	tw.tween_property(rect, "modulate:a", 0.0, duration)
	tw.tween_callback(rect.queue_free)
