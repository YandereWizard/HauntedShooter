extends SceneTree

## Procedural comic-rock loops, adaptive intensity crossfades, mute/volume
## persistence, and the comic SFX bank.
##   godot --headless --path . -s res://tests/comic_audio_test.gd

const PcmScript := preload("res://scripts/comic_audio/comic_pcm.gd")
const SynthScript := preload("res://scripts/comic_audio/comic_music_synth.gd")
const SfxScript := preload("res://scripts/comic_audio/comic_sfx_bank.gd")
const StoreScript := preload("res://scripts/comic_audio/comic_volume_store.gd")
const ScoreScript := preload("res://scripts/comic_audio/comic_adaptive_score.gd")
const OverlayScene := preload("res://scenes/comic_audio/comic_mixer_overlay.tscn")
const STORE := "user://comic_audio_mixer_test.json"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	_wipe_store()
	var checks := [
		["pcm", _check_pcm()],
		["sfx_pcm", _check_sfx_pcm()],
		["intensity", await _check_intensity()],
		["states", await _check_states()],
		["mute_volume", await _check_mute_volume()],
		["persist", await _check_persistence()],
		["sfx_play", await _check_sfx_playback()],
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
	for _i in 16:
		await process_frame
	if failed:
		quit(1)
		return
	print("COMIC AUDIO PASS")
	quit(0)


func _wipe_store() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	if FileAccess.file_exists("user://comic_audio_mixer.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://comic_audio_mixer.json"))
	if FileAccess.file_exists("user://comic_audio_mixer_capture.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://comic_audio_mixer_capture.json"))


func _check_pcm() -> String:
	var synth: ComicMusicSynth = SynthScript.new()
	if synth.state_ids().size() != 5:
		return "synth should expose five game-state loops"
	var fingerprints: Dictionary = {}
	for state_id in synth.state_ids():
		var wav: AudioStreamWAV = synth.build_loop(state_id)
		if wav == null:
			return "%s did not build a WAV" % state_id
		if wav.data.is_empty():
			return "%s PCM is empty" % state_id
		if wav.data.size() < 8000:
			return "%s PCM is too small (%d bytes)" % [state_id, wav.data.size()]
		if wav.mix_rate < 16000:
			return "%s mix rate is too low" % state_id
		if wav.loop_mode != AudioStreamWAV.LOOP_FORWARD:
			return "%s should loop" % state_id
		if wav.format != AudioStreamWAV.FORMAT_16_BITS:
			return "%s should be 16-bit PCM" % state_id
		var peak: int = PcmScript.pcm_peak_i16(wav.data)
		if peak < 800:
			return "%s is silent (peak %d)" % [state_id, peak]
		var rms: float = PcmScript.pcm_rms_i16(wav.data)
		if rms < 0.02:
			return "%s RMS is too quiet (%.4f)" % [state_id, rms]
		var seam: int = PcmScript.seam_delta(wav.data)
		if seam > 12000:
			return "%s loop seam is too sharp (%d)" % [state_id, seam]
		if synth.state_title(state_id) == "":
			return "%s is missing a title" % state_id
		if synth.loop_seconds(state_id) < 2.0:
			return "%s loop is too short" % state_id
		fingerprints[state_id] = wav.data
	var ids: Array = fingerprints.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if fingerprints[ids[i]] == fingerprints[ids[j]]:
				return "%s and %s should be distinct mixes" % [ids[i], ids[j]]
	if synth.state_title("main_menu") != "Spooky Comic Surf Vamp":
		return "main menu title mismatch"
	if synth.resolve_state_id("blood_moon") != "high_intensity":
		return "blood_moon should resolve to high_intensity"
	if synth.resolve_state_id("foundry") != "shop":
		return "foundry should resolve to shop"
	synth.clear_cache()
	return ""


