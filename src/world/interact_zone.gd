class_name InteractZone
extends Area2D
## Generic "press E" volume. Emits `used` so any system can react without
## coupling the interactable to the player.

signal used(player: Node)

@export var prompt: String = "Interact"
@export var enabled: bool = true


func _ready() -> void:
	collision_layer = 128
	collision_mask = 0
	monitoring = false
	monitorable = true


func get_prompt(_player: Node) -> String:
	return prompt if enabled else ""


func interact(player: Node) -> void:
	if enabled:
		used.emit(player)
