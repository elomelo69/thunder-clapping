class_name Npc
extends StaticBody2D
## A villager standing in the world. The world owns their dialogue; this node
## handles presentation and an interaction volume.

@export var npc_id: String = "villager"
@export var speaker: String = "Villager"
@export var sheet_name: String = "npc_villager"
@export var face_dir: String = "s"
## Optional daily routine: [[hour, tile_x, tile_y], ...]. The world and the
## guild hall call tick_schedule so adventurers actually move through the day.
@export var schedule: Array = []
@export var walk_speed: float = 34.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var zone: InteractZone = $InteractZone

var _schedule_tile := Vector2.ZERO
var _has_schedule_tile := false


func _ready() -> void:
	sprite.sprite_frames = SpriteLibrary.build(sheet_name)
	sprite.offset = SpriteLibrary.sprite_offset(sheet_name)
	sprite.play("idle_%s" % face_dir)
	zone.prompt = "Talk to %s" % speaker


## Scaled tile coordinates (the same space the world builders use).
func tile_to_world(tile: Vector2) -> Vector2:
	return Vector2(tile.x * 32.0 + 16.0, tile.y * 32.0 + 16.0)


func tick_schedule(hour: float, delta: float) -> void:
	if schedule.is_empty():
		return
	var entry: Array = schedule[0]
	for candidate: Array in schedule:
		if hour >= float(candidate[0]):
			entry = candidate
	var target := tile_to_world(Vector2(float(entry[1]), float(entry[2])))
	if not _has_schedule_tile:
		_schedule_tile = target
		_has_schedule_tile = true
	if global_position.distance_to(target) < 3.0:
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle_%s" % face_dir):
			sprite.play("idle_%s" % face_dir)
		return
	var dir := (target - global_position).normalized()
	set_facing(dir)
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("walk_%s" % face_dir):
		sprite.play("walk_%s" % face_dir)
	# Collision-aware step: do not walk into world geometry or through the
	# player. The next position is tested against the solid layer before it is
	# applied, so a blocked NPC simply waits for its route to clear.
	var next := global_position.move_toward(target, walk_speed * delta)
	var space := get_world_2d().direct_space_state if is_inside_tree() else null
	if space != null:
		var query := PhysicsPointQueryParameters2D.new()
		query.position = next
		query.collision_mask = 1
		query.collide_with_areas = false
		query.collide_with_bodies = true
		if not space.intersect_point(query).is_empty():
			return
	var player_node := get_tree().get_first_node_in_group("player")
	if player_node is Node2D and next.distance_to((player_node as Node2D).global_position) < 20.0:
		return
	global_position = next


func set_facing(dir: Vector2) -> void:
	face_dir = SpriteLibrary.dir_name(dir)
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle_%s" % face_dir):
		sprite.play("idle_%s" % face_dir)
