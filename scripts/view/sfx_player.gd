extends Node

## Priority-managed combat and UI voices. Existing play()/play_varied() callers
## keep working; new cues resolve through the same pool.

const BASE_DB := -8.0
const MIX_RATE := 44100
const GUN_VOICES := 8
const IMPACT_VOICES := 8
const RELOAD_VOICES := 4
const GENERAL_VOICES := 4
const SFX_VOICES := GUN_VOICES + IMPACT_VOICES + RELOAD_VOICES + GENERAL_VOICES
const UI_VOICES := 4
const HIT_BURST := 4
const XP_SEMITONES: Array[int] = [0, 3, 5, 7, 10, 12, 15, 17]
const XP_RESET_S := 0.65

const MIN_INTERVAL_MS := {
	"hit_body": 8,
	"hit": 8,
	"hit_flesh": 8,
	"hit_bone": 8,
	"hit_ethereal": 8,
	"hit_armor": 8,
	"hit_wet": 8,
	"hit_crit": 10,
	"xp_orb": 45,
	"xp_small": 45,
	"xp_med": 45,
	"xp_large": 45,
	"chime": 45,
	"coin": 55,
	"death_small": 60,
	"death": 60,
	"shot_smg": 40,
	"salt_snag": 90,
}

const UI_NAMES := {
	"chime": true,
	"xp_orb": true,
	"xp_small": true,
	"xp_med": true,
	"xp_large": true,
	"coin": true,
	"wave": true,
	"win": true,
	"lose": true,
	"meta_buy": true,
	"meta_unlock": true,
}

const RELOAD_NAMES := {
	"reload_click": true,
	"reload_clack": true,
	"reload": true,
	"reload_revolver": true,
	"reload_revolver_clack": true,
	"reload_shotgun": true,
	"reload_shotgun_clack": true,
	"reload_smg": true,
	"reload_crossbow": true,
	"reload_crossbow_clack": true,
	"chandelier_reload": true,
	"phonograph_reload": true,
	"toaster_reload": true,
	"dry_fire": true,
}

const IMPACT_NAMES := {
	"hit": true,
	"hit_body": true,
	"hit_flesh": true,
	"hit_bone": true,
	"hit_ethereal": true,
	"hit_armor": true,
	"hit_wet": true,
	"hit_crit": true,
	"death": true,
	"death_small": true,
	"death_heavy": true,
	"house": true,
	"rind_crack": true,
}

const GUNSHOTS := {
	"shot": true,
	"shot_rifle": true,
	"shot_smg": true,
	"shot_shotgun": true,
	"shot_revolver": true,
	"shot_blunder": true,
	"shot_crossbow": true,
	"shot_chandelier": true,
	"shot_phonograph": true,
	"shot_toaster": true,
	"zap": true,
	"tesla": true,
	"censer": true,
	"pumpkin": true,
	"organ": true,
	"organ_chord": true,
}

const VARIATIONS := {
	"shot": ["shot", "shot_2", "shot_3", "shot_4"],
	"shot_rifle": ["shot_rifle", "shot_rifle_2", "shot_rifle_3", "shot_rifle_4"],
	"shot_smg": ["shot_smg", "shot_smg_2", "shot_smg_3", "shot_smg_4"],
	"shot_shotgun": ["shot_shotgun", "shot_shotgun_2", "shot_shotgun_3", "shot_shotgun_4"],
	"shot_revolver": ["shot_revolver", "shot_revolver_2", "shot_revolver_3", "shot_revolver_4"],
	"shot_blunder": ["shot_blunder", "shot_blunder_2", "shot_blunder_3", "shot_blunder_4"],
	"shot_crossbow": ["shot_crossbow", "shot_crossbow_2", "shot_crossbow_3", "shot_crossbow_4"],
	"zap": ["zap", "zap_2", "zap_3"],
	"tesla": ["tesla", "tesla_2", "tesla_3"],
	"hit_body": ["hit_body", "hit_body_2", "hit_body_3", "hit_body_4"],
	"hit_flesh": ["hit_flesh", "hit_flesh_2", "hit_flesh_3"],
	"hit_bone": ["hit_bone", "hit_bone_2", "hit_bone_3"],
	"hit_ethereal": ["hit_ethereal", "hit_ethereal_2"],
	"hit_armor": ["hit_armor", "hit_armor_2", "hit_armor_3"],
	"hit_wet": ["hit_wet", "hit_wet_2", "hit_wet_3"],
	"hit_crit": ["hit_crit", "hit_crit_2", "hit_crit_3"],
	"reload_click": ["reload_click", "reload_click_2", "reload_click_3"],
	"reload_clack": ["reload_clack", "reload_clack_2", "reload_clack_3"],
	"reload_revolver": ["reload_revolver", "reload_revolver_2"],
	"reload_shotgun": ["reload_shotgun", "reload_shotgun_2"],
	"reload_shotgun_clack": ["reload_shotgun_clack", "reload_shotgun_clack_2", "reload_shotgun_clack_3"],
	"reload_smg": ["reload_smg", "reload_smg_2"],
}

