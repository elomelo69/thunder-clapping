class_name Hurtbox
extends Area2D
## Marks an actor as damageable. Attack areas read `actor` off the hit hurtbox.

@export var actor_path: NodePath

var actor: Node


func _ready() -> void:
	actor = get_parent() if actor_path.is_empty() else get_node_or_null(actor_path)
