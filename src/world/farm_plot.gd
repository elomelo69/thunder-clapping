class_name FarmPlot
extends Node2D
## One tilled plot: till -> plant -> water -> grow -> harvest.
## Growth runs on a real-time tick while watered, which keeps the demo loop
## readable without forcing the player to sleep through days.

signal harvested(crop_id: String)

const GROW_TIME := 16.0

var plot_id := ""
var tilled := false
var crop := ""
var stage := 0
var watered := false
var harvest_ready := false
var growth := 0.0

@onready var soil: Sprite2D = $Soil
@onready var crop_sprite: Sprite2D = $Crop
@onready var zone: InteractZone = $InteractZone


func _ready() -> void:
	zone.used.connect(_on_used)
	if plot_id != "":
		_load_state()
	zone.prompt = _build_prompt()
	crop_sprite.visible = false
	Game.day_changed.connect(_on_new_day)
	_refresh()


func setup(id: String) -> void:
	plot_id = id
	if is_inside_tree():
		_load_state()
		_refresh()


func _load_state() -> void:
	var st := Game.farm_plot(plot_id)
	tilled = bool(st.get("tilled", false))
	crop = String(st.get("crop", ""))
	stage = int(st.get("stage", 0))
	watered = bool(st.get("watered", false))
	harvest_ready = bool(st.get("ready", false))
	growth = float(st.get("growth", 0.0))


func _save_state() -> void:
	Game.farm[plot_id] = {
		"tilled": tilled, "crop": crop, "stage": stage,
		"watered": watered, "ready": harvest_ready, "growth": growth,
	}


func _process(delta: float) -> void:
	if crop == "" or harvest_ready:
		return
	if not watered:
		if Game.has_irrigation():
			watered = true
			_refresh()
		else:
			return
	growth += delta * (2.0 if Game.has_irrigation() else 1.0)
	if growth >= GROW_TIME:
		growth = 0.0
		stage += 1
		var max_stage := int(ItemDB.CROPS[crop]["stages"]) - 1
		if stage >= max_stage:
			stage = max_stage
			harvest_ready = true
		watered = false
		_refresh()
		_save_state()
		Game.notify("%s grew to stage %d" % [String(ItemDB.CROPS[crop]["name"]), stage + 1])
		Audio.play_sfx("heal", 0.06, 0.35)


func _on_new_day(_day: int) -> void:
	if not Game.has_irrigation():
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
	if player is Player:
		(player as Player).swing_at(global_position, "hoe")
	if not tilled:
		if Game.item_count("hoe") <= 0:
			Game.notify("Find a hoe to till the soil.")
			return
		tilled = true
		Audio.play_sfx("kick", 0.14, 0.35)
		CombatFX.effect(get_parent(), global_position, "dust")
		Game.notify("Soil tilled. Plant a seed.")
	elif crop == "":
		var seed_id := _first_seed()
		if seed_id == "":
			Game.notify("You have no seeds. Buy some at the market.")
			Audio.play_sfx("ui_back", 0.05, 0.6)
			return
		Game.remove_item(seed_id, 1)
		crop = String(ItemDB.get_item(seed_id)["crop"])
		if Game.has_irrigation():
			watered = true
		stage = 0
		harvest_ready = false
		growth = 0.0
		watered = false
		Audio.play_sfx("pickup", 0.08, 0.7)
		Game.notify("Planted %s. Water it to help it grow." % String(ItemDB.CROPS[crop]["name"]))
	elif harvest_ready:
		_harvest()
	elif not watered:
		if Game.item_count("water") <= 0:
			Game.notify("You need a watering can.")
			return
		watered = true
		Audio.play_sfx("pickup", 0.12, 0.45)
		CombatFX.effect(get_parent(), global_position, "dust")
		Game.notify("Watered. It will grow now.")
	else:
		Game.notify("This crop is still growing.")
	_save_state()
	_refresh()


func _first_seed() -> String:
	for id: String in ["seed_rice", "seed_carrot", "seed_cabbage"]:
		if Game.item_count(id) > 0:
			return id
	return ""


func _harvest() -> void:
	var yid := String(ItemDB.CROPS[crop]["yield"])
	var amount := 1
	if Game.has_skill("Green Thumb"):
		amount += 1
	Game.add_item(yid, amount)
	Game.add_xp(8)
	Game.flags["harvests"] = int(Game.flags.get("harvests", 0)) + 1
	Audio.play_sfx("pickup", 0.05, 0.9)
	CombatFX.popup(get_parent(), global_position + Vector2(0, -26),
		"+%d %s" % [amount, String(ItemDB.CROPS[crop]["name"])], UITheme.GREEN)
	harvested.emit(crop)
	crop = ""
	stage = 0
	harvest_ready = false
	watered = false
	growth = 0.0
	_save_state()
	_refresh()


func _build_prompt() -> String:
	if not tilled:
		return "Till soil (E)"
	if crop == "":
		if _first_seed() == "":
			return "No seeds"
		return "Plant %s seeds" % String(ItemDB.CROPS[String(ItemDB.get_item(_first_seed())["crop"])]["name"])
	if harvest_ready:
		return "Harvest %s" % String(ItemDB.CROPS[crop]["name"])
	if not watered:
		return "Water %s" % String(ItemDB.CROPS[crop]["name"])
	return "Growing... (%d/%d)" % [stage, int(ItemDB.CROPS[crop]["stages"]) - 1]


func _refresh() -> void:
	soil.texture = load("res://assets/art/tiles/soil_wet.png" if watered else "res://assets/art/tiles/soil.png")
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
