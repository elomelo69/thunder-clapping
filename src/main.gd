extends Node


func _ready() -> void:
	await get_tree().process_frame
	Router.change_scene("res://src/ui/main_menu.tscn", 0.2)
