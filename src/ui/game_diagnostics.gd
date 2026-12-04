class_name GameDiagnostics
extends CanvasLayer
## Development-only overlay (F11). It reports state, never changes it: no
## teleports, no item grants, no chapter skips. It is created only in a debug
## build or when the game is launched with `--diag`, so a release build has no
## diagnostics surface at all.

var _label: Label
var _panel: PanelContainer
var _world: Node = null
var _timer := 0.0
var _recent: Array[String] = []


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	Game.notified.connect(_on_notified)


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(8, 70)
	_panel.custom_minimum_size = Vector2(292, 0)
	add_child(_panel)
	_panel.add_theme_stylebox_override("panel",
		UITheme.texture_style("res://assets/art/ui/panel_dark.png"))
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_color", UITheme.INK)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_label.theme = UITheme.get_theme()
	_panel.add_child(_label)


func bind(world: Node) -> void:
	_world = world


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh()


func _on_notified(text: String) -> void:
	_recent.append(text)
	while _recent.size() > 3:
		_recent.pop_front()


func _process(delta: float) -> void:
	if not visible:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.25
	_refresh()


func _refresh() -> void:
	if _world == null or not is_instance_valid(_world):
		return
	var p: Player = _world.get("player")
	var lines: Array[String] = []
	var scene_name := "?"
	if get_tree().current_scene != null:
		scene_name = String(get_tree().current_scene.name)
	lines.append("SCENE   %s" % scene_name)
	if p != null and is_instance_valid(p):
		lines.append("PLAYER  %d, %d  (tile %.1f, %.1f)" % [int(p.global_position.x),
			int(p.global_position.y), p.global_position.x / 32.0, p.global_position.y / 32.0])
		lines.append("MOVE    %s  state=%s  hp=%.0f" % [
			"free" if p.controllable else "LOCKED",
			str(Player.State.keys()[p.state]), p.health])
	var chapter := int(Game.chapter)
	var info: Dictionary = Game.chapter_info()
	lines.append("STORY   ch.%d %s" % [chapter, String(info.get("title", "?"))])
	lines.append("OBJECT  %s" % (Game.objective if Game.objective != "" else "-"))
	lines.append("TUTOR   step %d" % int(Game.flags.get("tutorial_step", 0)))
	var guide: Node = _world.get("_guide")
	if guide != null and is_instance_valid(guide):
		var active: bool = guide.started and not guide.finished
		var gpos: Vector2 = guide.global_position
		lines.append("ESCORT  %s  leg %d/%d  %d px" % [
			"walking" if active else "done", int(guide.route_index),
			int(guide.route.size()), int(p.global_position.distance_to(gpos)) if p else 0])
	else:
		lines.append("ESCORT  none")
	var locks := ""
	if _world.get("dialogue") != null and _world.dialogue._active:
		locks += "dialogue "
	if _world.get("cutscene") != null and _world.cutscene.is_playing():
		locks += "cutscene "
	if _world.get("_chapter_scene_busy"):
		locks += "chapter "
	if _world.get("_intro_running"):
		locks += "intro "
	lines.append("LOCKS   %s" % (locks if locks != "" else "-"))
	lines.append("ENEMIES %d   NODES %d" % [
		get_tree().get_nodes_in_group("enemies").size(), get_tree().get_node_count()])
	lines.append("FPS     %d   process %.1f ms" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	lines.append("MEMORY  %.1f MB   video %.1f MB" % [
		float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0,
		float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0])
	lines.append("AUDIO   peak %.1f dB   buses %d" % [
		AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_count()])
	if not _recent.is_empty():
		lines.append("NOTES   %s" % _recent[_recent.size() - 1])
	_label.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_F11:
		get_viewport().set_input_as_handled()
		toggle()
