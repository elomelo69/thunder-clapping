class_name Npc
extends StaticBody2D
## A villager standing in the world. The world owns their dialogue; this node
## handles presentation and an interaction volume.

@export var npc_id: String = "villager"
@export var speaker: String = "Villager"
@export var sheet_name: String = "npc_villager"
@export var face_dir: String = "s"

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var zone: InteractZone = $InteractZone


func _ready() -> void:
	sprite.sprite_frames = SpriteLibrary.build(sheet_name)
	sprite.offset = SpriteLibrary.sprite_offset(sheet_name)
	sprite.play("idle_%s" % face_dir)
	zone.prompt = "Talk to %s" % speaker


func set_facing(dir: Vector2) -> void:
	face_dir = SpriteLibrary.dir_name(dir)
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle_%s" % face_dir):
		sprite.play("idle_%s" % face_dir)
