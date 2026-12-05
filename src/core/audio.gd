extends Node
## Central audio service: music, ambience, positional loops and a bounded set of
## effect voices.
##
## Every player runs through a category bus (Music / Ambience / SFX / Combat /
## Footsteps / Weather / UI / Cinematics) into a Master bus with a hard limiter,
## so overlapping playback cannot push the mix past full scale. Music and
## ambience crossfade between two players instead of hard-cutting a stream, and
## effect playback is rate-limited per sound so machine-gun callers cannot stack
## a dozen copies of the same hit. Positional loops are limited to a small pool
## so dense scenes cannot spawn unbounded 2D voices.

const SFX_DIR := "res://assets/audio/sfx/"
const AMB_DIR := "res://assets/audio/amb/"
const MUSIC_DIR := "res://assets/audio/music/"

const SILENT_DB := -80.0
## Static gain staging per bus, applied under the player's own volume. The
## assets are normalised near -3 dBFS, so the trims leave headroom for stacking.
const TRIM_DB := {
	"Music": -4.0,
	"SFX": -3.0,
	"Ambience": -9.0,
	"UI": -6.0,
	"Combat": -6.5,
	"Footsteps": -9.0,
	"Weather": -9.0,
	"Cinematics": -3.0,
}
const BUS_ORDER: Array[String] = [
	"Music", "Ambience", "SFX", "Combat", "Footsteps", "Weather", "UI", "Cinematics",
]
const SFX_VOICES := 10
const UI_VOICES := 4
const STEP_VOICES := 4
const POSITIONAL_VOICES := 6
const SFX_VOICE_LIMIT := 3
const SFX_MIN_GAP_MS := 35
const MUSIC_FADE := 1.2
const AMB_FADE := 0.9
## The smallest gap between two footstep requests; movement timing supplies most
## of it, this only guards against a pathological caller.
const STEP_MIN_GAP_MS := 90

## Sound categories that do not belong on the generic effects bus.
const COMBAT_SOUNDS := [
	"hit", "hit_flesh", "punch_light", "punch_heavy", "kick", "whiff", "dodge",
	"alert", "boss_roar", "boss_swing", "death", "spark",
]
const WEATHER_SOUNDS := ["thunder", "rain", "wind", "hail", "snow"]

var _music_players: Array[AudioStreamPlayer] = []
var _amb_players: Array[AudioStreamPlayer] = []
var _sfx: Array[AudioStreamPlayer] = []
var _ui: Array[AudioStreamPlayer] = []
var _steps: Array[AudioStreamPlayer] = []
var _positional: Array[AudioStreamPlayer2D] = []
var _positional_keys: Dictionary = {}
var _music_slot := 0
var _amb_slot := 0
var _sfx_index := 0
var _ui_index := 0
var _step_index := 0
var _music_priority := 0
var _cache: Dictionary = {}
var _music_name := ""
var _amb_name := ""
var _music_tween: Tween
var _amb_tween: Tween
var _sfx_last: Dictionary = {}
var _step_last := 0
var _sfx_live: Dictionary = {}
var _shut_down := false
var _headless := false
var _diagnostics: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The headless dummy driver never mixes, so started playbacks would still be
	# alive at process exit. Keep the players and volume path, skip playback.
	_headless = DisplayServer.get_name() == "headless"
	_setup_buses()
	_music_players = [_make_player("MusicA", "Music"), _make_player("MusicB", "Music")]
	_amb_players = [_make_player("AmbienceA", "Ambience"),
		_make_player("AmbienceB", "Ambience")]
	for i in SFX_VOICES:
		var p := _make_player("Sfx%d" % i, "SFX")
		p.finished.connect(_on_voice_finished.bind(p))
		_sfx.append(p)
	for i in UI_VOICES:
		var p := _make_player("Ui%d" % i, "UI")
		p.finished.connect(_on_voice_finished.bind(p))
		_ui.append(p)
	for i in STEP_VOICES:
		var p := _make_player("Step%d" % i, "Footsteps")
		p.finished.connect(_on_voice_finished.bind(p))
		_steps.append(p)
	for i in POSITIONAL_VOICES:
		var p := AudioStreamPlayer2D.new()
		p.name = "Positional%d" % i
		p.bus = "Ambience"
		p.max_distance = 260.0
		p.attenuation = 1.2
		add_child(p)
		p.finished.connect(_on_positional_finished.bind(p))
		_positional.append(p)
	Game.settings_changed.connect(apply_volumes)
	apply_volumes()
	if not _headless and (OS.is_debug_build() or "--audio-diag" in OS.get_cmdline_user_args()):
		_spawn_diagnostics()