const PRIORITY := {
	"win": 3,
	"lose": 3,
	"wave": 3,
	"meta_unlock": 3,
	"meta_buy": 2,
	"ability_flask": 3,
	"ability_salt": 3,
	"ability_spectral": 3,
	"ability_lantern": 3,
	"ability_prayer": 3,
	"ability_belfry": 3,
	"ability_briar": 3,
	"flask_shatter": 3,
	"flask_hiss": 3,
	"prayer_bell": 3,
	"prayer_stagger": 3,
	"salt_flash": 3,
	"rind_combo": 3,
	"rind_burst": 3,
	"rind_chain": 3,
	"boss_roar": 3,
	"bishop_spawn": 3,
	"bishop_shatter": 3,
	"bishop_blast": 2,
	"shot": 2,
	"shot_rifle": 2,
	"shot_shotgun": 2,
	"shot_revolver": 2,
	"shot_blunder": 2,
	"shot_crossbow": 2,
	"shot_chandelier": 2,
	"shot_phonograph": 2,
	"shot_toaster": 2,
	"zap": 2,
	"tesla": 2,
	"hit_crit": 2,
	"reload_clack": 2,
	"shriek": 2,
	"trap_snare": 2,
	"chandelier_crash": 3,
	"bargain_accept": 2,
	"bargain_payout": 2,
	"contraption_built": 2,
	"thunder": 2,
	"shot_smg": 1,
	"hit_body": 1,
	"hit": 1,
	"death": 1,
	"death_small": 1,
	"death_heavy": 1,
	"xp_orb": 1,
	"xp_small": 1,
	"xp_med": 1,
	"xp_large": 1,
	"chime": 1,
	"coin": 1,
	"reload_click": 1,
	"censer": 1,
	"pumpkin": 1,
	"organ": 1,
	"organ_chord": 1,
	"chandelier_splat": 1,
	"chandelier_reload": 1,
	"phonograph_ping": 1,
	"phonograph_reload": 1,
	"toaster_ding": 1,
	"toaster_reload": 1,
	"house": 1,
	"rind_crack": 1,
	"gourd_burst": 1,
	"gourd_carved": 2,
	"trap_place": 0,
	"salt_snag": 1,
	"greenhouse_grow": 1,
	"moon_mirror": 0,
}

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _sfx_voices: Array[AudioStreamPlayer] = []
var _gun_voices: Array[AudioStreamPlayer] = []
var _impact_voices: Array[AudioStreamPlayer] = []
var _reload_voices: Array[AudioStreamPlayer] = []
var _general_voices: Array[AudioStreamPlayer] = []
var _ui_voices: Array[AudioStreamPlayer] = []
var _voice_priority: Dictionary = {}
var _voice_started: Dictionary = {}
var _voice_name: Dictionary = {}
var _fuse: AudioStreamPlayer
var _harmonics: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _burst_count: Dictionary = {}
var _rr_index: Dictionary = {}
var _rr_last: Dictionary = {}
var _xp_combo := 0
var _xp_last_ms := -100000
var _clock_ms := -1
var last_played := ""
var last_base := ""
var last_bus := ""
var last_pitch := 1.0
var last_priority := 1
var last_stolen := false
var play_count := 0
var drop_count := 0


