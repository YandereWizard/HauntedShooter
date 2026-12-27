extends SceneTree

## Procedural haunted jukebox loops, adaptive intensity, mute/volume, and JSON persistence.
##   godot --headless --path . -s res://tests/jukebox_synth_test.gd

const SynthScript := preload("res://scripts/jukebox/jukebox_synth.gd")
const ControllerScript := preload("res://scripts/jukebox/jukebox_controller.gd")
const PanelScene := preload("res://scenes/jukebox/haunted_jukebox_scene.tscn")
const STORE := "user://jukebox_settings_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	_wipe_store()
	var checks := [
		["pcm", _check_pcm()],
		["tracks", await _check_track_switching()],
		["intensity", await _check_intensity()],
		["mute_volume", await _check_mute_volume()],
		["persist", await _check_persistence()],
		["lock", await _check_track_lock()],
		["scene", await _check_scene()],
	]
	var failed := false
	for row in checks:
		var message := str(row[1])
		if message != "":
			push_error(message)
			print("FAIL ", row[0], ": ", message)
			failed = true
		else:
			print("PASS ", row[0])
	_wipe_store()
	for _i in 8:
		await process_frame
	if failed:
		quit(1)
		return
	print("JUKEBOX SYNTH PASS")
	quit(0)


func _wipe_store() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	if FileAccess.file_exists("user://jukebox_settings.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://jukebox_settings.json"))


func _check_pcm() -> String:
	var synth: JukeboxSynth = SynthScript.new()
	if synth.track_ids().size() != 4:
		return "synth should expose four original tracks"
	var peaks: Dictionary = {}
	for track_id in synth.track_ids():
		for level in 3:
			var wav: AudioStreamWAV = synth.build_loop(track_id, level)
			if wav == null:
				return "%s intensity %d did not build a WAV" % [track_id, level]
			if wav.data.is_empty():
				return "%s intensity %d PCM is empty" % [track_id, level]
			if wav.data.size() < 8000:
				return "%s intensity %d PCM is too small (%d bytes)" % [track_id, level, wav.data.size()]
			if wav.mix_rate < 16000:
				return "%s mix rate is too low" % track_id
			if wav.loop_mode != AudioStreamWAV.LOOP_FORWARD:
				return "%s should loop" % track_id
			var peak := _pcm_peak(wav.data)
			if peak < 800:
				return "%s intensity %d is silent (peak %d)" % [track_id, level, peak]
			peaks["%s:%d" % [track_id, level]] = peak
		var calm: AudioStreamWAV = synth.build_loop(track_id, 0)
		var boss: AudioStreamWAV = synth.build_loop(track_id, 2)
		if calm.data == boss.data:
			return "%s CALM and BOSS mixes should differ" % track_id
		if synth.track_title(track_id) == "":
			return "%s is missing a title" % track_id
	if synth.track_title("porch_swing_blues") != "Porch Swing Blues":
		return "Porch Swing Blues title mismatch"
	if synth.track_title("graveyard_surf") != "Graveyard Surf":
		return "Graveyard Surf title mismatch"
	if synth.track_title("blood_moon_organ") != "Blood Moon Organ":
		return "Blood Moon Organ title mismatch"
	if synth.track_title("boss_bell_frenzy") != "Boss Bell Frenzy":
		return "Boss Bell Frenzy title mismatch"
	synth.clear_cache()
	return ""


func _check_track_switching() -> String:
	var controller := await _make_controller()
	if controller.current_track() != "porch_swing_blues":
		_drop(controller)
		return "default track should be Porch Swing Blues"
	controller.play_track("graveyard_surf")
	if controller.current_track() != "graveyard_surf":
		_drop(controller)
		return "play_track did not switch to Graveyard Surf"
	if controller.current_stream() == null or controller.current_stream().data.is_empty():
		_drop(controller)
		return "Graveyard Surf stream is empty after switch"
	controller.next_track()
	if controller.current_track() != "blood_moon_organ":
		_drop(controller)
		return "next_track should land on Blood Moon Organ"
	controller.next_track()
	if controller.current_track() != "boss_bell_frenzy":
		_drop(controller)
		return "next_track should land on Boss Bell Frenzy"
	controller.next_track()
	if controller.current_track() != "porch_swing_blues":
		_drop(controller)
		return "next_track should wrap to Porch Swing Blues"
	controller.prev_track()
	if controller.current_track() != "boss_bell_frenzy":
		_drop(controller)
		return "prev_track should wrap to Boss Bell Frenzy"
	controller.play_track(2)
	if controller.current_track() != "graveyard_surf":
		_drop(controller)
		return "play_track(2) should select Graveyard Surf"
	_drop(controller)
	await process_frame
	return ""


func _check_intensity() -> String:
	var controller := await _make_controller()
	controller.set_intensity("CALM")
	if controller.current_intensity_name() != "CALM":
		_drop(controller)
		return "set_intensity(CALM) failed"
	var calm := controller.current_stream()
	controller.set_intensity("WAVE")
	if controller.current_intensity_name() != "WAVE":
		_drop(controller)
		return "set_intensity(WAVE) failed"
	controller.tick(ControllerScript.CROSSFADE * 0.5)
	if controller.fade_amount() <= 0.05 or controller.fade_amount() >= 0.95:
		_drop(controller)
		return "intensity change should still be crossfading halfway"
	controller.tick(ControllerScript.CROSSFADE)
	if controller.fade_amount() < 0.99:
		_drop(controller)
		return "intensity crossfade should finish"
	controller.set_intensity("BOSS")
	if controller.current_intensity() != 2:
		_drop(controller)
		return "set_intensity(BOSS) failed"
	var boss := controller.current_stream()
	if calm == null or boss == null or calm.data == boss.data:
		_drop(controller)
		return "CALM and BOSS streams should be distinct mixes"
	controller.set_intensity(0)
	if controller.current_intensity_name() != "CALM":
		_drop(controller)
		return "set_intensity(0) should resolve to CALM"
	_drop(controller)
	await process_frame
	return ""


