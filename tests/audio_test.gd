extends SceneTree

## Looping night ambience, boss battle music, and the upgraded combat mix.
##   godot --headless --path . -s res://tests/audio_test.gd

const MusicScript := preload("res://scripts/view/music_player.gd")
const SfxScript := preload("res://scripts/view/sfx_player.gd")
const AMBIENCE_PATH := "res://assets/audio/haunted_ambience.ogg"
const MANSION_PATH := "res://assets/audio/ambience_mansion.ogg"
const CHAPEL_PATH := "res://assets/audio/ambience_chapel.ogg"
const ORCHARD_PATH := "res://assets/audio/ambience_orchard.ogg"
const BOSS_PATH := "res://assets/audio/boss_theme.ogg"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var message := _check_streams()
	if message == "":
		message = _check_disk_fallback()
	if message == "":
		message = _check_bus_layout()
	if message == "":
		message = _check_gunshot_spectrum()
	if message == "":
		message = await _check_voice_pool()
	if message == "":
		message = await _check_priority_steal()
	if message == "":
		message = await _check_cooldowns()
	if message == "":
		message = await _check_combat_routing()
	if message == "":
		message = await _check_xp_pentatonic()
	if message == "":
		message = await _check_orb_pickup_chime()
	if message == "":
		message = _check_stage_ambience()
	if message == "":
		message = _check_ducking_safety()
	if message == "":
		message = await _check_match_lifecycle()
	if message == "":
		message = await _check_headless_cleanup()
	if message != "":
		push_error(message)
		quit(1)
		return
	print("AUDIO PASS")
	await _drain_audio()
	quit(0)


func _check_streams() -> String:
	var ambience: AudioStream = MusicScript.load_looping_ogg(AMBIENCE_PATH)
	var mansion: AudioStream = MusicScript.load_looping_ogg(MANSION_PATH)
	var chapel: AudioStream = MusicScript.load_looping_ogg(CHAPEL_PATH)
	var orchard: AudioStream = MusicScript.load_looping_ogg(ORCHARD_PATH)
	var boss: AudioStream = MusicScript.load_looping_ogg(BOSS_PATH)
	if ambience == null:
		return "haunted_ambience.ogg did not load"
	if mansion == null:
		return "ambience_mansion.ogg did not load"
	if chapel == null:
		return "ambience_chapel.ogg did not load"
	if orchard == null:
		return "ambience_orchard.ogg did not load"
	if boss == null:
		return "boss_theme.ogg did not load"
	if not MusicScript.stream_loops(ambience):
		return "haunted_ambience.ogg should loop"
	if not MusicScript.stream_loops(boss):
		return "boss_theme.ogg should loop"
	if ambience.get_length() < 20.0 or ambience.get_length() > 30.5:
		return "ambience length should stay in the 20-30 s bed, got %.3f" % ambience.get_length()
	if chapel.get_length() < 20.0 or chapel.get_length() > 30.5:
		return "chapel ambience length should stay in the 20-30 s bed, got %.3f" % chapel.get_length()
	if orchard.get_length() < 20.0 or orchard.get_length() > 30.5:
		return "orchard ambience length should stay in the 20-30 s bed, got %.3f" % orchard.get_length()
	if boss.get_length() < 59.0 or boss.get_length() > 61.0:
		return "boss theme length should stay near 60 s, got %.3f" % boss.get_length()
	return ""


func _check_disk_fallback() -> String:
	## Fresh checkouts can play before Godot writes the imported cache.
	if not FileAccess.file_exists(AMBIENCE_PATH) or not FileAccess.file_exists(BOSS_PATH):
		return "ogg files are missing from assets/audio"
	var ambience := AudioStreamOggVorbis.load_from_file(AMBIENCE_PATH)
	var boss := AudioStreamOggVorbis.load_from_file(BOSS_PATH)
	if ambience == null or boss == null:
		var disk_ambience := ProjectSettings.globalize_path(AMBIENCE_PATH)
		var disk_boss := ProjectSettings.globalize_path(BOSS_PATH)
		ambience = AudioStreamOggVorbis.load_from_file(disk_ambience)
		boss = AudioStreamOggVorbis.load_from_file(disk_boss)
	if ambience == null:
		return "AudioStreamOggVorbis.load_from_file failed for haunted_ambience.ogg"
	if boss == null:
		return "AudioStreamOggVorbis.load_from_file failed for boss_theme.ogg"
	ambience.loop = true
	boss.loop = true
	if not ambience.loop or not boss.loop:
		return "fallback streams should accept loop = true"
	ambience = null
	boss = null
	return ""


func _bus_index(bus_name: String) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return AudioServer.get_bus_index("Master")
	return idx