func _check_sfx_pcm() -> String:
	var bank: ComicSfxBank = SfxScript.new()
	if bank.sfx_ids().size() != 6:
		return "SFX bank should expose six comic cues"
	for sfx_id in bank.sfx_ids():
		var wav: AudioStreamWAV = bank.build(sfx_id)
		if wav == null:
			return "%s did not build a WAV" % sfx_id
		if wav.data.is_empty():
			return "%s PCM is empty" % sfx_id
		if wav.loop_mode == AudioStreamWAV.LOOP_FORWARD:
			return "%s should be a one-shot" % sfx_id
		var peak: int = PcmScript.pcm_peak_i16(wav.data)
		if peak < 600:
			return "%s is silent (peak %d)" % [sfx_id, peak]
		if bank.sfx_title(sfx_id) == "":
			return "%s is missing a title" % sfx_id
	if bank.resolve_sfx_id("POW!") != "pow_crit":
		return "POW! should resolve to pow_crit"
	if bank.resolve_sfx_id("SIZZLE!") != "sizzle_salt":
		return "SIZZLE! should resolve to sizzle_salt"
	bank.clear_cache()
	return ""


func _check_intensity() -> String:
	var score := await _make_score()
	score.set_state("early_wave")
	score.set_wave_intensity(0.0)
	score.tick(ScoreScript.CROSSFADE)
	if score.weight_of("early_wave") < 0.95:
		_drop(score)
		return "intensity 0 should settle on the early-wave bed"
	if score.weight_of("high_intensity") > 0.05:
		_drop(score)
		return "intensity 0 should keep Blood Moon silent"
	score.set_wave_intensity(1.0)
	if score.target_of("high_intensity") < 0.95:
		_drop(score)
		return "intensity 1 should target the high-intensity bed"
	score.tick(ScoreScript.CROSSFADE * 0.5)
	var mid_high := score.weight_of("high_intensity")
	if mid_high <= 0.05 or mid_high >= 0.95:
		_drop(score)
		return "intensity rise should still be crossfading halfway"
	score.tick(ScoreScript.CROSSFADE)
	if score.weight_of("high_intensity") < 0.95:
		_drop(score)
		return "high-intensity crossfade should finish"
	if score.weight_of("early_wave") > 0.05:
		_drop(score)
		return "early-wave bed should fade out at full intensity"
	score.set_wave_intensity(0.5)
	score.tick(ScoreScript.CROSSFADE)
	if score.weight_of("early_wave") < 0.15 or score.weight_of("high_intensity") < 0.15:
		_drop(score)
		return "mid intensity should keep both combat beds audible"
	var combat: Dictionary = score.combat_weights(0.5)
	if float(combat["early_wave"]) + float(combat["high_intensity"]) < 0.99:
		_drop(score)
		return "combat weights should sum to 1"
	_drop(score)
	await process_frame
	return ""


func _check_states() -> String:
	var score := await _make_score()
	score.apply_match_context(true, false, false, false, 0.2)
	score.tick(ScoreScript.CROSSFADE)
	if score.current_state() != "main_menu":
		_drop(score)
		return "menu context should select main_menu"
	if score.weight_of("main_menu") < 0.95:
		_drop(score)
		return "main menu bed should be fully up"
	score.apply_match_context(false, true, false, false, 0.2)
	score.tick(ScoreScript.CROSSFADE)
	if score.current_state() != "shop" or score.weight_of("shop") < 0.95:
		_drop(score)
		return "shop context should select the foundry groove"
	score.apply_match_context(false, false, true, false, 0.9)
	score.tick(ScoreScript.CROSSFADE)
	if score.current_state() != "boss_fight" or score.weight_of("boss_fight") < 0.95:
		_drop(score)
		return "boss context should select the organ stomp"
	score.apply_match_context(false, false, false, true, 0.4)
	score.tick(ScoreScript.CROSSFADE)
	if score.current_state() != "high_intensity":
		_drop(score)
		return "Blood Moon should force the high-intensity bed"
	if score.wave_intensity() < 0.8:
		_drop(score)
		return "Blood Moon should raise wave intensity"
	_drop(score)
	await process_frame
	return ""


