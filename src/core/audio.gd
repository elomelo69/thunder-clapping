extends Node
## Central audio service: music, ambience and a fixed pool of effect voices.
##
## Every player runs through a dedicated bus (Music / Ambience / SFX / UI) and
## the Master bus carries a hard limiter, so overlapping playback cannot push the
## mix past full scale. Music and ambience crossfade between two players
## instead of hard-cutting a stream, and effect playback is rate-limited per
## sound so machine-gun callers cannot stack a dozen copies of the same hit.

const SFX_DIR := "res://assets/audio/sfx/"
const AMB_DIR := "res://assets/audio/amb/"
const MUSIC_DIR := "res://assets/audio/music/"

const SILENT_DB := -80.0
## Static gain staging per bus, applied under the player's own volume. The
## assets are normalised near -3 dBFS, so the trims leave headroom for stacking.
const TRIM_DB := {"Music": -4.0, "SFX": -3.0, "Ambience": -9.0, "UI": -6.0}
const SFX_VOICES := 10
const UI_VOICES := 4
const SFX_VOICE_LIMIT := 3
const SFX_MIN_GAP_MS := 35
const MUSIC_FADE := 1.2
const AMB_FADE := 0.9

var _music_players: Array[AudioStreamPlayer] = []
var _amb_players: Array[AudioStreamPlayer] = []
var _sfx: Array[AudioStreamPlayer] = []
var _ui: Array[AudioStreamPlayer] = []
var _music_slot := 0
var _amb_slot := 0
var _sfx_index := 0
var _ui_index := 0
var _cache: Dictionary = {}
var _music_name := ""
var _amb_name := ""
var _music_tween: Tween
var _amb_tween: Tween
var _sfx_last: Dictionary = {}
var _sfx_live: Dictionary = {}
var _shut_down := false
var _headless := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The headless dummy driver never mixes, so started playbacks would still be
	# alive at process exit. Keep the players and volume path, skip playback.
	_headless = DisplayServer.get_name() == "headless"
	_setup_buses()
	_music_players = [_make_player("MusicA", "Music"), _make_player("MusicB", "Music")]
	_amb_players = [_make_player("AmbienceA", "Ambience"), _make_player("AmbienceB", "Ambience")]
	for i in SFX_VOICES:
		var p := _make_player("Sfx%d" % i, "SFX")
		p.finished.connect(_on_voice_finished.bind(p))
		_sfx.append(p)
	for i in UI_VOICES:
		var p := _make_player("Ui%d" % i, "UI")
		p.finished.connect(_on_voice_finished.bind(p))
		_ui.append(p)
	Game.settings_changed.connect(apply_volumes)
	apply_volumes()


func _make_player(node_name: String, bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = bus
	add_child(player)
	return player


## Creates the project buses once and installs the master limiter. Idempotent:
## bus indices survive scene changes, so this only checks and fills the gaps.
func _setup_buses() -> void:
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "Master":
			_ensure_limiter(i)
	for bus_name: String in TRIM_DB.keys():
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


## Uses the modern hard limiter: the legacy AudioEffectLimiter reports its own
## ceiling back through the bus peak meter and colours the measurement, while
## AudioEffectHardLimiter simply clamps whatever reaches it.
func _ensure_limiter(master_index: int) -> void:
	for i in AudioServer.get_bus_effect_count(master_index):
		if AudioServer.get_bus_effect(master_index, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	limiter.pre_gain_db = 0.0
	AudioServer.add_bus_effect(master_index, limiter)


func apply_volumes() -> void:
	_set_bus("Master", Game.master_volume, 0.0, Game.master_muted)
	_set_bus("Music", Game.music_volume, float(TRIM_DB["Music"]), Game.music_muted)
	_set_bus("SFX", Game.sfx_volume, float(TRIM_DB["SFX"]), Game.sfx_muted)
	_set_bus("Ambience", Game.ambience_volume, float(TRIM_DB["Ambience"]),
		Game.ambience_muted)
	_set_bus("UI", Game.ui_volume, float(TRIM_DB["UI"]), Game.ui_muted)


func _set_bus(bus_name: String, linear: float, trim_db: float, muted: bool) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var level := clampf(linear, 0.0, 1.0)
	var off := muted or level <= 0.0001
	AudioServer.set_bus_mute(idx, off)
	AudioServer.set_bus_volume_db(idx, SILENT_DB if off
		else clampf(linear_to_db(level) + trim_db, SILENT_DB, 6.0))


func bus_for_sound(sound: String) -> String:
	return "UI" if sound.begins_with("ui_") else "SFX"


func _stream(path: String, looping: bool) -> AudioStream:
	var key := path + ("|loop" if looping else "")
	if _cache.has(key):
		return _cache[key] as AudioStream
	if not ResourceLoader.exists(path):
		push_warning("Missing audio: " + path)
		return null
	var base := load(path) as AudioStreamWAV
	if base == null:
		return null
	var stream := base.duplicate() as AudioStreamWAV
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		# Sample-accurate end: the byte length of a mono 16-bit stream is the
		# frame count, so the seam never lands mid-sample.
		var frames := int(stream.get_length() * float(stream.mix_rate))
		if stream.format == AudioStreamWAV.FORMAT_16_BITS and not stream.stereo:
			frames = int(stream.data.size() / 2)
		stream.loop_end = maxi(1, frames)
	_cache[key] = stream
	return stream


func play_music(track: String, fade: float = MUSIC_FADE) -> void:
	if track == "":
		return
	_music_name = track
	if _headless:
		return
	var active := _music_players[_music_slot]
	if active.playing and active.stream != null and active.stream == _cache.get(
			MUSIC_DIR + track + ".wav|loop"):
		return
	var stream := _stream(MUSIC_DIR + track + ".wav", true)
	if stream == null:
		return
	_kill_tween(_music_tween)
	var incoming_slot := 1 - _music_slot
	var incoming := _music_players[incoming_slot]
	if incoming.playing:
		incoming.stop()
	incoming.stream = stream
	incoming.volume_db = SILENT_DB
	incoming.play()
	_music_slot = incoming_slot
	var time := maxf(0.05, fade)
	var tw := create_tween()
	tw.set_parallel(true)
	if active.playing:
		tw.tween_property(active, "volume_db", SILENT_DB, time)
	tw.tween_property(incoming, "volume_db", 0.0, time)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(active):
			active.stop())
	_music_tween = tw


func stop_music(fade: float = 0.8) -> void:
	_music_name = ""
	if _headless:
		return
	var active := _music_players[_music_slot]
	if not active.playing:
		return
	_kill_tween(_music_tween)
	var tw := create_tween()
	tw.tween_property(active, "volume_db", SILENT_DB, maxf(0.05, fade))
	tw.tween_callback(active.stop)
	_music_tween = tw


func play_ambience(track: String) -> void:
	if track == "":
		return
	_amb_name = track
	if _headless:
		return
	var active := _amb_players[_amb_slot]
	if active.playing and active.stream != null and active.stream == _cache.get(
			AMB_DIR + track + ".wav|loop"):
		return
	var stream := _stream(AMB_DIR + track + ".wav", true)
	if stream == null:
		return
	_kill_tween(_amb_tween)
	var incoming_slot := 1 - _amb_slot
	var incoming := _amb_players[incoming_slot]
	if incoming.playing:
		incoming.stop()
	incoming.stream = stream
	incoming.volume_db = SILENT_DB
	incoming.play()
	_amb_slot = incoming_slot
	var tw := create_tween()
	tw.set_parallel(true)
	if active.playing:
		tw.tween_property(active, "volume_db", SILENT_DB, AMB_FADE)
	tw.tween_property(incoming, "volume_db", 0.0, AMB_FADE)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(active):
			active.stop())
	_amb_tween = tw


