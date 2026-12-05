class_name AnimalPen
extends Area2D
## Coop or barn. Animals live here, eat feed once a day and leave produce to
## collect. Sprites are rebuilt from Game.livestock so saving stays simple.

var pen_kind := "coop"
var _visual: Node2D


func _ready() -> void:
	add_to_group("animal_pen")
	collision_layer = 128
	collision_mask = 0
	monitoring = false
	monitorable = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 34.0
	shape.shape = circle
	add_child(shape)
	_visual = Node2D.new()
	add_child(_visual)
	Game.property_changed.connect(_rebuild)
	_rebuild()


func setup(kind: String) -> void:
	pen_kind = kind
	if is_inside_tree():
		_rebuild()
	_refresh_prompt()


func is_coop() -> bool:
	return pen_kind == "coop"


func species() -> Array:
	var list: Array = []
	for animal_kind: String in Game.ANIMALS:
		if String(Game.ANIMALS[animal_kind]["building"]) == pen_kind:
			list.append(animal_kind)
	return list


func animal_total() -> int:
	var total := 0
	for animal_kind: String in species():
		total += Game.animal_count(animal_kind)
	return total


func ready_total() -> int:
	var total := 0
	for animal_kind: String in species():
		total += Game.animals_ready(animal_kind)
	return total


func hungry_total() -> int:
	var total := 0
	for animal_kind: String in species():
		total += Game.hungry_animals(animal_kind)
	return total


func _label() -> String:
	return "Chickens" if is_coop() else "Barn animals"


func get_prompt(_player: Node) -> String:
	if not Game.has_building(pen_kind):
		return "Build a %s at your house" % ("coop" if is_coop() else "barn")
	if ready_total() > 0:
		return "Collect produce (%d ready)" % ready_total()
	var hungry := hungry_total()
	if hungry > 0:
		if Game.item_count("feed") >= hungry:
			return "Feed %s (%d feed)" % [_label(), hungry]
		return "Feed %s - need %d feed" % [_label(), hungry]
	return "%s (%d/%d) - fed" % [_label(), animal_total(), _capacity()]


func _capacity() -> int:
	var total := 0
	for animal_kind: String in species():
		total += Game.animal_capacity(animal_kind)
	return total


func interact(_player: Node) -> void:
	if not Game.has_building(pen_kind):
		Game.notify("Buy the %s from your house first." % ("coop" if is_coop() else "barn"))
		Audio.play_sfx("ui_back", 0.05, 0.6)
		return
	if ready_total() > 0:
		var gained := Game.collect_animal_produce()
		if not gained.is_empty():
			var parts: Array[String] = []
			for item: String in gained:
				parts.append("+%d %s" % [int(gained[item]), ItemDB.display_name(item)])
			CombatFX.popup(get_parent(), global_position - Vector2(0, 38),
				", ".join(parts), UITheme.GREEN)
			Audio.play_sfx("pickup", 0.05, 0.9)
			Audio.play_sfx_at("cluck" if is_coop() else "moo", global_position, 0.08, 0.6)
			Game.notify("Collected " + ", ".join(parts))
		_refresh_prompt()
		return
	var hungry := hungry_total()
	if hungry > 0:
		var fed := Game.feed_animals()
		if fed > 0:
			Audio.play_sfx("ui_confirm", 0.05, 0.7)
			CombatFX.effect(get_parent(), global_position - Vector2(0, 8), "dust")
			Game.notify("Fed %d animal(s)." % fed)
		else:
			Game.notify("You need %d animal feed (wheat at the workbench)." % hungry)
			Audio.play_sfx("ui_back", 0.05, 0.6)
		_refresh_prompt()
		return
	Game.notify("%s are content. They will produce by morning." % _label())


func _refresh_prompt() -> void:
	# InteractZone-style API: the prompt is read through get_prompt, so this only
	# forces the player to re-scan soon.
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null:
		player._scan = 0.0


func _rebuild() -> void:
	if _visual == null:
		return
	for child in _visual.get_children():
		child.queue_free()
		_visual.remove_child(child)
	if not Game.has_building(pen_kind):
		return
	var index := 0
	for animal_kind: String in species():
		for i in Game.animal_count(animal_kind):
			var tex_path := "res://assets/art/animals/%s.png" % animal_kind
			if not ResourceLoader.exists(tex_path):
				continue
			var s := Sprite2D.new()
			s.texture = load(tex_path)
			s.centered = true
			s.position = Vector2(-24 + (index % 4) * 16, -6 + int(index / 4) * 7)
			s.z_index = 3
			s.flip_h = index % 2 == 1
			_visual.add_child(s)
			var tw := s.create_tween().set_loops()
			tw.tween_property(s, "position:y", s.position.y - 1.0, 0.9)
			tw.tween_property(s, "position:y", s.position.y, 0.9)
			index += 1
	_refresh_prompt()