func setup() -> void:
	AudioBuses.ensure_layout()
	var names := [
		"shot", "shot_2", "shot_3", "shot_4",
		"shot_rifle", "shot_rifle_2", "shot_rifle_3", "shot_rifle_4",
		"shot_smg", "shot_smg_2", "shot_smg_3", "shot_smg_4",
		"shot_shotgun", "shot_shotgun_2", "shot_shotgun_3", "shot_shotgun_4",
		"shot_revolver", "shot_revolver_2", "shot_revolver_3", "shot_revolver_4",
		"shot_blunder", "shot_blunder_2", "shot_blunder_3", "shot_blunder_4",
		"shot_crossbow", "shot_crossbow_2", "shot_crossbow_3", "shot_crossbow_4",
		"zap", "zap_2", "zap_3", "tesla", "tesla_2", "tesla_3",
		"thunder", "censer", "pumpkin", "organ", "organ_chord", "coin",
		"reload_click", "reload_click_2", "reload_click_3",
		"reload_clack", "reload_clack_2", "reload_clack_3", "reload",
		"reload_revolver", "reload_revolver_2", "reload_revolver_clack",
		"reload_shotgun", "reload_shotgun_2", "reload_shotgun_clack", "reload_shotgun_clack_2", "reload_shotgun_clack_3",
		"reload_smg", "reload_smg_2", "reload_crossbow", "reload_crossbow_clack", "dry_fire",
		"shot_chandelier", "chandelier_splat", "chandelier_reload",
		"shot_phonograph", "phonograph_ping", "phonograph_reload",
		"shot_toaster", "toaster_ding", "toaster_reload",
		"chime", "hit", "hit_body", "hit_body_2", "hit_body_3", "hit_body_4",
		"hit_flesh", "hit_flesh_2", "hit_flesh_3",
		"hit_bone", "hit_bone_2", "hit_bone_3",
		"hit_ethereal", "hit_ethereal_2",
		"hit_armor", "hit_armor_2", "hit_armor_3",
		"hit_wet", "hit_wet_2", "hit_wet_3",
		"hit_crit", "hit_crit_2", "hit_crit_3",
		"death", "death_small", "death_heavy", "house", "wave", "win", "lose",
		"ability_flask", "ability_salt", "ability_spectral", "ability_lantern", "ability_prayer",
		"xp_orb", "xp_small", "xp_med", "xp_large",
		"rind_crack", "rind_burst", "rind_combo", "rind_chain",
		"bishop_spawn", "bishop_blast", "bishop_shatter",
		"shriek", "trap_place", "trap_snare", "gourd_burst", "gourd_carved",
		"flask_shatter", "flask_hiss", "prayer_bell", "prayer_stagger", "salt_snag", "salt_flash",
		"chandelier_crash", "greenhouse_grow", "moon_mirror", "contraption_built",
		"bargain_accept", "bargain_payout",
		"meta_buy", "meta_unlock",
	]
	for stream_name in names:
		_load_stream(stream_name)
	_alias("hit", "hit_body")
	_alias("death", "death_small")
	_alias("chime", "xp_small")
	_alias("xp_orb", "xp_small")
	_alias("tesla", "zap")
	_alias("hit_flesh", "hit_body")
	_alias("hit_bone", "hit_body")
	_alias("hit_ethereal", "hit_body")
	_alias("hit_armor", "hit_body")
	_alias("hit_wet", "hit_body")
	if not _streams.has("ability_prayer"):
		if _streams.has("prayer_bell"):
			_streams["ability_prayer"] = _streams["prayer_bell"]
		elif _streams.has("chime"):
			_streams["ability_prayer"] = _streams["chime"]
		elif _streams.has("ability_lantern"):
			_streams["ability_prayer"] = _streams["ability_lantern"]
	_ensure_fallback("rind_crack", _crack_stream)
	_ensure_fallback("rind_burst", func() -> AudioStreamWAV: return _burst_stream(false))
	_ensure_fallback("rind_combo", func() -> AudioStreamWAV: return _burst_stream(true))
	_ensure_fallback("rind_chain", _chain_stream)
	# Keep the looping fuse procedural so headless tests can free the player
	# without leaving an imported looping WAV playback behind.
	_streams["rind_fuse"] = _fuse_stream()
	_ensure_fallback("shriek", _synth_shriek)
	_ensure_fallback("trap_place", _trap_place_stream)
	_ensure_fallback("trap_snare", _trap_snare_stream)
	_ensure_fallback("gourd_burst", func() -> AudioStreamWAV: return _burst_stream(false))
	_ensure_fallback("gourd_carved", func() -> AudioStreamWAV: return _burst_stream(true))
	_ensure_fallback("flask_shatter", _synth_flask_shatter)
	_ensure_fallback("flask_hiss", _synth_flask_hiss)
	_ensure_fallback("prayer_bell", _synth_prayer_bell)
	_ensure_fallback("prayer_stagger", _synth_prayer_stagger)
	_ensure_fallback("salt_snag", _synth_salt_snag)
	_ensure_fallback("salt_flash", _synth_salt_flash)
	_ensure_fallback("chandelier_crash", _chandelier_stream)
	_ensure_fallback("greenhouse_grow", _greenhouse_stream)
	_ensure_fallback("moon_mirror", _moon_mirror_stream)
	_ensure_fallback("contraption_built", _contraption_built_stream)
	_ensure_fallback("bargain_accept", _bargain_accept_stream)
	_ensure_fallback("bargain_payout", _bargain_payout_stream)
	_alias("ability_belfry", "prayer_bell")
	_alias("ability_briar", "salt_snag")
	if not _streams.has("ability_belfry"):
		_streams["ability_belfry"] = _synth_prayer_bell()
	if not _streams.has("ability_briar"):
		_streams["ability_briar"] = _synth_salt_snag()
	if _streams.has("rind_fuse") and _streams["rind_fuse"] is AudioStreamWAV:
		var fuse_wav := (_streams["rind_fuse"] as AudioStreamWAV).duplicate() as AudioStreamWAV
		fuse_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		fuse_wav.loop_begin = 0
		fuse_wav.loop_end = int(fuse_wav.data.size() / 2.0)
		_streams["rind_fuse"] = fuse_wav
	if _voices.is_empty():
		for i in GUN_VOICES:
			_gun_voices.append(_make_voice("Gun_%d" % i, AudioBuses.safe_bus(AudioBuses.GUNS)))
		for i in IMPACT_VOICES:
			_impact_voices.append(_make_voice("Impact_%d" % i, AudioBuses.safe_bus(AudioBuses.IMPACTS)))
		for i in RELOAD_VOICES:
			_reload_voices.append(_make_voice("Reload_%d" % i, AudioBuses.safe_bus(AudioBuses.RELOADS)))
		for i in GENERAL_VOICES:
			_general_voices.append(_make_voice("SFX_%d" % i, AudioBuses.safe_bus(AudioBuses.SFX)))
		_sfx_voices.append_array(_gun_voices)
		_sfx_voices.append_array(_impact_voices)
		_sfx_voices.append_array(_reload_voices)
		_sfx_voices.append_array(_general_voices)
		for i in UI_VOICES:
			_ui_voices.append(_make_voice("UI_%d" % i, AudioBuses.safe_bus(AudioBuses.UI)))
		_voices.append_array(_sfx_voices)
		_voices.append_array(_ui_voices)
	if _fuse == null:
		_fuse = AudioStreamPlayer.new()
		_fuse.name = "Fuse"
		_fuse.bus = AudioBuses.safe_bus(AudioBuses.SFX)
		_fuse.volume_db = BASE_DB - 2.0
		_fuse.stream = _streams.get("rind_fuse")
		add_child(_fuse)