func _make_player(node_name: String, bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = bus
	add_child(player)
	return player


## Creates the project buses once and installs the master chain. Idempotent:
## bus indices survive scene changes, so this only checks and fills the gaps.
func _setup_buses() -> void:
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "Master":
			_ensure_master_chain(i)
	for bus_name: String in BUS_ORDER:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


## Night mode compressor, then the hard limiter. The compressor is bypassed
## unless the player asks for reduced dynamic range.
func _ensure_master_chain(master_index: int) -> void:
	var has_compressor := false
	var has_limiter := false
	for i in AudioServer.get_bus_effect_count(master_index):
		var effect := AudioServer.get_bus_effect(master_index, i)
		if effect is AudioEffectCompressor:
			has_compressor = true
		elif effect is AudioEffectHardLimiter:
			has_limiter = true
	if not has_compressor:
		var comp := AudioEffectCompressor.new()
		comp.threshold = -18.0
		comp.ratio = 3.0
		comp.attack_us = 12000.0
		comp.release_ms = 240.0
		comp.gain = 0.0
		AudioServer.add_bus_effect(master_index, comp)
	if not has_limiter:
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
	_set_bus("Combat", Game.combat_volume, float(TRIM_DB["Combat"]), Game.combat_muted)
	_set_bus("Footsteps", Game.footsteps_volume, float(TRIM_DB["Footsteps"]),
		Game.footsteps_muted)
	_set_bus("Weather", Game.weather_volume, float(TRIM_DB["Weather"]), Game.weather_muted)
	_set_bus("Cinematics", Game.cinematics_volume, float(TRIM_DB["Cinematics"]),
		Game.cinematics_muted)
	_apply_night_mode()


func _set_bus(bus_name: String, linear: float, trim_db: float, muted: bool) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var level := clampf(linear, 0.0, 1.0)
	var off := muted or level <= 0.0001
	AudioServer.set_bus_mute(idx, off)
	AudioServer.set_bus_volume_db(idx, SILENT_DB if off
		else clampf(linear_to_db(level) + trim_db, SILENT_DB, 6.0))


func _apply_night_mode() -> void:
	var master := AudioServer.get_bus_index("Master")
	for i in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, i) is AudioEffectCompressor:
			AudioServer.set_bus_effect_enabled(master, i, Game.night_mode)


## Which bus a named one-shot belongs on. Kept as a lookup so new sounds only
## need a name here, never a change at every call site.
func bus_for_sound(sound: String) -> String:
	if sound.begins_with("ui_"):
		return "UI"
	if sound.begins_with("footstep_"):
		return "Footsteps"
	if sound.begins_with("cine_"):
		return "Cinematics"
	if COMBAT_SOUNDS.has(sound):
		return "Combat"
	if WEATHER_SOUNDS.has(sound):
		return "Weather"
	return "SFX"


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


## `priority` protects cinematic and boss cues from being replaced by a lower
## priority request a moment later. Equal or higher priority always wins.
func play_music(track: String, fade: float = MUSIC_FADE, priority: int = 0,
		force: bool = false) -> void:
	if track == "":
		return
	if not force and _music_priority > priority and _music_name != track:
		return
	_music_priority = priority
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
	_music_priority = 0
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


## Footstep surface for the region and weather the player is in. Surfaces with
## their own samples get them; anything else falls back to the original three.
func footstep_surface() -> String:
	var surface := "grass"
	match Game.current_region:
		"mistwood":
			surface = "wet"
		"frostveil":
			surface = "snow"
		"emberfall", "forgotten_ruins":
			surface = "stone"
		"stormhold":
			surface = "stone"
		_:
			surface = "grass" if Game.weather != "rain" else "wet"
	if Game.weather == "rain" or Game.weather == "storm":
		surface = "wet"
	return surface


func footstep_sound(surface: String, variant: int) -> String:
	var named := "footstep_%s_%d" % [surface, variant]
	if ResourceLoader.exists(SFX_DIR + named + ".wav"):
		return named
	return "footstep_%d" % variant


