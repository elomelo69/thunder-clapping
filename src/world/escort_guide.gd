class_name EscortGuide
extends Npc
## Talukdar walking Ashraful from the awakening clearing to Ashmara.
##
## He is a real guide, not an objective marker: he walks a route built from the
## painted road, waits whenever the player falls behind, pauses at checkpoints,
## faces whoever he is talking to, and can always be recovered if he is pushed
## off the road or a save is loaded mid-escort.

signal arrived
signal resumed

enum GuideState { WAITING, WALKING, PAUSED, ARRIVED }

## World-space route; the world fills it from the painted road so every leg is
## reachable with the player's own collision shape.
var route: PackedVector2Array = PackedVector2Array()
## Route indices where the guide stops, turns to the player and says his line.
var checkpoints: Array = []
var route_index := 0
var escort_speed := 88.0
## The guide stops when the player is further away than this and starts again
## as soon as they are inside resume_distance, so he never outruns them.
var wait_distance := 150.0
var resume_distance := 112.0

var state: GuideState = GuideState.WAITING
var started := false
var finished := false
var player: Player = null
var builder: WorldBuilder = null

var _pause_time := 0.0
var _marker: Node2D = null
var _label: Label = null
var _bob := 0.0
var _stuck_time := 0.0
var _last_pos := Vector2.ZERO
var _moved_since_check := 0.0


func _ready() -> void:
	super._ready()
	# The escort must never disappear behind a canopy: he is the one thing the
	# player is being asked to look at.
	z_index = 2
	zone.prompt = "Talk to Talukdar"
	_build_label()
	_build_marker()
	_last_pos = global_position


func _build_label() -> void:
	_label = UITheme.label(speaker, 8, UITheme.INK)
	_label.theme = UITheme.get_theme()
	_label.position = Vector2(-32, -70)
	_label.size = Vector2(64, 12)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_shadow_color", Color(0.04, 0.03, 0.06, 0.95))
	_label.visible = false
	add_child(_label)


func _build_marker() -> void:
	_marker = Node2D.new()
	_marker.name = "ObjectiveMarker"
	_marker.position = Vector2(0, -84)
	_marker.visible = false
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([
		Vector2(-5, -7), Vector2(5, -7), Vector2(0, 3),
	])
	arrow.color = UITheme.GOLD
	_marker.add_child(arrow)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/art/fx/glow.png")
	glow.modulate = Color(1.0, 0.86, 0.4, 0.5)
	glow.scale = Vector2(0.35, 0.35)
	glow.position = Vector2(0, -2)
	_marker.add_child(glow)
	add_child(_marker)


## Called by the world with the index the escort picks up from. A save loaded
## mid-escort resumes at the nearest road point instead of walking backwards.
func begin(from_index: int = 0) -> void:
	started = true
	finished = false
	route_index = clampi(from_index, 0, maxi(0, route.size() - 1))
	state = GuideState.WALKING
	if _label != null:
		_label.visible = true
	if _marker != null:
		_marker.visible = true
	_last_pos = global_position


func arrive() -> void:
	finished = true
	state = GuideState.ARRIVED
	if _marker != null:
		_marker.visible = false
	if player != null and is_instance_valid(player):
		set_facing(player.global_position - global_position)
	arrived.emit()


func nearest_route_index(to: Vector2) -> int:
	if route.is_empty():
		return 0
	var best := 0
	var best_dist := INF
	for i in route.size():
		var d := route[i].distance_to(to)
		if d < best_dist:
			best_dist = d
			best = i
	return best


func route_progress() -> float:
	if route.is_empty():
		return 0.0
	return float(route_index) / float(route.size())


func _physics_process(delta: float) -> void:
	_bob += delta * 4.0
	if _marker != null and _marker.visible:
		_marker.position.y = -84.0 + sin(_bob) * 2.5
	if not started or finished or route.is_empty():
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()

	# A conversation, cutscene or open panel freezes the walk. He keeps looking
	# at the player instead of strolling away mid-sentence.
	if not player.controllable:
		_stand(toward(to_player))
		return

	match state:
		GuideState.PAUSED:
			_stand(toward(to_player))
			_pause_time -= delta
			if _pause_time <= 0.0:
				state = GuideState.WALKING
				if not checkpoints.is_empty():
					checkpoints.erase(route_index)
			return
		GuideState.WAITING:
			_stand(toward(to_player))
			if dist <= resume_distance:
				state = GuideState.WALKING
				resumed.emit()
			return
		GuideState.ARRIVED:
			_stand(toward(to_player))
			return

	# Walking.
	if dist > wait_distance:
		state = GuideState.WAITING
		_stand(toward(to_player))
		return
	var target := route[route_index]
	if dist > 640.0:
		_recover_to_player()
		return
	if global_position.distance_to(target) <= 5.0:
		_advance_route()
		return
	var dir := (target - global_position).normalized()
	if builder != null:
		var tile := Vector2i(int(target.x / WorldBuilder.TILE), int(target.y / WorldBuilder.TILE))
		if builder.is_blocked(tile.x, tile.y):
			# Never walk into scenery: skip this leg and let the next one carry
			# him. The route is painted on the road, so this is a safety net for
			# a world edit rather than the normal case.
			_advance_route()
			return
	global_position = global_position.move_toward(target, escort_speed * delta)
	_animate("walk", dir)
	_watch_stuck(delta)


func _advance_route() -> void:
	route_index += 1
	if route_index >= route.size():
		route_index = route.size() - 1
		state = GuideState.PAUSED
		_pause_time = 1.2
		arrived.emit()
		return
	if checkpoints.has(route_index):
		state = GuideState.PAUSED
		_pause_time = 1.1
		return
	state = GuideState.WALKING


func _recover_to_player() -> void:
	## The player ran far away (or loaded a save): put the guide on the nearest
	## road point ahead of them rather than leaving him stranded across the map.
	route_index = clampi(nearest_route_index(player.global_position),
		maxi(0, route_index - 1), route.size() - 1)
	global_position = route[route_index] - Vector2(34, 0)
	state = GuideState.WALKING
	_stuck_time = 0.0
	_last_pos = global_position


func _watch_stuck(delta: float) -> void:
	_moved_since_check += global_position.distance_to(_last_pos)
	_last_pos = global_position
	if _moved_since_check > 6.0:
		_stuck_time = 0.0
		_moved_since_check = 0.0
		return
	_stuck_time += delta
	if _stuck_time > 2.0:
		_stuck_time = 0.0
		_moved_since_check = 0.0
		_advance_route()
		if route_index < route.size():
			global_position = route[route_index] - Vector2(34, 0)


func _stand(dir: Vector2) -> void:
	_animate("idle", dir)


func _animate(anim: String, dir: Vector2) -> void:
	if dir.length() > 0.05:
		set_facing(dir)
	var key := "%s_%s" % [anim, face_dir]
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(key):
		if sprite.animation != key or not sprite.is_playing():
			sprite.play(key)


func toward(v: Vector2) -> Vector2:
	return v.normalized() if v.length() > 0.05 else Vector2.DOWN