func has_stream(stream_name: String) -> bool:
	return _streams.has(stream_name) and _streams[stream_name] != null


func voice_count() -> int:
	return _voices.size()


func sfx_voice_count() -> int:
	return _sfx_voices.size()


func ui_voice_count() -> int:
	return _ui_voices.size()


func gun_voice_count() -> int:
	return _gun_voices.size()


func impact_voice_count() -> int:
	return _impact_voices.size()


func reload_voice_count() -> int:
	return _reload_voices.size()


func general_voice_count() -> int:
	return _general_voices.size()


func playing_count() -> int:
	var count := 0
	for voice in _voices:
		if voice.playing:
			count += 1
	return count


func xp_combo_index() -> int:
	return _xp_combo


func debug_set_time_ms(now_ms: int) -> void:
	_clock_ms = now_ms


func debug_advance_ms(delta_ms: int) -> void:
	_clock_ms = _now_ms() + delta_ms


func play(sound_name: String, pitch: float = 1.0, volume_db: float = BASE_DB) -> bool:
	return _play_resolved(sound_name, pitch, volume_db, false)


func play_varied(sound_name: String, pitch: float = 1.0) -> bool:
	if GUNSHOTS.has(sound_name) or sound_name == "tesla":
		return _play_resolved(sound_name, pitch, BASE_DB, true)
	return play(sound_name, pitch * randf_range(0.92, 1.08), BASE_DB + randf_range(-1.6, 1.2))


func play_hit(crit: bool, type_id: String = "") -> bool:
	var primary := hit_cue(type_id)
	var played := play_varied(primary)
	if _armor_layer(type_id) and primary != "hit_armor":
		play_varied("hit_armor")
	if type_id == "rindwalker" and primary != "hit_wet":
		play_varied("hit_wet")
	if crit:
		play_varied("hit_crit")
	return played


func hit_cue(type_id: String) -> String:
	match type_id:
		"fast_skeleton", "coffin_bearer":
			return "hit_bone" if has_stream("hit_bone") else "hit_body"
		"banshee":
			return "hit_ethereal" if has_stream("hit_ethereal") else "hit_body"
		"rindwalker":
			return "hit_wet" if has_stream("hit_wet") else "hit_body"
		"regular_zombie", "heavy_zombie", "ghoul", "crawler", "troll":
			return "hit_flesh" if has_stream("hit_flesh") else "hit_body"
		_:
			return "hit_body"


func play_reload_click(weapon_id: String = "") -> bool:
	return play_varied(_reload_click_cue(weapon_id))


func play_reload_clack(weapon_id: String = "") -> bool:
	return play_varied(_reload_clack_cue(weapon_id))


func _reload_click_cue(weapon_id: String) -> String:
	match weapon_id:
		"revolver":
			return "reload_revolver" if has_stream("reload_revolver") else "reload_click"
		"shotgun", "blunderbuss":
			return "reload_shotgun" if has_stream("reload_shotgun") else "reload_click"
		"smg":
			return "reload_smg" if has_stream("reload_smg") else "reload_click"
		"crossbow":
			return "reload_crossbow" if has_stream("reload_crossbow") else "reload_click"
		"chandelier":
			return "chandelier_reload" if has_stream("chandelier_reload") else "reload_click"
		"phonograph":
			return "phonograph_reload" if has_stream("phonograph_reload") else "reload_click"
		"toaster":
			return "toaster_reload" if has_stream("toaster_reload") else "reload_click"
		_:
			return "reload_click"


func _reload_clack_cue(weapon_id: String) -> String:
	match weapon_id:
		"revolver":
			return "reload_revolver_clack" if has_stream("reload_revolver_clack") else "reload_clack"
		"shotgun", "blunderbuss":
			return "reload_shotgun_clack" if has_stream("reload_shotgun_clack") else "reload_clack"
		"crossbow":
			return "reload_crossbow_clack" if has_stream("reload_crossbow_clack") else "reload_clack"
		_:
			return "reload_clack"


func _armor_layer(type_id: String) -> bool:
	return type_id in ["heavy_zombie", "grave_brute", "grave_colossus", "coffin_bearer", "troll", "choirless_bishop"]


