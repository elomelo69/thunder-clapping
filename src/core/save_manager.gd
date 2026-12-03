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
	# Only a readable, valid primary is rotated; otherwise an already-corrupt
	# file would overwrite the one good backup generation.
	var backup := _backup_path(path)
	if FileAccess.file_exists(path):
		var current := _read_save(path)
		if current.is_empty() or not _valid_payload(current):
			push_warning("Not rotating an invalid save into the backup slot.")
		else:
			_remove_file(backup)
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
	# The primary file can be readable JSON but invalid (an interrupted or
	# hand-edited write). Fall through to the same-generation backup instead of
	# refusing to load at all.
	for candidate: String in [path, _backup_path(path)]:
		if not FileAccess.file_exists(candidate):
			continue
		var data := _read_save(candidate)
		if data.is_empty():
			push_warning("Save file is unreadable, trying the backup: " + candidate)
			continue
		if not _valid_payload(data):
			push_warning("Save data failed validation: " + candidate)
			continue
		Game.apply_save_data(data)
		loaded_position = _read_position(data, Game.checkpoint)
		return true
	return false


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
	if not _is_number(d.get("coins", 0)) or int(d.get("coins", 0)) < 0:
		return false
	for key: String in ["player_health", "player_max_health", "player_stamina", "time_of_day"]:
		if not _is_finite_number(d.get(key, 0.0)):
			return false
	if float(d.get("player_max_health", 0.0)) <= 0.0:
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
	# Items are the player's currency-adjacent state: reject negative or
	# non-numeric stacks rather than letting them poison the shop and crafting.
	var inventory: Dictionary = d.get("inventory", {})
	for id: Variant in inventory:
		if typeof(id) != TYPE_STRING and typeof(id) != TYPE_STRING_NAME:
			return false
		if not _is_number(inventory[id]) or int(inventory[id]) < 0:
			return false
	var equipment: Dictionary = d.get("equipment", {})
	for slot: Variant in equipment:
		if typeof(equipment[slot]) != TYPE_STRING:
			return false
	# Phase 4 fields are optional so older saves still load with defaults,
	# but when present they must be sane.
	if d.has("skill_points"):
		if not _is_number(d["skill_points"]) or int(d["skill_points"]) < 0:
			return false
	if d.has("attributes"):
		if typeof(d["attributes"]) != TYPE_DICTIONARY:
			return false
		var attrs: Dictionary = d["attributes"]
		for key: String in Game.ATTRIBUTES:
			if not _is_number(attrs.get(key, 3)) or int(attrs.get(key, 3)) < 1:
				return false
	# Phase 5 fields are optional so older saves keep loading, but a present
	# value must be sane. Storage is another currency-adjacent inventory.
	if d.has("house_level") and (not _is_number(d["house_level"]) or int(d["house_level"]) < 0):
		return false
	if d.has("farm_expansion") and (not _is_number(d["farm_expansion"]) or int(d["farm_expansion"]) < 0):
		return false
	if d.has("craft_xp") and (not _is_number(d["craft_xp"]) or int(d["craft_xp"]) < 0):
		return false
	if d.has("buildings") and typeof(d["buildings"]) != TYPE_DICTIONARY:
		return false
	if d.has("ledger_today") and typeof(d["ledger_today"]) != TYPE_DICTIONARY:
		return false
	if d.has("market") and typeof(d["market"]) != TYPE_DICTIONARY:
		return false
	if d.has("daily_orders") and typeof(d["daily_orders"]) != TYPE_ARRAY:
		return false
	if d.has("storage"):
		if typeof(d["storage"]) != TYPE_DICTIONARY:
			return false
		var stored: Dictionary = d["storage"]
		for key: Variant in stored:
			if typeof(key) != TYPE_STRING and typeof(key) != TYPE_STRING_NAME:
				return false
			if not _is_number(stored[key]) or int(stored[key]) < 0:
				return false
	if d.has("livestock"):
		if typeof(d["livestock"]) != TYPE_ARRAY:
			return false
		for animal: Variant in d["livestock"]:
			if typeof(animal) != TYPE_DICTIONARY:
				return false
			if not Game.ANIMALS.has(String((animal as Dictionary).get("kind", ""))):
				return false
	# Phase 6 fields are optional for older saves, but present values must be
	# sane. Ranks are clamped by Game.apply_save_data; the file layer only
	# rejects values that would corrupt the quest log silently.
	if d.has("guild_rank"):
		if not _is_number(d["guild_rank"]) or int(d["guild_rank"]) < 0 \
				or int(d["guild_rank"]) >= QuestDB.RANK_ORDER.size():
			return false
	for key: String in ["quests", "completed_quests", "achievements", "titles",
			"secrets_found"]:
		if d.has(key) and typeof(d[key]) != TYPE_ARRAY:
			return false
	if d.has("quests"):
		for entry: Variant in d["quests"]:
			if typeof(entry) != TYPE_DICTIONARY:
				return false
			if QuestDB.quest_by_id(String((entry as Dictionary).get("id", ""))).is_empty():
				return false
	for key: String in ["reputation", "dungeon_state", "stats", "exam",
			"pending_defense", "visited_regions", "escort", "rival"]:
		if d.has(key) and typeof(d[key]) != TYPE_DICTIONARY:
			return false
	if d.has("dungeon_state"):
		var dungeons: Dictionary = d["dungeon_state"]
		for id: Variant in dungeons:
			if not QuestDB.DUNGEONS.has(String(id)):
				return false
			if typeof(dungeons[id]) != TYPE_DICTIONARY:
				return false
	if d.has("stats"):
		var saved_stats: Dictionary = d["stats"]
		for key: Variant in saved_stats:
			if not _is_number(saved_stats[key]) or int(saved_stats[key]) < 0:
				return false
	if d.has("active_title") and typeof(d["active_title"]) != TYPE_STRING:
		return false
	# Phase 7 campaign fields are optional so Phase 6 saves keep loading, but a
	# present value must be usable: a chapter past the campaign or a region id
	# the game no longer knows would strand the player somewhere unreachable.
	if d.has("chapter") and (not _is_number(d["chapter"]) or int(d["chapter"]) < 1
			or int(d["chapter"]) > StoryDB.chapter_count()):
		return false
	for key: String in ["chapters_seen", "story_seen", "lore_found",
			"discovered_regions", "travel_points", "abilities", "festivals_seen"]:
		if d.has(key) and typeof(d[key]) != TYPE_ARRAY:
			return false
	for key: String in ["relationships", "power_ready"]:
		if d.has(key) and typeof(d[key]) != TYPE_DICTIONARY:
			return false
	if d.has("current_region") and typeof(d["current_region"]) != TYPE_STRING:
		return false
	return true


func _is_finite_number(value: Variant) -> bool:
	if not _is_number(value):
		return false
	return is_finite(float(value))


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
