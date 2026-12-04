class_name FarmPlot
extends Node2D
## One tilled plot: till -> plant -> water -> fertilize -> grow -> harvest.
## Growth reads the crop's own cycle plus season, weather, soil, fertilizer,
## irrigation and tool tier, so two plots planted on the same day can mature at
## different times and at different quality.

signal harvested(crop_id: String)
## Emitted for each step of the plot loop so the opening tutorial can follow
## what the player actually did instead of guessing from the objective text.
signal tended(action: String)

var plot_id := ""
var expansion := 0
var tilled := false
var crop := ""
var stage := 0
var watered := false
var harvest_ready := false
var growth := 0.0
var soil := 1.0
var fertilizer := ""
var water_days := 0

@onready var soil_sprite: Sprite2D = $Soil
@onready var crop_sprite: Sprite2D = $Crop
@onready var zone: InteractZone = $InteractZone


func _ready() -> void:
	zone.used.connect(_on_used)
	if plot_id != "":
		_load_state()
	zone.prompt = _build_prompt()
	crop_sprite.visible = false
	Game.day_changed.connect(_on_new_day)
	Game.property_changed.connect(_refresh)
	_refresh()


func setup(id: String) -> void:
	plot_id = id
	if is_inside_tree():
		_load_state()
		_refresh()


func unlocked() -> bool:
	return Game.plot_unlocked(expansion)


func _load_state() -> void:
	var st := Game.farm_plot(plot_id)
	tilled = bool(st.get("tilled", false))
	crop = String(st.get("crop", ""))
	stage = int(st.get("stage", 0))
	watered = bool(st.get("watered", false))
	harvest_ready = bool(st.get("ready", false))
	growth = float(st.get("growth", 0.0))
	soil = clampf(float(st.get("soil", 1.0)), 0.6, 1.6)
	fertilizer = String(st.get("fertilizer", ""))
	water_days = int(st.get("water_days", 0))


func _save_state() -> void:
	Game.farm[plot_id] = {
		"tilled": tilled, "crop": crop, "stage": stage,
		"watered": watered, "ready": harvest_ready, "growth": growth,
		"soil": soil, "fertilizer": fertilizer, "water_days": water_days,
	}


func _crop_data() -> Dictionary:
	return ItemDB.CROPS.get(crop, {})


func _stage_time() -> float:
	return maxf(4.0, float(_crop_data().get("stage_time", 14.0)))


func _max_stage() -> int:
	return maxi(1, int(_crop_data().get("stages", 4)) - 1)


func _process(delta: float) -> void:
	if crop == "" or harvest_ready:
		return
	if _weather_waters():
		watered = true
	if not watered:
		if Game.has_irrigation():
			watered = true
			_refresh()
		else:
			return
	var rate := Game.crop_growth_rate(crop, soil, fertilizer != "")
	rate *= 1.0 + float(maxi(0, Game.tool_power("can") - 1)) * 0.05
	growth += delta * rate
	var stage_time := _stage_time()
	while growth >= stage_time and not harvest_ready:
		growth -= stage_time
		stage += 1
		if stage >= _max_stage():
			stage = _max_stage()
			harvest_ready = true
			watered = false
			growth = 0.0
			Audio.play_sfx("pickup", 0.08, 0.3)
			Game.notify("%s is ready to harvest." % String(_crop_data().get("name", crop)))
			break
	_refresh()
	_save_state()


func _weather_waters() -> bool:
	return Game.weather == "rain" or Game.weather == "storm"


func _on_new_day(_day: int) -> void:
	water_days = maxi(0, water_days - 1)
	if water_days <= 0 and not Game.has_irrigation() and not _weather_waters():
		watered = false
	zone.prompt = _build_prompt()
	_refresh()
	_save_state()


func water_plant() -> void:
	if crop != "" and not harvest_ready:
		watered = true
		_refresh()
		_save_state()


func _on_used(player: Node) -> void:
	if not unlocked():
		Audio.play_sfx("ui_back", 0.05, 0.6)
		Game.notify("This field is not yours yet. Buy the south field at your house.")
		return
	if player is Player:
		var anim := "hoe" if crop == "" or harvest_ready else "water"
		(player as Player).swing_at(global_position, anim)
	if not tilled:
		if Game.item_count("hoe") <= 0:
			Game.notify("Find a hoe to till the soil.")
			return
		tilled = true
		soil = clampf(0.94 + float(Game.tool_power("hoe")) * 0.06, 0.9, 1.2)
		Audio.play_sfx("kick", 0.14, 0.35)
		CombatFX.effect(get_parent(), global_position, "dust")
		Game.notify("Soil tilled. Plant a seed.")
		tended.emit("till")
	elif crop == "":
		var seed_id := _first_seed()
		if seed_id == "":
			Game.notify("You have no seeds. Buy some at the market.")
			Audio.play_sfx("ui_back", 0.05, 0.6)
			return
		Game.remove_item(seed_id, 1)
		crop = String(ItemDB.get_item(seed_id)["crop"])
		stage = 0
		harvest_ready = false
		growth = 0.0
		watered = Game.has_irrigation()
		fertilizer = ""
		water_days = 0
		Audio.play_sfx("plant", 0.08, 0.7)
		Game.notify("Planted %s. Water it to help it grow." % String(_crop_data().get("name", crop)))
		tended.emit("plant")
	elif harvest_ready:
		_harvest()
	elif not watered:
		if Game.item_count("water") <= 0:
			Game.notify("You need a watering can.")
			return
		watered = true
		water_days = maxi(1, Game.tool_power("can"))
		Audio.play_sfx("pickup", 0.12, 0.45)
		CombatFX.effect(get_parent(), global_position, "dust")
		Game.notify("Watered. It will grow now.")
		tended.emit("water")
	elif fertilizer == "" and Game.item_count("compost") > 0:
		Game.remove_item("compost", 1)
		fertilizer = "compost"
		soil = clampf(soil + 0.12, 0.6, 1.6)
		Audio.play_sfx("pickup", 0.1, 0.5)
		CombatFX.popup(get_parent(), global_position + Vector2(0, -26), "FERTILIZED",
			UITheme.GREEN)
		Game.notify("Compost worked into the soil. Faster growth, better crops.")
	else:
		Game.notify("%s is still growing (%d%%)." % [
			String(_crop_data().get("name", crop)), int(_progress() * 100.0)])
	_save_state()
	_refresh()