func variation_count(sound_name: String) -> int:
	var names: Array = VARIATIONS.get(sound_name, [])
	var count := 0
	for item in names:
		if has_stream(str(item)):
			count += 1
	return count


func play_death(type_id: String) -> bool:
	return play_varied(death_cue(type_id))


func play_xp(amount: float = 0.0, tier: String = "") -> bool:
	return play(xp_cue(amount, tier), 1.0, BASE_DB)


func death_cue(type_id: String) -> String:
	match type_id:
		"heavy_zombie", "grave_brute", "troll", "coffin_bearer", "grave_colossus", "choirless_bishop":
			return "bishop_shatter" if type_id == "choirless_bishop" and has_stream("bishop_shatter") else ("death_heavy" if has_stream("death_heavy") else "death")
		"rindwalker":
			return "death_heavy" if has_stream("death_heavy") else "death"
		_:
			return "death_small" if has_stream("death_small") else "death"


func xp_cue(amount: float, tier: String = "") -> String:
	match tier:
		"large":
			if has_stream("xp_large"):
				return "xp_large"
		"medium", "med":
			if has_stream("xp_med"):
				return "xp_med"
		"small":
			if has_stream("xp_small"):
				return "xp_small"
	if amount >= 24.0 and has_stream("xp_large"):
		return "xp_large"
	if amount >= 12.0 and has_stream("xp_med"):
		return "xp_med"
	if has_stream("xp_small"):
		return "xp_small"
	return "chime"


func duck_stinger(hold: float = 0.55, amount_db: float = AudioBuses.DUCK_DB) -> void:
	AudioBuses.duck_stinger(hold, amount_db)


func start_fuse(pitch: float = 0.82) -> void:
	if _fuse == null:
		return
	if _fuse.stream == null:
		_fuse.stream = _streams.get("rind_fuse")
	_fuse.pitch_scale = pitch
	if not _fuse.playing:
		_fuse.play()


func set_fuse_pitch(pitch: float) -> void:
	if _fuse == null:
		return
	if _fuse.stream == null:
		_fuse.stream = _streams.get("rind_fuse")
	_fuse.pitch_scale = clampf(pitch, 0.7, 1.9)
	if not _fuse.playing:
		_fuse.play()


func stop_fuse() -> void:
	if _fuse == null:
		return
	if _fuse.playing:
		_fuse.stop()
	_fuse.stream = null


func fuse_playing() -> bool:
	return _fuse != null and _fuse.playing


func stop_all() -> void:
	for voice in _voices:
		if voice.playing:
			voice.stop()
		voice.stream = null
	stop_fuse()
	if _fuse != null:
		_fuse.stream = null
	_streams.clear()
	_harmonics.clear()
	AudioBuses.restore_now()


func _process(delta: float) -> void:
	AudioBuses.tick_duck(delta)


func _exit_tree() -> void:
	stop_all()


func play_harmonic(pitch: float = 1.0, volume_db: float = -16.0) -> void:
	var key := snappedf(clampf(pitch, 0.7, 1.7), 0.02)
	if not _harmonics.has(key):
		_harmonics[key] = _make_harmonic(key)
	var stream: AudioStream = _harmonics[key]
	if stream == null:
		return
	_start_voice(stream, "harmonic", 1.0, volume_db, 1, "sfx")


func _play_resolved(sound_name: String, pitch: float, volume_db: float, gun_jitter: bool) -> bool:
	var resolved := _resolve_name(sound_name)
	if not _streams.has(resolved) or _streams[resolved] == null:
		return false
	if _blocked_by_cooldown(resolved) or (sound_name != resolved and _blocked_by_cooldown(sound_name)):
		drop_count += 1
		return false
	var varied := _pick_variation(resolved)
	if not _streams.has(varied) or _streams[varied] == null:
		varied = resolved
	var use_pitch := pitch
	var use_db := volume_db
	if _is_xp(resolved):
		use_pitch = _next_xp_pitch()
	elif gun_jitter or GUNSHOTS.has(resolved):
		use_pitch = pitch * randf_range(0.96, 1.04)
		use_db = volume_db + randf_range(-1.5, 1.5)
	elif VARIATIONS.has(resolved):
		use_pitch = pitch * randf_range(0.97, 1.03)
		use_db = volume_db + randf_range(-1.2, 1.0)
	var priority := int(PRIORITY.get(resolved, PRIORITY.get(sound_name, 1)))
	var pool_name := _pool_name(resolved, sound_name)
	var started := _start_voice(_streams[varied], varied, use_pitch, use_db, priority, pool_name)
	if started:
		_last_play_ms[resolved] = _now_ms()
		if resolved != sound_name:
			_last_play_ms[sound_name] = _now_ms()
		last_played = varied
		last_base = resolved
		last_pitch = use_pitch
		last_priority = priority
		play_count += 1
	else:
		drop_count += 1
	return started


func _resolve_name(sound_name: String) -> String:
	if _streams.has(sound_name) and _streams[sound_name] != null:
		return sound_name
	match sound_name:
		"hit":
			return "hit_body" if has_stream("hit_body") else sound_name
		"death":
			return "death_small" if has_stream("death_small") else sound_name
		"chime", "xp_orb":
			return "xp_small" if has_stream("xp_small") else "chime"
		"tesla":
			return "tesla" if has_stream("tesla") else ("zap" if has_stream("zap") else sound_name)
		_:
			return sound_name