func stop_ambience() -> void:
	_amb_name = ""
	if _headless:
		return
	var active := _amb_players[_amb_slot]
	if not active.playing:
		return
	_kill_tween(_amb_tween)
	var tw := create_tween()
	tw.tween_property(active, "volume_db", SILENT_DB, AMB_FADE)
	tw.tween_callback(active.stop)
	_amb_tween = tw


func play_sfx(sound: String, pitch_jitter: float = 0.05, volume: float = 1.0) -> void:
	if _headless:
		return
	var now := Time.get_ticks_msec()
	var last := int(_sfx_last.get(sound, -SFX_MIN_GAP_MS))
	if now - last < SFX_MIN_GAP_MS:
		return
	if int(_sfx_live.get(sound, 0)) >= SFX_VOICE_LIMIT:
		return
	var stream := _stream(SFX_DIR + sound + ".wav", false)
	if stream == null:
		return
	var bus := bus_for_sound(sound)
	var p := _next_player(bus)
	if p == null:
		# Every voice for this bus is busy: drop the new sound rather than
		# cutting a playing one off mid-decay, which pops.
		return
	_sfx_last[sound] = now
	_sfx_live[sound] = int(_sfx_live.get(sound, 0)) + 1
	p.set_meta("sound", sound)
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = linear_to_db(clampf(volume, 0.0001, 1.0))
	p.play()


func _on_voice_finished(player: AudioStreamPlayer) -> void:
	var sound := String(player.get_meta("sound", ""))
	if sound == "":
		return
	_sfx_live[sound] = maxi(0, int(_sfx_live.get(sound, 0)) - 1)


func _next_player(bus: String) -> AudioStreamPlayer:
	var pool := _ui if bus == "UI" else _sfx
	var index := _ui_index if bus == "UI" else _sfx_index
	for i in pool.size():
		var idx := (index + i) % pool.size()
		if not pool[idx].playing:
			if bus == "UI":
				_ui_index = (idx + 1) % pool.size()
			else:
				_sfx_index = (idx + 1) % pool.size()
			return pool[idx]
	return null


func _kill_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func current_music() -> String:
	return _music_name


func current_ambience() -> String:
	return _amb_name


## Peak level helpers for the windowed mix probe and diagnostics.
func master_peak_db() -> float:
	return AudioServer.get_bus_peak_volume_left_db(0, 0)


func bus_peak_db(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	return -200.0 if idx == -1 else AudioServer.get_bus_peak_volume_left_db(idx, 0)


func active_voices() -> int:
	var count := 0
	for p: AudioStreamPlayer in _sfx + _ui:
		if p.playing:
			count += 1
	return count


func shutdown() -> void:
	if _shut_down:
		return
	_shut_down = true
	_kill_tween(_music_tween)
	_kill_tween(_amb_tween)
	for p: AudioStreamPlayer in _music_players + _amb_players + _sfx + _ui:
		if p != null:
			p.stop()
			p.stream = null
	_sfx_live.clear()
	_sfx_last.clear()
	_cache.clear()


func _exit_tree() -> void:
	shutdown()
