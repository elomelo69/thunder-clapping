extends Node
## Single-slot JSON save file with an atomic write and a one-generation backup.
## A malformed or partially written save never replaces the last good state.

const SAVE_PATH := "user://thunder_clapping_save.json"
const SAVE_VERSION := 2

var loaded_position := Vector2.ZERO


func _backup_path(path: String) -> String:
	return path + ".bak"


func _temp_path(path: String) -> String:
	return path + ".tmp"


func has_save(path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(_backup_path(path))


func save_game(player_position: Vector2 = Vector2.INF, path: String = SAVE_PATH) -> bool:
	if not Game.run_active:
		return false
	var data: Dictionary = Game.get_save_data()
	if player_position != Vector2.INF:
		data["position"] = [player_position.x, player_position.y]
	else:
		data["position"] = [Game.checkpoint.x, Game.checkpoint.y]
	data["saved_at"] = Time.get_datetime_string_from_system()
	data["version"] = SAVE_VERSION

	var temp := _temp_path(path)
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if f == null:
		push_warning("Cannot write save file: " + temp)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	var write_error := f.get_error()
	f.close()
	if write_error != OK:
		push_warning("Save write failed with error %d" % write_error)
		_remove_file(temp)
		return false

	# Keep the previous save as a fallback, then move the new file into place.
	var backup := _backup_path(path)
	_remove_file(backup)
	if FileAccess.file_exists(path):
		var backup_error := DirAccess.rename_absolute(_absolute(path), _absolute(backup))
		if backup_error != OK:
			push_warning("Could not rotate save backup (error %d)" % backup_error)
	var rename_error := DirAccess.rename_absolute(_absolute(temp), _absolute(path))
	if rename_error != OK:
		push_warning("Could not replace save file (error %d)" % rename_error)
		if FileAccess.file_exists(backup):
			DirAccess.rename_absolute(_absolute(backup), _absolute(path))
		_remove_file(temp)
		return false
	return true


func load_game(path: String = SAVE_PATH) -> bool:
	var data := _read_save(path)
	var used := path
	if data.is_empty():
		data = _read_save(_backup_path(path))
		used = _backup_path(path)
	if data.is_empty():
		return false
	if not _valid_payload(data):
		push_warning("Save data failed validation: " + used)
		return false
	Game.apply_save_data(data)
	loaded_position = _read_position(data, Game.checkpoint)
	return true


func delete_save(path: String = SAVE_PATH) -> void:
	_remove_file(path)
	_remove_file(_backup_path(path))
	_remove_file(_temp_path(path))


func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	# Reject saves from a newer schema rather than silently mangling them.
	if int(data.get("version", 1)) > SAVE_VERSION:
		return {}
	return data


func _valid_payload(d: Dictionary) -> bool:
	if not _is_number(d.get("coins", 0)):
		return false
	for key: String in ["player_health", "player_max_health", "player_stamina", "time_of_day"]:
		if not _is_number(d.get(key, 0.0)):
			return false
	for key: String in ["inventory", "flags", "farm", "killed", "equipment", "contract"]:
		if typeof(d.get(key)) != TYPE_DICTIONARY:
			return false
	for key: String in ["skills", "commissions"]:
		if typeof(d.get(key)) != TYPE_ARRAY:
			return false
	if not _valid_vector(d.get("checkpoint")):
		return false
	if d.has("position") and not _valid_vector(d.get("position")):
		return false
	return true


func _valid_vector(value: Variant) -> bool:
	if typeof(value) != TYPE_ARRAY:
		return false
	var arr: Array = value
	if arr.size() < 2:
		return false
	return _is_number(arr[0]) and _is_number(arr[1]) \
		and is_finite(float(arr[0])) and is_finite(float(arr[1]))


func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _read_position(d: Dictionary, fallback: Vector2) -> Vector2:
	if not _valid_vector(d.get("position")):
		return fallback
	var arr: Array = d["position"]
	return Vector2(float(arr[0]), float(arr[1]))


func _remove_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	DirAccess.remove_absolute(_absolute(path))


func _absolute(path: String) -> String:
	return ProjectSettings.globalize_path(path)