func _is_xp(sound_name: String) -> bool:
	return sound_name in ["chime", "xp_orb", "xp_small", "xp_med", "xp_large"]


func _blocked_by_cooldown(sound_name: String) -> bool:
	if not MIN_INTERVAL_MS.has(sound_name):
		return false
	if not _last_play_ms.has(sound_name):
		_burst_count[sound_name] = 1
		return false
	var delta := _now_ms() - int(_last_play_ms[sound_name])
	if delta >= int(MIN_INTERVAL_MS[sound_name]):
		_burst_count[sound_name] = 1
		return false
	if _is_impact_cue(sound_name) and delta <= 0:
		var burst := int(_burst_count.get(sound_name, 1))
		if burst < HIT_BURST:
			_burst_count[sound_name] = burst + 1
			return false
	return true


func _is_impact_cue(sound_name: String) -> bool:
	return IMPACT_NAMES.has(sound_name) or sound_name.begins_with("hit")


func _pick_variation(base: String) -> String:
	if not VARIATIONS.has(base):
		return base
	var options: Array = []
	for item in VARIATIONS[base]:
		if has_stream(str(item)):
			options.append(str(item))
	if options.is_empty():
		return base
	var idx := int(_rr_index.get(base, 0))
	var pick := str(options[idx % options.size()])
	var last := str(_rr_last.get(base, ""))
	if pick == last and options.size() > 1:
		idx += 1
		pick = str(options[idx % options.size()])
	_rr_index[base] = idx + 1
	_rr_last[base] = pick
	return pick


func _pool_name(resolved: String, sound_name: String) -> String:
	if UI_NAMES.has(resolved) or UI_NAMES.has(sound_name):
		return "ui"
	if RELOAD_NAMES.has(resolved) or RELOAD_NAMES.has(sound_name) or resolved.begins_with("reload"):
		return "reload"
	if IMPACT_NAMES.has(resolved) or IMPACT_NAMES.has(sound_name) or resolved.begins_with("hit") or resolved.begins_with("death"):
		return "impact"
	if GUNSHOTS.has(resolved) or GUNSHOTS.has(sound_name) or resolved.begins_with("shot") or resolved.begins_with("zap") or resolved.begins_with("tesla"):
		return "gun"
	return "sfx"


func _next_xp_pitch() -> float:
	var now := _now_ms()
	if now - _xp_last_ms >= int(XP_RESET_S * 1000.0):
		_xp_combo = 0
	var idx := clampi(_xp_combo, 0, XP_SEMITONES.size() - 1)
	var pitch := pow(2.0, float(XP_SEMITONES[idx]) / 12.0)
	_xp_combo = mini(_xp_combo + 1, XP_SEMITONES.size() - 1)
	_xp_last_ms = now
	return pitch


func _start_voice(stream: AudioStream, sound_name: String, pitch: float, volume_db: float, priority: int, pool_name: String) -> bool:
	var pool: Array[AudioStreamPlayer] = _pool_voices(pool_name)
	if pool.is_empty():
		pool = _voices
	var voice := _pick_voice(pool, priority)
	if voice == null:
		last_stolen = false
		return false
	voice.stream = stream
	voice.pitch_scale = pitch
	voice.volume_db = volume_db
	voice.play()
	_voice_priority[voice] = priority
	_voice_started[voice] = _now_ms()
	_voice_name[voice] = sound_name
	last_bus = voice.bus
	return true


func _pool_voices(pool_name: String) -> Array[AudioStreamPlayer]:
	if pool_name == "ui":
		return _ui_voices
	if pool_name == "gun":
		return _gun_voices
	if pool_name == "impact":
		return _impact_voices
	if pool_name == "reload":
		return _reload_voices
	if pool_name == "sfx":
		return _general_voices
	return _sfx_voices


func _pick_voice(pool: Array[AudioStreamPlayer], priority: int) -> AudioStreamPlayer:
	last_stolen = false
	for candidate in pool:
		if not candidate.playing:
			return candidate
	var best: AudioStreamPlayer = null
	var best_priority := 99
	var best_started := 1 << 30
	for candidate in pool:
		var cand_priority := int(_voice_priority.get(candidate, 1))
		if cand_priority > priority:
			continue
		if priority < 3 and cand_priority >= 3:
			continue
		var started := int(_voice_started.get(candidate, 0))
		if best == null or cand_priority < best_priority or (cand_priority == best_priority and started < best_started):
			best = candidate
			best_priority = cand_priority
			best_started = started
	if best != null:
		last_stolen = true
		best.stop()
	return best


func _make_voice(voice_name: String, bus_name: String) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.name = voice_name
	voice.bus = bus_name
	voice.volume_db = BASE_DB
	add_child(voice)
	_voice_priority[voice] = 0
	_voice_started[voice] = 0
	_voice_name[voice] = ""
	return voice