func _check_bus_layout() -> String:
	AudioBuses.ensure_layout()
	for bus_name in ["Master", "Music", "Ambience", "SFX", "UI"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			return "bus layout is missing %s" % bus_name
	if AudioServer.get_bus_send(_bus_index("Music")) != "Master":
		return "Music should send to Master"
	if AudioServer.get_bus_send(_bus_index("Ambience")) != "Master":
		return "Ambience should send to Master"
	if AudioServer.get_bus_send(_bus_index("SFX")) != "Master":
		return "SFX should send to Master"
	if AudioServer.get_bus_send(_bus_index("UI")) != "Master":
		return "UI should send to Master"
	var master := AudioServer.get_bus_index("Master")
	if master < 0 or AudioServer.get_bus_effect_count(master) < 1:
		return "Master should carry the limiter"
	if not (AudioServer.get_bus_effect(master, 0) is AudioEffectLimiter):
		return "Master effect 0 should be AudioEffectLimiter"
	var limiter := AudioServer.get_bus_effect(master, 0) as AudioEffectLimiter
	if absf(limiter.ceiling_db + 1.0) > 0.05 or absf(limiter.threshold_db + 4.0) > 0.05:
		return "Master limiter ceiling/threshold drifted from the blueprint"
	if absf(limiter.soft_clip_db - 2.0) > 0.05 or absf(limiter.soft_clip_ratio - 10.0) > 0.05:
		return "Master limiter soft clip drifted from the blueprint"
	var layout_text := FileAccess.get_file_as_string("res://default_bus_layout.tres")
	if layout_text.find("bus/1/volume_db = -8.0") < 0 or layout_text.find("bus/2/volume_db = -12.0") < 0:
		return "bus layout should keep Music at -8 dB and Ambience at -12 dB"
	if layout_text.find("bus/3/volume_db = -2.0") < 0 or layout_text.find("bus/4/volume_db = -4.0") < 0:
		return "bus layout should keep SFX at -2 dB and UI at -4 dB"
	var music := AudioServer.get_bus_index("Music")
	if music < 0 or AudioServer.get_bus_effect_count(music) < 1:
		return "Music should carry the EQ carve"
	if not (AudioServer.get_bus_effect(music, 0) is AudioEffectEQ6):
		return "Music effect 0 should be AudioEffectEQ6"
	var eq := AudioServer.get_bus_effect(music, 0) as AudioEffectEQ6
	if absf(eq.get_band_gain_db(2) + 2.5) > 0.05 or absf(eq.get_band_gain_db(3) + 2.5) > 0.05:
		return "Music EQ should dip 320 Hz and 1000 Hz by 2.5 dB"
	var ambience := AudioServer.get_bus_index("Ambience")
	if ambience < 0 or not (AudioServer.get_bus_effect(ambience, 0) is AudioEffectLowPassFilter):
		return "Ambience should carry a low-pass filter"
	var lpf := AudioServer.get_bus_effect(ambience, 0) as AudioEffectLowPassFilter
	if absf(lpf.cutoff_hz - 3200.0) > 1.0:
		return "Ambience low-pass cutoff should sit at 3200 Hz"
	var sfx := AudioServer.get_bus_index("SFX")
	if sfx < 0 or AudioServer.get_bus_effect_count(sfx) < 2:
		return "SFX should carry compressor and reverb"
	if not (AudioServer.get_bus_effect(sfx, 0) is AudioEffectCompressor):
		return "SFX effect 0 should be AudioEffectCompressor"
	if not (AudioServer.get_bus_effect(sfx, 1) is AudioEffectReverb):
		return "SFX effect 1 should be AudioEffectReverb"
	var ui := AudioServer.get_bus_index("UI")
	if ui >= 0 and AudioServer.get_bus_effect_count(ui) != 0:
		return "UI bus should stay clean and dry"
	if AudioBuses.safe_bus("MissingBusName") != "Master":
		return "missing bus lookups should fall back to Master"
	var original := ["Master", "Music", "Ambience", "SFX", "UI"]
	for i in original.size():
		if AudioServer.get_bus_name(i) != original[i]:
			return "original bus order drifted at %d: %s" % [i, AudioServer.get_bus_name(i)]
	for bus_name in ["Guns", "Impacts", "Reloads"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			return "bus layout is missing %s" % bus_name
		if AudioServer.get_bus_send(_bus_index(bus_name)) != "SFX":
			return "%s should send to SFX" % bus_name
	var guns := AudioServer.get_bus_index("Guns")
	if guns < 0 or AudioServer.get_bus_effect_count(guns) < 1:
		return "Guns should carry a gentle compressor"
	if not (AudioServer.get_bus_effect(guns, 0) is AudioEffectCompressor):
		return "Guns effect 0 should be AudioEffectCompressor"
	var gun_comp := AudioServer.get_bus_effect(guns, 0) as AudioEffectCompressor
	if absf(gun_comp.ratio - 3.0) > 0.05:
		return "Guns compressor should sit near 3:1, got %.2f" % gun_comp.ratio
	if layout_text.find("bus/5/name = &\"Guns\"") < 0 or layout_text.find("bus/6/name = &\"Impacts\"") < 0:
		return "bus layout should add Guns and Impacts after the original five buses"
	if layout_text.find("bus/7/name = &\"Reloads\"") < 0:
		return "bus layout should add Reloads after Impacts"
	return ""


func _check_gunshot_spectrum() -> String:
	for cue in ["shot", "shot_rifle", "shot_smg", "shot_shotgun", "shot_revolver", "shot_blunder"]:
		var stats := _wav_stats("res://assets/audio/%s.wav" % cue)
		if stats.is_empty():
			return "%s.wav did not decode for the spectrum check" % cue
		if int(stats.get("rate", 0)) != 44100 or int(stats.get("channels", 0)) != 1 or int(stats.get("bits", 0)) != 16:
			return "%s should stay 44.1 kHz mono 16-bit" % cue
		if float(stats.get("peak", 1.0)) >= 1.0:
			return "%s peak reached 0 dBFS" % cue
		if float(stats.get("peak_db", 0.0)) > -0.4:
			return "%s peak %.2f dBFS should stay near -1 dBFS" % [cue, float(stats.get("peak_db", 0.0))]
		if float(stats.get("crack", 0.0)) < 0.15:
			return "%s should keep a real 1-4 kHz crack, got %.1f%%" % [cue, float(stats.get("crack", 0.0)) * 100.0]
		if float(stats.get("sub", 1.0)) > 0.12:
			return "%s still dumps too much energy below 200 Hz (%.1f%%)" % [cue, float(stats.get("sub", 1.0)) * 100.0]
		if float(stats.get("crest", 0.0)) < 6.0:
			return "%s crest factor %.2f is too flat for a recorded transient" % [cue, float(stats.get("crest", 0.0))]
		var dur := float(stats.get("duration", 0.0))
		if dur < 0.28 or dur > 0.65:
			return "%s duration %.3fs should stay in the 0.3-0.6 s combat window" % [cue, dur]
	return ""


func _wav_stats(path: String) -> Dictionary:
	var disk := ProjectSettings.globalize_path(path)
	var wav := AudioStreamWAV.load_from_file(disk if disk != "" else path)
	if wav == null:
		wav = AudioStreamWAV.load_from_file(path)
	if wav == null or wav.data.is_empty():
		return {}
	var bytes := wav.data
	var frames := int(bytes.size() / 2)
	if wav.stereo:
		frames = int(frames / 2)
	if frames < 32:
		return {}
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var peak := 0.0
	var sum_sq := 0.0
	for i in frames:
		var idx := i * 2 * (2 if wav.stereo else 1)
		var lo := int(bytes[idx])
		var hi := int(bytes[idx + 1])
		var packed := lo | (hi << 8)
		if packed >= 32768:
			packed -= 65536
		var sample := float(packed) / 32768.0
		samples[i] = sample
		peak = maxf(peak, absf(sample))
		sum_sq += sample * sample
	var rms := sqrt(sum_sq / float(frames))
	var n := 1
	while n < frames:
		n *= 2
	var re: Array[float] = []
	var im: Array[float] = []
	re.resize(n)
	im.resize(n)
	for i in n:
		re[i] = 0.0
		im[i] = 0.0
	for i in frames:
		var window := 0.5 - 0.5 * cos(TAU * float(i) / float(maxi(frames - 1, 1)))
		re[i] = samples[i] * window
	_fft(re, im)
	var crack := 0.0
	var sub := 0.0
	var total := 0.0
	var rate := float(wav.mix_rate if wav.mix_rate > 0 else 44100)
	for k in range(1, int(n / 2)):
		var freq := float(k) * rate / float(n)
		var mag := re[k] * re[k] + im[k] * im[k]
		total += mag
		if freq < 200.0:
			sub += mag
		elif freq >= 1000.0 and freq <= 4000.0:
			crack += mag
	total = maxf(total, 0.0000001)
	return {
		"rate": wav.mix_rate,
		"channels": 2 if wav.stereo else 1,
		"bits": 16 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 8,
		"duration": float(frames) / rate,
		"peak": peak,
		"peak_db": linear_to_db(maxf(peak, 0.0000001)),
		"crest": peak / maxf(rms, 0.0000001),
		"crack": crack / total,
		"sub": sub / total,
	}


func _fft(re: Array[float], im: Array[float]) -> void:
	var n := re.size()
	var j := 0
	for i in range(1, n):
		var bit := n >> 1
		while j & bit:
			j ^= bit
			bit >>= 1
		j ^= bit
		if i < j:
			var tmp_re := re[i]
			var tmp_im := im[i]
			re[i] = re[j]
			im[i] = im[j]
			re[j] = tmp_re
			im[j] = tmp_im
	var len := 2
	while len <= n:
		var half := len >> 1
		var step := TAU / float(len)
		for start in range(0, n, len):
			for k in half:
				var angle := step * float(k)
				var wr := cos(angle)
				var wi := -sin(angle)
				var even := start + k
				var odd := even + half
				var tr := wr * re[odd] - wi * im[odd]
				var ti := wr * im[odd] + wi * re[odd]
				re[odd] = re[even] - tr
				im[odd] = im[even] - ti
				re[even] += tr
				im[even] += ti
		len <<= 1


func _fresh_sfx() -> Node:
	var sfx: Node = SfxScript.new()
	root.add_child(sfx)
	sfx.setup()
	sfx.debug_set_time_ms(1000)
	return sfx


func _check_voice_pool() -> String:
	var sfx := _fresh_sfx()
	if sfx.voice_count() != 28:
		sfx.queue_free()
		return "voice pool should hold 28 players, got %d" % sfx.voice_count()
	if sfx.sfx_voice_count() != 24 or sfx.ui_voice_count() != 4:
		sfx.queue_free()
		return "voice pool should split into 24 SFX and 4 UI voices"
	if sfx.gun_voice_count() != 8 or sfx.impact_voice_count() != 8 or sfx.reload_voice_count() != 4 or sfx.general_voice_count() != 4:
		sfx.queue_free()
		return "SFX voices should split into 8 Guns, 8 Impacts, 4 Reloads, and 4 general"
	for stream_name in ["hit_body", "hit_crit", "hit_flesh", "hit_bone", "hit_ethereal", "hit_armor", "hit_wet", "death_small", "death_heavy", "xp_small", "xp_med", "xp_large", "shot_smg", "tesla", "shot_2", "reload_revolver"]:
		if not sfx.has_stream(stream_name):
			sfx.queue_free()
			return "upgraded cue %s is missing" % stream_name
	if not sfx.play("hit"):
		sfx.queue_free()
		return "legacy hit cue should still play"
	if sfx.last_played != "hit" and sfx.last_played != "hit_body" and not str(sfx.last_played).begins_with("hit_body"):
		sfx.queue_free()
		return "legacy hit cue resolved to %s" % sfx.last_played
	sfx.stop_all()
	sfx.free()
	await _drain_audio()
	return ""


func _check_priority_steal() -> String:
	var sfx := _fresh_sfx()
	for i in 4:
		sfx.debug_set_time_ms(1000 + i)
		if not sfx.play("greenhouse_grow", 1.0, -8.0):
			sfx.queue_free()
			return "could not fill the general SFX pool with normal voices"
	if sfx.playing_count() < 4:
		sfx.queue_free()
		return "general SFX pool should keep 4 voices busy, playing %d" % sfx.playing_count()
	sfx.debug_set_time_ms(2000)
	if sfx.play("moon_mirror", 1.0, -8.0):
		sfx.queue_free()
		return "a disposable cue should not steal a busy normal voice"
	sfx.debug_set_time_ms(2100)
	if not sfx.play("shriek", 1.0, -8.0):
		sfx.queue_free()
		return "a high-priority shriek should steal a lower-priority SFX voice"
	if not sfx.last_stolen:
		sfx.queue_free()
		return "priority playback should report that it stole a voice"
	sfx.stop_all()
	sfx.free()
	await _drain_audio()
	return ""


func _check_cooldowns() -> String:
	var sfx := _fresh_sfx()
	sfx.debug_set_time_ms(5000)
	if not sfx.play("hit_body"):
		sfx.queue_free()
		return "first hit_body should play"
	sfx.debug_set_time_ms(5004)
	if sfx.play("hit_body"):
		sfx.queue_free()
		return "hit_body should ignore repeats inside 8 ms"
	sfx.debug_set_time_ms(5010)
	if not sfx.play("hit_body"):
		sfx.queue_free()
		return "hit_body should play again after 8 ms"
	sfx.debug_set_time_ms(5100)
	var burst := 0
	for _i in 4:
		if sfx.play("hit_flesh"):
			burst += 1
	if burst != 4:
		sfx.queue_free()
		return "same-frame shotgun hits should keep a burst of 4 flesh impacts, played %d" % burst
	if sfx.play("hit_flesh"):
		sfx.queue_free()
		return "hit_flesh should drop the fifth same-frame repeat"
	sfx.debug_set_time_ms(6000)
	if not sfx.play("shot_smg"):
		sfx.queue_free()
		return "first shot_smg should play"
	sfx.debug_set_time_ms(6020)
	if sfx.play("shot_smg"):
		sfx.queue_free()
		return "shot_smg should ignore repeats inside 40 ms"
	sfx.debug_set_time_ms(7000)
	if not sfx.play("coin"):
		sfx.queue_free()
		return "first coin should play"
	sfx.debug_set_time_ms(7030)
	if sfx.play("coin"):
		sfx.queue_free()
		return "coin should ignore repeats inside 55 ms"
	sfx.stop_all()
	sfx.free()
	await _drain_audio()
	return ""


func _check_combat_routing() -> String:
	var sfx := _fresh_sfx()
	sfx.debug_set_time_ms(12000)
	if sfx.variation_count("shot") < 3 or sfx.variation_count("shot_smg") < 3 or sfx.variation_count("shot_rifle") < 3:
		sfx.queue_free()
		return "each gun should keep 3-4 recorded shot variations"
	var last := ""
	var seen := {}
	for i in 8:
		sfx.debug_set_time_ms(12000 + i * 20)
		if not sfx.play("shot"):
			sfx.queue_free()
			return "shot variation %d did not play" % i
		if sfx.last_played == last:
			sfx.queue_free()
			return "shot variations should not repeat back-to-back"
		if sfx.last_bus != "Guns" and sfx.last_bus != "Master":
			sfx.queue_free()
			return "gunshots should play on the Guns bus, got %s" % sfx.last_bus
		if sfx.last_pitch < 0.96 or sfx.last_pitch > 1.04:
			sfx.queue_free()
			return "gun pitch jitter should stay within 4 percent, got %.3f" % sfx.last_pitch
		seen[sfx.last_played] = true
		last = sfx.last_played
	if seen.size() < 3:
		sfx.queue_free()
		return "round-robin shots should cycle at least 3 variations, got %d" % seen.size()
	sfx.debug_set_time_ms(13000)
	if not sfx.play("reload_click"):
		sfx.queue_free()
		return "reload_click should play"
	if sfx.last_bus != "Reloads" and sfx.last_bus != "Master":
		sfx.queue_free()
		return "reload_click should sit on Reloads, got %s" % sfx.last_bus
	sfx.debug_set_time_ms(13100)
	if not sfx.play_reload_click("revolver"):
		sfx.queue_free()
		return "revolver reload click should play"
	if not str(sfx.last_base).begins_with("reload"):
		sfx.queue_free()
		return "revolver reload resolved to %s" % sfx.last_base
	sfx.debug_set_time_ms(13200)
	if not sfx.play("coin"):
		sfx.queue_free()
		return "coin should still play on UI"
	if sfx.last_bus != "UI" and sfx.last_bus != "Master":
		sfx.queue_free()
		return "coin should stay on the UI bus, got %s" % sfx.last_bus
	if sfx.hit_cue("regular_zombie") != "hit_flesh" or sfx.hit_cue("ghoul") != "hit_flesh":
		sfx.queue_free()
		return "flesh enemies should use the flesh hit cue"
	if sfx.hit_cue("fast_skeleton") != "hit_bone" or sfx.hit_cue("coffin_bearer") != "hit_bone":
		sfx.queue_free()
		return "skeleton enemies should use the bone hit cue"
	if sfx.hit_cue("banshee") != "hit_ethereal":
		sfx.queue_free()
		return "banshee hits should use the ethereal cue"
	if sfx.hit_cue("rindwalker") != "hit_wet":
		sfx.queue_free()
		return "Rindwalker hits should use the wet cue"
	sfx.debug_set_time_ms(14000)
	var before: int = sfx.play_count
	if not sfx.play_hit(true, "heavy_zombie"):
		sfx.queue_free()
		return "armored flesh crit should play"
	if sfx.play_count < before + 3:
		sfx.queue_free()
		return "heavy zombie crit should layer flesh, armor, and crit cues"
	if sfx.last_bus != "Impacts" and sfx.last_bus != "Master":
		sfx.queue_free()
		return "hit cues should play on the Impacts bus, got %s" % sfx.last_bus
	sfx.debug_set_time_ms(15000)
	if not sfx.play("tesla"):
		sfx.queue_free()
		return "tesla cue should resolve instead of playing silently"
	if sfx.last_base != "tesla" and sfx.last_base != "zap":
		sfx.queue_free()
		return "tesla resolved to %s" % sfx.last_base
	if not str(sfx.last_played).begins_with("tesla") and not str(sfx.last_played).begins_with("zap"):
		sfx.queue_free()
		return "tesla playback used %s" % sfx.last_played
	sfx.stop_all()
	sfx.free()
	await _drain_audio()
	return ""


func _check_xp_pentatonic() -> String:
	var sfx := _fresh_sfx()
	var expected := [0, 3, 5, 7, 10, 12, 15, 17]
	for i in expected.size():
		sfx.debug_set_time_ms(8000 + i * 50)
		if not sfx.play_xp(8.0):
			sfx.queue_free()
			return "xp combo step %d did not play" % i
		var want := pow(2.0, float(expected[i]) / 12.0)
		if absf(sfx.last_pitch - want) > 0.001:
			sfx.queue_free()
			return "xp combo step %d pitch %.4f wanted %.4f" % [i, sfx.last_pitch, want]
	sfx.debug_set_time_ms(8000 + 7 * 50 + 700)
	if not sfx.play_xp(8.0):
		sfx.queue_free()
		return "xp combo should play after the 0.65 s reset"
	if absf(sfx.last_pitch - 1.0) > 0.001:
		sfx.queue_free()
		return "xp combo should reset to unison after 0.65 s of silence, got %.4f" % sfx.last_pitch
	if sfx.xp_cue(8.0) != "xp_small" or sfx.xp_cue(16.0) != "xp_med" or sfx.xp_cue(32.0) != "xp_large":
		sfx.queue_free()
		return "xp tiers should map small/med/large from the pickup amount"
	if sfx.xp_cue(4.0, "large") != "xp_large" or sfx.xp_cue(40.0, "small") != "xp_small" or sfx.xp_cue(9.0, "medium") != "xp_med":
		sfx.queue_free()
		return "orb tier should pick the matching XP chime even when the split amount is small"
	sfx.stop_all()
	sfx.free()
	await _drain_audio()
	return ""


func _check_orb_pickup_chime() -> String:
	var WispLayerScript := load("res://scripts/view/wisp_layer.gd")
	if WispLayerScript == null:
		return "wisp layer script did not load"
	var sfx := _fresh_sfx()
	var layer = WispLayerScript.new()
	root.add_child(layer)
	layer.bind(null, sfx)
	layer.defender_pos = Vector2(200.0, 80.0)
	var small: Array = XpOrbs.drops("regular_zombie", 11.0)
	layer.spawn_orbs(Vector2(200.0, 420.0), small, true)
	var steps := 0
	while layer.count() > 0 and steps < 360:
		layer._process(1.0 / 60.0)
		steps += 1
	if layer.count() != 0:
		layer.free()
		sfx.stop_all()
		sfx.free()
		return "audible small orb did not collect"
	var first_played: String = sfx.last_played
	var first_pitch: float = sfx.last_pitch
	if first_played != "xp_small" and first_played != "chime" and first_played != "xp_orb":
		layer.free()
		sfx.stop_all()
		sfx.free()
		return "small orb pickup played %s" % first_played
	if absf(first_pitch - 1.0) > 0.001:
		layer.free()
		sfx.stop_all()
		sfx.free()
		return "first orb pickup should start the pentatonic combo at unison, got %.4f" % first_pitch
	sfx.debug_advance_ms(80)
	var large: Array = [{"tier": "large", "xp": 6.0}]
	layer.spawn_orbs(Vector2(200.0, 420.0), large, true)
	steps = 0
	while layer.count() > 0 and steps < 360:
		layer._process(1.0 / 60.0)
		steps += 1
	var second_played: String = sfx.last_played
	var second_pitch: float = sfx.last_pitch
	if second_played != "xp_large":
		layer.free()
		sfx.stop_all()
		sfx.free()
		return "large orb pickup played %s" % second_played
	var second := pow(2.0, 3.0 / 12.0)
	if absf(second_pitch - second) > 0.001:
		layer.free()
		sfx.stop_all()
		sfx.free()
		return "second orb pickup should climb the D minor pentatonic, got %.4f" % second_pitch
	layer.free()
	sfx.stop_all()
	sfx.free()
	await _drain_audio()
	return ""


func _check_stage_ambience() -> String:
	if MusicScript.ambience_path_for_stage("northgate") != MANSION_PATH and MusicScript.ambience_path_for_stage("northgate") != AMBIENCE_PATH:
		return "Northgate should load the mansion ambience bed"
	if MusicScript.ambience_path_for_stage("cemetery") != CHAPEL_PATH:
		return "Cemetery Chapel should load ambience_chapel.ogg"
	if MusicScript.ambience_path_for_stage("orchard") != ORCHARD_PATH:
		return "Weeping Orchard should load ambience_orchard.ogg"
	var music: Node = MusicScript.new()
	root.add_child(music)
	music.setup()
	music.set_stage("cemetery")
	if music.ambience_path() != CHAPEL_PATH:
		music.queue_free()
		return "music player did not switch to the chapel bed"
	music.set_stage("orchard")
	if music.ambience_path() != ORCHARD_PATH:
		music.queue_free()
		return "music player did not switch to the orchard bed"
	music.set_stage("northgate")
	if music.ambience_path() != MANSION_PATH and music.ambience_path() != AMBIENCE_PATH:
		music.queue_free()
		return "music player did not restore the mansion bed"
	if music.ambience_player != null:
		music.ambience_player.stop()
		music.ambience_player.stream = null
	if music.boss_player != null:
		music.boss_player.stop()
		music.boss_player.stream = null
	music.ambience_stream = null
	music.boss_stream = null
	music.queue_free()
	return ""


func _check_ducking_safety() -> String:
	AudioBuses.restore_now()
	var music_idx := AudioServer.get_bus_index("Music")
	if music_idx < 0:
		music_idx = AudioServer.get_bus_index("Master")
	var before := AudioServer.get_bus_volume_db(music_idx) if music_idx >= 0 else 0.0
	AudioBuses.duck_stinger(0.4)
	AudioBuses.tick_duck(0.08)
	if AudioBuses.duck_amount < 0.99:
		AudioBuses.restore_now()
		return "duck attack should reach full depth in 0.08 s"
	if music_idx >= 0 and not AudioServer.is_bus_mute(music_idx):
		var ducked := AudioServer.get_bus_volume_db(music_idx)
		if ducked > before - 4.0:
			AudioBuses.restore_now()
			return "Music bus should dip about 4.5 dB during a stinger duck"
	AudioBuses.tick_duck(0.4)
	AudioBuses.tick_duck(0.6)
	if AudioBuses.ducking():
		AudioBuses.restore_now()
		return "duck envelope should finish without waiting on a SceneTree timer"
	AudioBuses.restore_now()
	return ""


func _drain_audio() -> void:
	for _i in 8:
		await process_frame


func _check_headless_cleanup() -> String:
	var sfx := _fresh_sfx()
	sfx.play("win")
	sfx.start_fuse()
	sfx.duck_stinger(0.4)
	sfx.stop_all()
	if sfx.playing_count() != 0:
		sfx.free()
		return "stop_all should silence the voice pool"
	if sfx.fuse_playing():
		sfx.free()
		return "stop_all should silence the fuse voice"
	if AudioBuses.ducking():
		sfx.free()
		return "cleanup should restore ducked buses immediately"
	sfx.free()
	await _drain_audio()
	return ""


func _check_match_lifecycle() -> String:
	var db := ContentDB.load_default()
	var boss_data: EnemyData = db.enemies.get("grave_colossus")
	if boss_data == null or not boss_data.is_boss:
		return "Grave Colossus should be flagged as a boss"
	var field: Node = (load("res://scenes/battlefield.tscn") as PackedScene).instantiate()
	root.add_child(field)
	await process_frame
	await process_frame
	if field._music == null:
		return "battlefield did not create the music player"
	var music = field._music
	if music.music_player_count() != 2:
		return "music should keep one ambience player and one boss player, got %d" % music.music_player_count()
	if music.ambience_stream == null or not MusicScript.stream_loops(music.ambience_stream):
		return "gameplay ambience stream is missing or not looping"
	if music.boss_stream == null or not MusicScript.stream_loops(music.boss_stream):
		return "boss stream is missing or not looping"
	if music.ambience_player == null or not music.ambience_player.playing:
		return "gameplay should start the ambience loop"
	if music.ambience_player.bus != "Ambience" and music.ambience_player.bus != "Master":
		return "ambience player should sit on the Ambience bus"
	if music.boss_player.bus != "Music" and music.boss_player.bus != "Master":
		return "boss player should sit on the Music bus"
	if absf(music.ambience_volume_db() - MusicScript.AMBIENCE_DB) > 0.05:
		return "ambience should start at the background level"
	if music.boss_player.playing:
		return "boss music should stay off before a boss appears"
	if field._sfx == null or field._sfx.voice_count() != 28:
		return "battlefield should boot the 28-voice combat pool"

	field._open_menu()
	await process_frame
	if not music.ambience_player.stream_paused:
		return "pause should hold the ambience loop"
	field._close_menu()
	await process_frame
	if music.ambience_player.stream_paused:
		return "resume should unpause the ambience loop"

	var net := root.get_node_or_null("Net")
	if net == null:
		return "Net autoload is missing"
	var previous_music: float = net.music_volume
	net.music_volume = 0.0
	net.apply_audio()
	var music_bus := AudioServer.get_bus_index("Music")
	if music_bus < 0:
		music_bus = AudioServer.get_bus_index("Master")
	if music_bus < 0 or not AudioServer.is_bus_mute(music_bus):
		net.music_volume = previous_music
		net.apply_audio()
		return "music volume 0 should mute the Music bus"
	var ambience_bus := AudioServer.get_bus_index("Ambience")
	if ambience_bus >= 0 and not AudioServer.is_bus_mute(ambience_bus):
		net.music_volume = previous_music
		net.apply_audio()
		return "music volume 0 should mute the Ambience bus"
	net.music_volume = previous_music
	net.apply_audio()

	var boss := EnemyState.new()
	boss.id = 9001
	boss.type_id = "grave_colossus"
	boss.x = 960.0
	boss.y = db.config.attack_line_y + 180.0
	boss.hp = 40.0
	boss.slot_x = boss.x
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.enemies.append(boss)
	field._sync_music()
	if not music.boss_wanted():
		return "a living Grave Colossus should cue the boss theme"
	music.tick(MusicScript.BOSS_FADE_IN * 0.5)
	if music.boss_mix() <= 0.2 or music.boss_mix() >= 0.9:
		return "boss music should still be crossfading in halfway through the fade"
	if not music.boss_player.playing:
		return "boss player should be running during the crossfade"
	music.tick(MusicScript.BOSS_FADE_IN)
	if music.boss_mix() < 0.99:
		return "boss music should finish fading in"
	if absf(music.boss_volume_db() - MusicScript.BOSS_DB) > 0.15:
		return "boss music should settle near %.1f dB, got %.2f" % [MusicScript.BOSS_DB, music.boss_volume_db()]
	if music.ambience_volume_db() > MusicScript.AMBIENCE_DUCK_DB + 0.15:
		return "ambience should duck about 6 dB under the boss theme"
	if music.ambience_volume_db() < MusicScript.AMBIENCE_DUCK_DB - 0.15:
		return "ambience duck went past the target bed"

	boss.hp = 0.0
	field.sim._remove_dead()
	field._sync_music()
	if music.boss_wanted():
		return "boss music should release after the last boss falls"
	music.tick(MusicScript.BOSS_FADE_OUT * 0.5)
	if music.boss_mix() <= 0.1 or music.boss_mix() >= 0.9:
		return "boss music should still be crossfading out halfway through the fade"
	music.tick(MusicScript.BOSS_FADE_OUT)
	if music.boss_mix() > 0.01:
		return "boss mix should reach silence after the fade out"
	if music.boss_player.playing:
		return "boss player should stop cleanly after the fade out"
	if absf(music.ambience_volume_db() - MusicScript.AMBIENCE_DB) > 0.05:
		return "ambience should restore after the boss theme leaves"
	if not music.ambience_player.playing:
		return "ambience should keep looping after the boss is gone"

	field.sim.enemies.append(boss)
	boss.hp = 40.0
	field.sim.phase = GameSimulation.Phase.COMBAT
	field._sync_music()
	music.tick(MusicScript.BOSS_FADE_IN)
	if music.boss_mix() < 0.99 or not music.boss_player.playing:
		return "boss music should return when another boss stands"
	field.sim.phase = GameSimulation.Phase.LOST
	field._sync_music()
	music.tick(MusicScript.BOSS_FADE_OUT)
	if music.boss_player.playing or music.boss_wanted():
		return "game over should fade the boss theme out"

	var before: int = music.music_player_count()
	music.setup()
	music.reset_run()
	music.start_gameplay()
	if music.music_player_count() != before:
		return "restart stacked extra music players"
	if music.boss_player.playing or music.boss_wanted() or music.boss_mix() > 0.01:
		return "restart should stop boss music"
	if not music.ambience_player.playing:
		return "restart should keep the ambience loop"
	if absf(music.ambience_volume_db() - MusicScript.AMBIENCE_DB) > 0.05:
		return "restart should restore the ambience bed"

	if field._sfx != null and field._sfx.has_method("stop_all"):
		field._sfx.stop_all()
	if music.ambience_player != null:
		music.ambience_player.stop()
		music.ambience_player.stream = null
	if music.boss_player != null:
		music.boss_player.stop()
		music.boss_player.stream = null
	music.ambience_stream = null
	music.boss_stream = null
	field.queue_free()
	await process_frame
	await process_frame
	return ""
