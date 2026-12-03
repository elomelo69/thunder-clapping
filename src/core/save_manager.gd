extends Node
## Single-slot JSON save file, plus a position hint for the world spawn.

const SAVE_PATH := "user://thunder_clapping_save.json"

var loaded_position := Vector2.ZERO
var _last_slotted := {}


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game(player_position: Vector2 = Vector2.INF) -> bool:
	if not Game.run_active:
		return false
	var data: Dictionary = Game.get_save_data()
	if player_position != Vector2.INF:
		data["position"] = [player_position.x, player_position.y]
	else:
		data["position"] = [Game.checkpoint.x, Game.checkpoint.y]
	data["saved_at"] = Time.get_datetime_string_from_system()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Cannot write save file")
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	Game.apply_save_data(data)
	var pos: Array = data.get("position", []) as Array
	if pos.size() >= 2:
		loaded_position = Vector2(float(pos[0]), float(pos[1]))
	else:
		loaded_position = Game.checkpoint
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