func _first_seed() -> String:
	var fallback := ""
	for id: String in ItemDB.ITEMS:
		if not ItemDB.is_crop_seed(id) or Game.item_count(id) <= 0:
			continue
		var crop_id := ItemDB.crop_of(id)
		if Game.crop_in_season(crop_id) or Game.greenhouse():
			return id
		if fallback == "":
			fallback = id
	return fallback


func _quality_label() -> String:
	match fertilizer:
		"compost":
			return "rich soil"
	if soil >= 1.2:
		return "good soil"
	return ""


func _harvest() -> void:
	var crop_id := crop
	var score := Game.crop_quality_score(crop_id, soil, fertilizer != "")
	var yield_id := Game.crop_quality_item(crop_id, score)
	var amount := 1
	if score >= 0.78:
		amount += 1
	if Game.has_skill("Green Thumb"):
		amount += 1
	Game.add_item(yield_id, amount)
	Game.add_xp(6 + int(score * 8.0))
	Game.flags["harvests"] = int(Game.flags.get("harvests", 0)) + 1
	# Working the same plot drains a little fertility; compost restores it.
	soil = clampf(soil - 0.035, 0.6, 1.6)
	Audio.play_sfx("pickup", 0.05, 0.9)
	CombatFX.popup(get_parent(), global_position + Vector2(0, -26),
		"+%d %s" % [amount, ItemDB.display_name(yield_id)], UITheme.GREEN)
	harvested.emit(crop_id)
	crop = ""
	stage = 0
	harvest_ready = false
	watered = false
	growth = 0.0
	fertilizer = ""
	water_days = 0
	_save_state()
	_refresh()


func _progress() -> float:
	if crop == "":
		return 0.0
	if harvest_ready:
		return 1.0
	var stages := float(maxi(1, _max_stage()))
	var within := clampf(growth / _stage_time(), 0.0, 1.0)
	return clampf((float(stage) + within) / stages, 0.0, 1.0)


func _build_prompt() -> String:
	if not unlocked():
		return "South field - locked"
	if not tilled:
		return "Till soil (E)"
	if crop == "":
		if _first_seed() == "":
			return "No seeds"
		var seed_id := _first_seed()
		return "Plant %s" % String(ItemDB.CROPS[String(ItemDB.get_item(seed_id)["crop"])]["name"])
	if harvest_ready:
		return "Harvest %s" % String(_crop_data().get("name", crop))
	if not watered:
		return "Water %s" % String(_crop_data().get("name", crop))
	if fertilizer == "" and Game.item_count("compost") > 0:
		return "Add compost to %s" % String(_crop_data().get("name", crop))
	var season_tag := "in season" if Game.crop_in_season(crop) else "off season"
	return "Growing %d%% (%s)" % [int(_progress() * 100.0), season_tag]


func _refresh() -> void:
	if not is_inside_tree():
		return
	soil_sprite.texture = load("res://assets/art/tiles/soil_wet.png" if watered
		else "res://assets/art/tiles/soil.png")
	modulate = Color(1, 1, 1, 1) if unlocked() else Color(0.55, 0.58, 0.62, 0.85)
	if crop == "":
		crop_sprite.visible = false
	else:
		crop_sprite.visible = true
		var path := "res://assets/art/crops/%s_%d.png" % [crop, stage]
		if ResourceLoader.exists(path):
			crop_sprite.texture = load(path)
			crop_sprite.position = Vector2(-16, 10 - crop_sprite.texture.get_height())
	zone.prompt = _build_prompt()
	queue_redraw()


func _draw() -> void:
	# A small growth bar above the plot reads better than a hidden timer.
	if crop == "" or harvest_ready:
		return
	var w := 22.0
	var p := _progress()
	draw_rect(Rect2(Vector2(-w * 0.5, -40), Vector2(w, 3)), Color(0.08, 0.1, 0.12, 0.75))
	var col := Color(0.55, 0.86, 0.42) if Game.crop_in_season(crop) \
		else Color(0.86, 0.72, 0.4)
	draw_rect(Rect2(Vector2(-w * 0.5 + 1, -39), Vector2((w - 2) * p, 1)), col)
