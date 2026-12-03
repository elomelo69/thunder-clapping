extends Node
## Boot scene. Normally it hands off to the main menu; with `--audio-probe` it
## runs a short windowed mix test and prints master-bus peaks for the audit.


func _ready() -> void:
	await get_tree().process_frame
	if "--audio-probe" in OS.get_cmdline_user_args():
		await _audio_probe()
		return
	Router.change_scene("res://src/ui/main_menu.tscn", 0.2)


## Windowed-only audio measurement. Each scenario waits for the mix to settle,
## samples the master bus every frame and prints the loudest value, so clipping
## (peak above 0 dBFS) is visible in the terminal.
func _audio_probe() -> void:
	# Measure at the shipped defaults rather than whatever mix the local saves
	# happen to carry, so the numbers are comparable between runs.
	Game.master_volume = Game.DEFAULT_MASTER_VOLUME
	Game.music_volume = Game.DEFAULT_MUSIC_VOLUME
	Game.sfx_volume = Game.DEFAULT_SFX_VOLUME
	Game.ambience_volume = Game.DEFAULT_AMBIENCE_VOLUME
	Game.ui_volume = Game.DEFAULT_UI_VOLUME
	Game.master_muted = false
	Game.music_muted = false
	Game.sfx_muted = false
	Game.ambience_muted = false
	Game.ui_muted = false
	Audio.apply_volumes()
	print("AUDIO PROBE START rate=", AudioServer.get_mix_rate(),
		" buses=", AudioServer.bus_count)
	await _measure("idle", func() -> void:
		pass)
	await _measure("village bed", func() -> void:
		Audio.play_music("village", 0.2)
		Audio.play_ambience("village"))
	await _measure("storm + rain + thunder", func() -> void:
		Audio.play_music("storm", 0.2)
		Audio.play_ambience("rain")
		Audio.play_sfx("thunder", 0.0, 1.0))
	await _measure("combat burst", func() -> void:
		Audio.play_music("boss", 0.2)
		for i in 8:
			Audio.play_sfx("hit_flesh", 0.0, 1.0)
		for i in 4:
			Audio.play_sfx("punch_heavy", 0.0, 1.0)
		Audio.play_sfx("boss_roar", 0.0, 1.0))
	await _measure("boss pile-up", func() -> void:
		for i in 12:
			Audio.play_sfx("hit_flesh", 0.0, 1.0)
		Audio.play_sfx("thunder", 0.0, 1.0)
		Audio.play_sfx("boss_swing", 0.0, 1.0))
	await _measure("farming + ui", func() -> void:
		Audio.play_music("explore", 0.2)
		Audio.play_ambience("forest")
		for i in 6:
			Audio.play_sfx("chop", 0.0, 1.0)
		for i in 6:
			Audio.play_sfx("plant", 0.0, 1.0)
		for i in 8:
			Audio.play_sfx("ui_move", 0.0, 1.0)
		Audio.play_sfx("coin", 0.0, 1.0))
	await _measure("positional fire", func() -> void:
		Audio.loop_positional("probe_fire", "campfire", Vector2(0, 0), 400.0, 0.0))
	await _measure("footsteps", func() -> void:
		for i in 12:
			Audio.play_footstep(i % 3, 0.8))
	await _measure("sustained stress", func() -> void:
		_stress_burst())
	# Proof the limiter is the thing holding the ceiling: bypass it and repeat
	# the worst burst. This number is the raw mix the old single bus produced.
	var master_idx := AudioServer.get_bus_index("Master")
	var limiter_idx := -1
	for i in AudioServer.get_bus_effect_count(master_idx):
		if AudioServer.get_bus_effect(master_idx, i) is AudioEffectHardLimiter:
			limiter_idx = i
	if limiter_idx >= 0:
		AudioServer.set_bus_effect_enabled(master_idx, limiter_idx, false)
	await _measure("boss pile-up raw", func() -> void:
		Audio.play_music("boss", 0.0)
		Audio.play_ambience("rain")
		for i in 8:
			Audio.play_sfx("hit_flesh", 0.0, 1.0)
		for i in 4:
			Audio.play_sfx("thunder", 0.0, 1.0)
		for i in 4:
			Audio.play_sfx("boss_roar", 0.0, 1.0))
	AudioServer.set_bus_effect_enabled(master_idx, limiter_idx, true)
	print("AUDIO PROBE END")
	Audio.shutdown()
	await get_tree().process_frame
	Router.quit_game()


## Forty full-volume hits, 40 ms apart, with the storm bed underneath: the
## heaviest realistic stacking the throttle and limiter must absorb.
func _stress_burst() -> void:
	Audio.play_music("boss", 0.2)
	Audio.play_ambience("rain")
	for i in 40:
		Audio.play_sfx("hit_flesh", 0.05, 1.0)
		if i % 4 == 0:
			Audio.play_sfx("thunder", 0.0, 1.0)
		await get_tree().create_timer(0.04).timeout


func _measure(label: String, setup: Callable) -> void:
	setup.call()
	var peak := -200.0
	var frames := 0
	while frames < 90:
		await get_tree().process_frame
		frames += 1
		peak = maxf(peak, AudioServer.get_bus_peak_volume_left_db(0, 0))
	print("PEAK %-22s %7.2f dBFS  voices=%d pos=%d music=%6.2f sfx=%6.2f amb=%6.2f ui=%6.2f combat=%6.2f weather=%6.2f steps=%6.2f" % [
		label, peak, Audio.active_voices(), Audio.positional_count(), Audio.bus_peak_db("Music"),
		Audio.bus_peak_db("SFX"), Audio.bus_peak_db("Ambience"), Audio.bus_peak_db("UI"),
		Audio.bus_peak_db("Combat"), Audio.bus_peak_db("Weather"),
		Audio.bus_peak_db("Footsteps")])