func _load_stream(stream_name: String) -> void:
	var path := "res://assets/audio/%s.wav" % stream_name
	if ResourceLoader.exists(path):
		_streams[stream_name] = load(path)
		return
	if FileAccess.file_exists(path):
		var disk := ProjectSettings.globalize_path(path)
		if disk != "" and FileAccess.file_exists(disk):
			var wav := AudioStreamWAV.load_from_file(disk)
			if wav != null:
				_streams[stream_name] = wav


func _alias(from_name: String, to_name: String) -> void:
	if has_stream(from_name):
		return
	if has_stream(to_name):
		_streams[from_name] = _streams[to_name]


func _ensure_fallback(stream_name: String, maker: Callable) -> void:
	if has_stream(stream_name):
		return
	_streams[stream_name] = maker.call()


func _now_ms() -> int:
	if _clock_ms >= 0:
		return _clock_ms
	return Time.get_ticks_msec()


func _crack_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.16)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 28.0)
		var click := sin(TAU * 1860.0 * t) * exp(-t * 70.0)
		var wood := sin(TAU * 240.0 * t) * exp(-t * 18.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 34.0)
		samples[i] = clampf(click * 0.72 + wood * 0.38 + grit * 0.55, -1.0, 1.0) * env
	return _wav(samples, false)


func _burst_stream(combo: bool) -> AudioStreamWAV:
	var n := int(MIX_RATE * (0.42 if combo else 0.34))
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 if combo else 29
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * (7.5 if combo else 9.0))
		var boom := sin(TAU * (78.0 if combo else 64.0) * t) * exp(-t * 8.0)
		var body := sin(TAU * (210.0 if combo else 150.0) * t) * exp(-t * 12.0)
		var spark := sin(TAU * (1480.0 if combo else 920.0) * t) * exp(-t * 22.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 14.0)
		var mix := boom * 0.7 + body * 0.35 + spark * (0.42 if combo else 0.22) + grit * 0.4
		if combo:
			mix += sin(TAU * 1760.0 * t) * exp(-t * 16.0) * 0.28
		samples[i] = clampf(mix, -1.0, 1.0) * env
	return _wav(samples, false)


func _chain_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 11.0)
		var rise := 420.0 + t * 1800.0
		var tone := sin(TAU * rise * t) * exp(-t * 9.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 18.0)
		samples[i] = clampf(tone * 0.62 + grit * 0.38, -1.0, 1.0) * env
	return _wav(samples, false)


func _fuse_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.55)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var hiss := 0.0
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var noise := rng.randf() * 2.0 - 1.0
		hiss = hiss * 0.72 + noise * 0.28
		var crackle := 0.0
		if rng.randf() > 0.965:
			crackle = (rng.randf() * 2.0 - 1.0) * 0.85
		var tone := sin(TAU * 190.0 * t) * 0.08
		samples[i] = clampf(hiss * 0.42 + crackle + tone, -1.0, 1.0)
	var fade := int(MIX_RATE * 0.02)
	for i in fade:
		var w := float(i) / float(fade)
		samples[i] *= w
		samples[n - 1 - i] *= w
	return _wav(samples, true)


func _trap_place_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.14)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 22.0)
		var thud := sin(TAU * 140.0 * t) * exp(-t * 16.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 28.0)
		samples[i] = clampf(thud * 0.7 + grit * 0.35, -1.0, 1.0) * env
	return _wav(samples, false)


func _chandelier_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.42)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 7.5)
		var brass := sin(TAU * 196.0 * t) * exp(-t * 6.0)
		var glass := sin(TAU * 1240.0 * t) * exp(-t * 18.0)
		var crash := (rng.randf() * 2.0 - 1.0) * exp(-t * 11.0)
		samples[i] = clampf(brass * 0.55 + glass * 0.28 + crash * 0.42, -1.0, 1.0) * env
	return _wav(samples, false)


func _greenhouse_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.22)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 10.0)
		var sprout := sin(TAU * 392.0 * t) * exp(-t * 9.0)
		var leaf := sin(TAU * 587.0 * t) * exp(-t * 14.0)
		samples[i] = clampf(sprout * 0.55 + leaf * 0.32, -1.0, 1.0) * env
	return _wav(samples, false)


func _moon_mirror_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := sin(clampf(t / 0.28, 0.0, 1.0) * PI)
		var moon := sin(TAU * 740.0 * t) * 0.42
		var air := sin(TAU * 1110.0 * t) * 0.18
		samples[i] = clampf((moon + air) * env, -1.0, 1.0)
	return _wav(samples, false)


func _contraption_built_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.36)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 6.5)
		var low := sin(TAU * 164.0 * t) * exp(-t * 5.0)
		var high := sin(TAU * 492.0 * t) * exp(-t * 10.0)
		samples[i] = clampf(low * 0.5 + high * 0.38, -1.0, 1.0) * env
	return _wav(samples, false)


func _bargain_accept_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.34)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 7.0)
		var low := sin(TAU * 146.0 * t) * exp(-t * 5.5)
		var sting := sin(TAU * 311.0 * t) * exp(-t * 9.0)
		samples[i] = clampf(low * 0.58 + sting * 0.34, -1.0, 1.0) * env
	return _wav(samples, false)