func _check_mute_volume() -> String:
	var score := await _make_score()
	score.set_master(0.4)
	if absf(score.master_volume() - 0.4) > 0.001:
		_drop(score)
		return "set_master did not store 0.4"
	score.set_music(1.7)
	if absf(score.music_volume() - 1.0) > 0.001:
		_drop(score)
		return "music volume should clamp to 1"
	score.set_sfx_volume(-0.2)
	if absf(score.sfx_volume() - 0.0) > 0.001:
		_drop(score)
		return "SFX volume should clamp to 0"
	score.set_master(0.75)
	score.set_music(0.6)
	score.set_sfx_volume(0.5)
	if score.is_muted():
		_drop(score)
		return "score should start unmuted"
	score.toggle_mute()
	if not score.is_muted():
		_drop(score)
		return "toggle_mute should mute"
	score.tick(0.016)
	var menu_player := score.player_for("main_menu")
	if menu_player != null and menu_player.volume_db > -70.0:
		_drop(score)
		return "muted music players should sit at silence"
	score.toggle_mute()
	if score.is_muted():
		_drop(score)
		return "toggle_mute should unmute"
	if absf(score.master_volume() - 0.75) > 0.001:
		_drop(score)
		return "unmute should keep the previous master volume"
	if absf(score.music_volume() - 0.6) > 0.001:
		_drop(score)
		return "unmute should keep the previous music volume"
	_drop(score)
	await process_frame
	return ""


func _check_persistence() -> String:
	_wipe_store()
	var score := await _make_score()
	score.set_master(0.33)
	score.set_music(0.44)
	score.set_sfx_volume(0.55)
	score.set_muted(true)
	if not score.save_settings():
		_drop(score)
		return "save_settings failed"
	if not FileAccess.file_exists(STORE):
		_drop(score)
		return "comic audio mixer JSON was not written"
	_drop(score)
	await process_frame

	var restored: ComicAdaptiveScore = ScoreScript.new()
	restored.settings_path = STORE
	root.add_child(restored)
	await process_frame
	if absf(restored.master_volume() - 0.33) > 0.001:
		_drop(restored)
		return "persisted master volume did not restore"
	if absf(restored.music_volume() - 0.44) > 0.001:
		_drop(restored)
		return "persisted music volume did not restore"
	if absf(restored.sfx_volume() - 0.55) > 0.001:
		_drop(restored)
		return "persisted SFX volume did not restore"
	if not restored.is_muted():
		_drop(restored)
		return "persisted mute did not restore"
	_drop(restored)
	await process_frame
	return ""


func _check_sfx_playback() -> String:
	var score := await _make_score()
	for sfx_id in SfxScript.SFX_IDS:
		if not score.play_sfx(sfx_id):
			_drop(score)
			return "play_sfx(%s) failed" % sfx_id
		if score.last_sfx != sfx_id:
			_drop(score)
			return "last_sfx should be %s" % sfx_id
	if score.sfx_play_count != SfxScript.SFX_IDS.size():
		_drop(score)
		return "SFX play count should match the bank size"
	if score.play_sfx("not_a_cue"):
		_drop(score)
		return "unknown SFX ids should be refused"
	if not score.play_sfx("POW!"):
		_drop(score)
		return "POW! alias should play the crit crack"
	if score.last_sfx != "pow_crit":
		_drop(score)
		return "POW! should resolve to pow_crit"
	_drop(score)
	await process_frame
	return ""


func _check_scene() -> String:
	root.size = Vector2i(1280, 720)
	var overlay := OverlayScene.instantiate() as Control
	if overlay == null:
		return "comic mixer overlay did not instantiate"
	overlay.set("settings_path", STORE)
	root.add_child(overlay)
	await process_frame
	await process_frame
	if overlay.get("score") == null:
		_drop(overlay)
		return "mixer overlay is missing its score"
	overlay.call("open")
	await process_frame
	var score: ComicAdaptiveScore = overlay.get("score")
	overlay.call("audition", "gunshot")
	await process_frame
	if score.last_sfx != "gunshot":
		_drop(overlay)
		return "audition button path should play gunshot"
	score.set_state("shop")
	await process_frame
	if score.current_state() != "shop":
		_drop(overlay)
		return "overlay score should accept the foundry state"
	_drop(overlay)
	await process_frame
	await process_frame
	return ""


func _drop(node: Node) -> void:
	if node == null:
		return
	if node.has_method("halt"):
		node.call("halt")
	var nested: Variant = node.get("score")
	if nested != null and nested.has_method("halt"):
		nested.call("halt")
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _make_score() -> ComicAdaptiveScore:
	_wipe_store()
	var score: ComicAdaptiveScore = ScoreScript.new()
	score.settings_path = STORE
	root.add_child(score)
	await process_frame
	return score