func play_footstep(variant: int, volume: float = 0.5) -> void:
	if _headless:
		return
	var now := Time.get_ticks_msec()
	if now - _step_last < STEP_MIN_GAP_MS:
		return
	_step_last = now
	var sound := footstep_sound(footstep_surface(), variant)
	var stream := _stream(SFX_DIR + sound + ".wav", false)
	if stream == null:
		return
	var p := _next_free(_steps, _step_index)
	if p == null:
		return
	_step_index = (_steps.find(p) + 1) % _steps.size()
	p.pitch_scale = 1.0 + randf_range(-0.09, 0.09)
	p.volume_db = linear_to_db(clampf(volume, 0.0001, 1.0))
	p.stream = stream
	p.play()


func play_sfx(sound: String, pitch_jitter: float = 0.05, volume: float = 1.0,
		bus_override: String = "") -> void:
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
	var bus := bus_override if bus_override != "" else bus_for_sound(sound)
	var pool := _ui if bus == "UI" else _sfx
	var p := _next_free(pool, _ui_index if bus == "UI" else _sfx_index)
	if p == null:
		# Every voice is busy: drop the new sound rather than cutting a playing
		# one off mid-decay, which pops.
		return
	if bus == "UI":
		_ui_index = (_ui.find(p) + 1) % _ui.size()
	else:
		_sfx_index = (_sfx.find(p) + 1) % _sfx.size()
	_sfx_last[sound] = now
	_sfx_live[sound] = int(_sfx_live.get(sound, 0)) + 1
	p.bus = bus
	p.set_meta("sound", sound)
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = linear_to_db(clampf(volume, 0.0001, 1.0))
	p.play()


func play_sfx_at(sound: String, position: Vector2, pitch_jitter: float = 0.05,
		volume: float = 1.0, bus_override: String = "", max_distance: float = 260.0) -> void:
	## One-shot positional effect: the same voice limits and rate limiting as
	## play_sfx, but routed through the 2D positional pool so distance and
	## panning apply. Headless builds return immediately.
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
	var p: AudioStreamPlayer2D = _free_positional()
	if p == null:
		return
	var bus := bus_override if bus_override != "" else bus_for_sound(sound)
	p.bus = bus
	p.stream = stream
	p.global_position = position
	p.max_distance = maxf(40.0, max_distance)
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = linear_to_db(clampf(volume, 0.0001, 1.0))
	_sfx_last[sound] = now
	_sfx_live[sound] = int(_sfx_live.get(sound, 0)) + 1
	p.set_meta("sound", sound)
	p.play()


func _on_positional_finished(p: AudioStreamPlayer2D) -> void:
	var sound := String(p.get_meta("sound", ""))
	if sound == "":
		return
	_sfx_live[sound] = maxi(0, int(_sfx_live.get(sound, 0)) - 1)


func _next_free(pool: Array, start: int) -> AudioStreamPlayer:
	for i in pool.size():
		var idx := (start + i) % pool.size()
		var p := pool[idx] as AudioStreamPlayer
		if p != null and not p.playing:
			return p
	return null


func _on_voice_finished(player: AudioStreamPlayer) -> void:
	var sound := String(player.get_meta("sound", ""))
	if sound == "":
		return
	_sfx_live[sound] = maxi(0, int(_sfx_live.get(sound, 0)) - 1)


## Starts (or retunes) a looping positional source. The key makes the call
## idempotent, so a scene re-entering the same area never doubles the fire.
func loop_positional(key: String, sound: String, position: Vector2,
		max_distance: float = 220.0, volume_db: float = -4.0) -> bool:
	if _headless:
		return false
	var stream := _stream(AMB_DIR + sound + ".wav", true)
	if stream == null:
		return false
	var p: AudioStreamPlayer2D = _positional_keys.get(key)
	if p == null or not is_instance_valid(p):
		p = _free_positional()
		if p == null:
			return false
		_positional_keys[key] = p
	p.stream = stream
	p.global_position = position
	p.max_distance = maxf(40.0, max_distance)
	p.volume_db = volume_db
	p.set_meta("sound", "")
	if not p.playing:
		p.play()
	return true


func stop_positional(key: String) -> void:
	var p: AudioStreamPlayer2D = _positional_keys.get(key)
	if p == null:
		return
	p.stop()
	p.stream = null
	_positional_keys.erase(key)


