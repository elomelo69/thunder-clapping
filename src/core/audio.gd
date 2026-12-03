extends Node
## Music, ambience and a small pool of SFX players. Everything is generated
## in tools/gen_audio.py so the soundtrack is original.

const SFX_DIR := "res://assets/audio/sfx/"
const AMB_DIR := "res://assets/audio/amb/"
const MUSIC_DIR := "res://assets/audio/music/"

var _music: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _sfx: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _cache: Dictionary = {}
var _music_name := ""
var _amb_name := ""
var _shut_down := false
var _headless := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The headless dummy driver never mixes, so started playbacks would still be
	# alive at process exit. Keep the players and volume path, skip playback.
	_headless = DisplayServer.get_name() == "headless"
	# Stop playbacks before the AudioServer tears down, otherwise the active
	# streams are still referenced at exit and reported as ObjectDB leaks.
	# _exit_tree and _shutdown cover normal quits; tree teardown calls both.
	pass
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	add_child(_music)
	_amb = AudioStreamPlayer.new()
	_amb.name = "Ambience"
	add_child(_amb)
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		add_child(p)
		_sfx.append(p)
	Game.settings_changed.connect(apply_volumes)
	apply_volumes()


func apply_volumes() -> void:
	if _music:
		_music.volume_db = linear_to_db(maxf(0.0001, Game.music_volume))
	if _amb:
		_amb.volume_db = linear_to_db(maxf(0.0001, Game.sfx_volume * 0.5))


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
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_cache[key] = stream
	return stream


func play_music(track: String, fade: float = 1.2) -> void:
	if _headless:
		_music_name = track
		return
	if _music_name == track and _music.playing:
		return
	var stream := _stream(MUSIC_DIR + track + ".wav", true)
	if stream == null:
		return
	_music_name = track
	if _music.playing:
		var tween := create_tween()
		tween.tween_property(_music, "volume_db", -40.0, fade * 0.5)
		await tween.finished
	_music.stream = stream
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db",
		linear_to_db(maxf(0.0001, Game.music_volume)), fade * 0.5)


func stop_music(fade: float = 0.8) -> void:
	_music_name = ""
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", -40.0, fade)
	tw.tween_callback(_music.stop)


func play_ambience(track: String) -> void:
	if _headless:
		_amb_name = track
		return
	if _amb_name == track and _amb.playing:
		return
	var stream := _stream(AMB_DIR + track + ".wav", true)
	if stream == null:
		return
	_amb_name = track
	_amb.stream = stream
	_amb.volume_db = linear_to_db(maxf(0.0001, Game.sfx_volume * 0.5))
	_amb.play()


func stop_ambience() -> void:
	_amb_name = ""
	_amb.stop()


func play_sfx(sound: String, pitch_jitter: float = 0.05, volume: float = 1.0) -> void:
	if _headless:
		return
	var stream := _stream(SFX_DIR + sound + ".wav", false)
	if stream == null:
		return
	var p := _next_player()
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = linear_to_db(maxf(0.0001, Game.sfx_volume * volume))
	p.play()


func shutdown() -> void:
	if _shut_down:
		return
	_shut_down = true
	if _music != null:
		_music.stop()
		_music.stream = null
	if _amb != null:
		_amb.stop()
		_amb.stream = null
	for p: AudioStreamPlayer in _sfx:
		if p != null:
			p.stop()
			p.stream = null
	_cache.clear()


func _exit_tree() -> void:
	shutdown()


func _next_player() -> AudioStreamPlayer:
	for i in _sfx.size():
		var idx := (_sfx_index + i) % _sfx.size()
		if not _sfx[idx].playing:
			_sfx_index = (idx + 1) % _sfx.size()
			return _sfx[idx]
	var fallback := _sfx[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx.size()
	return fallback