func _check_mute_volume() -> String:
	var controller := await _make_controller()
	controller.set_volume(0.4)
	if absf(controller.volume() - 0.4) > 0.001:
		_drop(controller)
		return "set_volume did not store 0.4"
	controller.set_volume(1.7)
	if absf(controller.volume() - 1.0) > 0.001:
		_drop(controller)
		return "volume should clamp to 1"
	controller.set_volume(-0.2)
	if absf(controller.volume() - 0.0) > 0.001:
		_drop(controller)
		return "volume should clamp to 0"
	controller.set_volume(0.75)
	if controller.is_muted():
		_drop(controller)
		return "controller should start unmuted"
	controller.toggle_mute()
	if not controller.is_muted():
		_drop(controller)
		return "toggle_mute should mute"
	controller.tick(0.016)
	controller.toggle_mute()
	if controller.is_muted():
		_drop(controller)
		return "toggle_mute should unmute"
	if absf(controller.volume() - 0.75) > 0.001:
		_drop(controller)
		return "unmute should keep the previous volume"
	_drop(controller)
	await process_frame
	return ""


func _check_persistence() -> String:
	_wipe_store()
	var controller := await _make_controller()
	controller.play_track("blood_moon_organ")
	controller.set_intensity("BOSS")
	controller.set_volume(0.33)
	controller.set_muted(true)
	controller.set_track_locked(true)
	if not controller.save_settings():
		_drop(controller)
		return "save_settings failed"
	if not FileAccess.file_exists(STORE):
		_drop(controller)
		return "jukebox settings JSON was not written"
	_drop(controller)
	await process_frame

	var restored := ControllerScript.new()
	restored.settings_path = STORE
	root.add_child(restored)
	await process_frame
	if restored.current_track() != "blood_moon_organ":
		_drop(restored)
		return "persisted track did not restore"
	if restored.current_intensity_name() != "BOSS":
		_drop(restored)
		return "persisted intensity did not restore"
	if absf(restored.volume() - 0.33) > 0.001:
		_drop(restored)
		return "persisted volume did not restore"
	if not restored.is_muted():
		_drop(restored)
		return "persisted mute did not restore"
	if not restored.is_track_locked():
		_drop(restored)
		return "persisted track lock did not restore"
	_drop(restored)
	await process_frame
	return ""


func _check_track_lock() -> String:
	var controller := await _make_controller()
	controller.play_track("graveyard_surf")
	controller.set_track_locked(true)
	if not controller.is_track_locked():
		_drop(controller)
		return "track lock did not engage"
	controller.apply_wave_intensity("BOSS")
	if controller.current_track() != "graveyard_surf":
		_drop(controller)
		return "track lock should keep Graveyard Surf when intensity jumps to BOSS"
	if controller.current_intensity_name() != "BOSS":
		_drop(controller)
		return "track lock should still allow intensity layering"
	controller.toggle_track_lock()
	if controller.is_track_locked():
		_drop(controller)
		return "toggle_track_lock should release the lock"
	_drop(controller)
	await process_frame
	return ""


func _check_scene() -> String:
	root.size = Vector2i(1280, 720)
	var panel := PanelScene.instantiate() as Control
	if panel == null:
		return "haunted jukebox scene did not instantiate"
	root.add_child(panel)
	await process_frame
	await process_frame
	if panel.get("controller") == null:
		_drop(panel)
		return "jukebox scene is missing its controller"
	panel.call("play_track", 3)
	await process_frame
	var controller: JukeboxController = panel.get("controller")
	if controller.current_track() != "blood_moon_organ":
		_drop(panel)
		return "scene play_track(3) should select Blood Moon Organ"
	panel.call("set_intensity", "CALM")
	await process_frame
	if controller.current_intensity_name() != "CALM":
		_drop(panel)
		return "scene intensity toggle did not reach CALM"
	_drop(panel)
	await process_frame
	await process_frame
	return ""


func _drop(node: Node) -> void:
	if node == null:
		return
	if node.has_method("halt"):
		node.call("halt")
	var nested: Variant = node.get("controller")
	if nested != null and nested.has_method("halt"):
		nested.call("halt")
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _make_controller() -> JukeboxController:
	_wipe_store()
	var controller: JukeboxController = ControllerScript.new()
	controller.settings_path = STORE
	root.add_child(controller)
	await process_frame
	return controller


func _pcm_peak(data: PackedByteArray) -> int:
	var peak := 0
	var frames := int(data.size() / 2)
	var step := maxi(1, int(frames / 4000))
	for i in range(0, frames, step):
		var lo := int(data[i * 2])
		var hi := int(data[i * 2 + 1])
		var sample := lo | (hi << 8)
		if sample >= 32768:
			sample -= 65536
		peak = maxi(peak, absi(sample))
	return peak