## Scene changes call this so a hit or UI blip from the old scene cannot ring
## over the new one. Music and ambience are deliberately left to crossfade.
func clear_scene_audio() -> void:
	for p: AudioStreamPlayer in _sfx + _ui + _steps:
		p.stop()
		p.stream = null
	_sfx_live.clear()
	clear_positional()


func clear_positional() -> void:
	for key: String in _positional_keys.keys():
		stop_positional(key)
	for p: AudioStreamPlayer2D in _positional:
		p.stop()
		p.stream = null


func _free_positional() -> AudioStreamPlayer2D:
	for p: AudioStreamPlayer2D in _positional:
		if not p.playing:
			return p
	return null


func positional_count() -> int:
	var count := 0
	for p: AudioStreamPlayer2D in _positional:
		if p.playing:
			count += 1
	return count


## Drops one-shot voices on a category (used when a cutscene is skipped so its
## heartbeat cannot keep playing over the scene that takes over).
func stop_bus_sounds(bus_name: String) -> void:
	for p: AudioStreamPlayer in _sfx + _ui + _steps:
		if p.playing and p.bus == bus_name:
			p.stop()
			p.stream = null


## Cinematic music protects itself while it plays; releasing the priority lets
## the next scene pick its own theme without a force flag everywhere.
func release_music_priority() -> void:
	_music_priority = 0


func _kill_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func current_music() -> String:
	return _music_name


func current_ambience() -> String:
	return _amb_name


func music_transition_state() -> String:
	if _music_tween != null and _music_tween.is_valid() and _music_tween.is_running():
		return "crossfading"
	return "steady"


## Peak level helpers for the windowed mix probe and diagnostics.
func master_peak_db() -> float:
	return AudioServer.get_bus_peak_volume_left_db(0, 0)


func bus_peak_db(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	return -200.0 if idx == -1 else AudioServer.get_bus_peak_volume_left_db(idx, 0)


func peak_db(channel: int = 0, bus: String = "Master") -> float:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return -200.0
	return AudioServer.get_bus_peak_volume_right_db(idx, channel)


func active_voices() -> int:
	var count := 0
	for p: AudioStreamPlayer in _sfx + _ui + _steps:
		if p.playing:
			count += 1
	return count


func pool_usage() -> Dictionary:
	return {
		"sfx": _playing_in(_sfx),
		"ui": _playing_in(_ui),
		"footsteps": _playing_in(_steps),
		"positional": positional_count(),
		"music": _playing_in(_music_players),
		"ambience": _playing_in(_amb_players),
	}


func _playing_in(pool: Array) -> int:
	var count := 0
	for p: AudioStreamPlayer in pool:
		if p.playing:
			count += 1
	return count


func audio_summary() -> Dictionary:
	var peaks := {}
	for bus_name: String in BUS_ORDER:
		peaks[bus_name] = bus_peak_db(bus_name)
	return {
		"driver": AudioServer.get_driver_name(),
		"mix_rate": AudioServer.get_mix_rate(),
		"buses": AudioServer.bus_count,
		"music": _music_name,
		"ambience": _amb_name,
		"transition": music_transition_state(),
		"voices": active_voices(),
		"positional": positional_count(),
		"pools": pool_usage(),
		"peaks": peaks,
		"master": master_peak_db(),
	}


func _spawn_diagnostics() -> void:
	var script := load("res://src/ui/audio_diagnostics.gd")
	if script == null:
		return
	_diagnostics = script.new() as CanvasLayer
	if _diagnostics != null:
		add_child(_diagnostics)


func diagnostics_visible() -> bool:
	return _diagnostics != null and _diagnostics.visible


func shutdown() -> void:
	if _shut_down:
		return
	_shut_down = true
	_kill_tween(_music_tween)
	_kill_tween(_amb_tween)
	for p: AudioStreamPlayer in _music_players + _amb_players + _sfx + _ui + _steps:
		if p != null:
			p.stop()
			p.stream = null
	for p: AudioStreamPlayer2D in _positional:
		if p != null:
			p.stop()
			p.stream = null
	_positional_keys.clear()
	_sfx_live.clear()
	_sfx_last.clear()
	_cache.clear()


func _exit_tree() -> void:
	shutdown()