func _bargain_payout_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.32)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 8.0)
		var coin := sin(TAU * 880.0 * t) * exp(-t * 12.0)
		var fifth := sin(TAU * 1320.0 * t) * exp(-t * 14.0)
		samples[i] = clampf(coin * 0.5 + fifth * 0.28, -1.0, 1.0) * env
	return _wav(samples, false)


func _trap_snare_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.18)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 18.0)
		var snap := sin(TAU * 620.0 * t) * exp(-t * 30.0)
		var iron := sin(TAU * 210.0 * t) * exp(-t * 12.0)
		samples[i] = clampf(snap * 0.55 + iron * 0.5, -1.0, 1.0) * env
	return _wav(samples, false)


func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var s := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _make_harmonic(pitch: float) -> AudioStreamWAV:
	var rate := MIX_RATE
	var seconds := 0.09
	var frames := int(float(rate) * seconds)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var freq := 740.0 * pitch
	for i in frames:
		var t := float(i) / float(rate)
		var env := (1.0 - t / seconds)
		env *= env
		var sample := sin(TAU * freq * t) * 0.42
		sample += sin(TAU * freq * 2.0 * t) * 0.22
		sample += sin(TAU * freq * 3.01 * t) * 0.08
		var clipped := int(clampf(sample * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = clipped & 0xFF
		data[i * 2 + 1] = (clipped >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream


func _synth_flask_shatter() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 16.0)
		var ceramic := sin(TAU * 2140.0 * t) * exp(-t * 42.0)
		var glass := sin(TAU * 3280.0 * t) * exp(-t * 55.0)
		var body := sin(TAU * 420.0 * t) * exp(-t * 18.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 22.0)
		samples[i] = clampf(ceramic * 0.55 + glass * 0.38 + body * 0.28 + grit * 0.42, -1.0, 1.0) * env
	return _wav(samples, false)


func _synth_flask_hiss() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.46)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 104
	var hiss := 0.0
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var noise := rng.randf() * 2.0 - 1.0
		hiss = hiss * 0.68 + noise * 0.32
		var env := sin(clampf(t / 0.46, 0.0, 1.0) * PI)
		var steam := hiss * 0.55
		var holy := sin(TAU * 980.0 * t) * 0.08 * exp(-t * 4.0)
		samples[i] = clampf((steam + holy) * env, -1.0, 1.0)
	return _wav(samples, false)


func _synth_prayer_bell() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.72)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 3.4)
		var bell := sin(TAU * 392.0 * t) * 0.42
		bell += sin(TAU * 784.0 * t) * 0.22
		bell += sin(TAU * 1176.0 * t) * 0.12
		var choir := sin(TAU * 261.6 * t) * 0.16 + sin(TAU * 329.6 * t) * 0.14 + sin(TAU * 392.0 * t) * 0.12
		choir *= clampf(t / 0.08, 0.0, 1.0)
		samples[i] = clampf((bell + choir) * env, -1.0, 1.0)
	return _wav(samples, false)


func _synth_prayer_stagger() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.32)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 9.0)
		var thud := sin(TAU * 92.0 * t) * exp(-t * 10.0)
		var gold := sin(TAU * 660.0 * t) * exp(-t * 14.0)
		samples[i] = clampf(thud * 0.55 + gold * 0.38, -1.0, 1.0) * env
	return _wav(samples, false)


func _synth_salt_snag() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.22)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 63
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 18.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 16.0)
		var tick := sin(TAU * 1480.0 * t) * exp(-t * 36.0)
		samples[i] = clampf(grit * 0.5 + tick * 0.42, -1.0, 1.0) * env
	return _wav(samples, false)


func _synth_salt_flash() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.36)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 8.5)
		var crack := sin(TAU * 1860.0 * t) * exp(-t * 28.0)
		var boom := sin(TAU * 110.0 * t) * exp(-t * 9.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 14.0)
		samples[i] = clampf(crack * 0.48 + boom * 0.4 + grit * 0.36, -1.0, 1.0) * env
	return _wav(samples, false)


func _synth_shriek() -> AudioStreamWAV:
	var rate := MIX_RATE
	var seconds := 0.48
	var frames := int(float(rate) * seconds)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in frames:
		var t := float(i) / float(rate)
		var u := t / seconds
		var env := sin(clampf(u, 0.0, 1.0) * PI)
		env *= env
		var freq := lerpf(740.0, 1680.0, u * u)
		var vibrato := sin(t * 38.0) * 28.0
		var tone := sin(TAU * (freq + vibrato) * t)
		var over := sin(TAU * (freq * 1.97) * t) * 0.35
		var noise := rng.randf_range(-1.0, 1.0) * 0.18
		var sample := clampf((tone + over + noise) * env * 0.72, -1.0, 1.0)
		var packed := int(sample * 32767.0)
		data[i * 2] = packed & 0xFF
		data[i * 2 + 1] = (packed >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream
