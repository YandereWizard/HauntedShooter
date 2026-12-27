extends Node
class_name ComicAdaptiveScore

## Adaptive comic-rock transport. Five looping beds crossfade from wave
## intensity, with explicit menu / shop / boss overrides.

signal state_changed(state_id: String)
signal intensity_changed(intensity: float)
signal mix_changed
signal sfx_played(sfx_id: String)

const SynthScript := preload("res://scripts/comic_audio/comic_music_synth.gd")
const SfxScript := preload("res://scripts/comic_audio/comic_sfx_bank.gd")
const StoreScript := preload("res://scripts/comic_audio/comic_volume_store.gd")

const CROSSFADE := 0.65
const SILENT_DB := -80.0
const MUSIC_DB := -6.0
const SFX_DB := -4.0
const SFX_VOICES := 6

var settings_path := StoreScript.DEFAULT_PATH
var synth: ComicMusicSynth
var sfx_bank: ComicSfxBank
var store: ComicVolumeStore

var _state := "main_menu"
var _intensity := 0.0
var _weights: Dictionary = {}
var _targets: Dictionary = {}
var _players: Dictionary = {}
var _sfx_voices: Array[AudioStreamPlayer] = []
var _sfx_cursor := 0
var _wanted_playing := false
var _clock := 0.0
var _sfx_punch := 0.0
var last_sfx := ""
var sfx_play_count := 0


func _ready() -> void:
	_ensure()
	load_settings()
	play()


func _process(delta: float) -> void:
	tick(delta)


func _exit_tree() -> void:
	halt()


func _ensure() -> void:
	if synth == null:
		synth = SynthScript.new()
	if sfx_bank == null:
		sfx_bank = SfxScript.new()
	if store == null:
		store = StoreScript.new()
		store.store_path = settings_path
	if _weights.is_empty():
		for state_id in SynthScript.STATE_IDS:
			_weights[state_id] = 0.0
			_targets[state_id] = 0.0
		_targets[_state] = 1.0
		_weights[_state] = 1.0
	if _players.is_empty():
		for state_id in SynthScript.STATE_IDS:
			_players[state_id] = _make_player("Music_%s" % state_id, _music_bus())
	if _sfx_voices.is_empty():
		for i in SFX_VOICES:
			_sfx_voices.append(_make_player("Sfx_%d" % i, _sfx_bus()))


func _make_player(player_name: String, bus_name: String) -> AudioStreamPlayer:
	var existing := get_node_or_null(player_name)
	var player: AudioStreamPlayer
	if existing is AudioStreamPlayer:
		player = existing
	else:
		player = AudioStreamPlayer.new()
		player.name = player_name
		add_child(player)
	player.bus = bus_name
	player.volume_db = SILENT_DB
	return player


func _music_bus() -> String:
	if AudioServer.get_bus_index("Music") >= 0:
		return "Music"
	return "Master"


func _sfx_bus() -> String:
	if AudioServer.get_bus_index("SFX") >= 0:
		return "SFX"
	return "Master"


func play() -> void:
	_ensure()
	_wanted_playing = true
	_refresh_targets()
	_ensure_streams()
	_apply_volumes()


func halt() -> void:
	_wanted_playing = false
	for state_id in _players.keys():
		var player: AudioStreamPlayer = _players[state_id]
		if player != null:
			player.stop()
			player.stream = null
			player.volume_db = SILENT_DB
	for voice in _sfx_voices:
		if voice != null:
			voice.stop()
			voice.stream = null
	if synth != null:
		synth.clear_cache()
	if sfx_bank != null:
		sfx_bank.clear_cache()


func set_state(state_id: Variant) -> void:
	_ensure()
	var resolved := synth.resolve_state_id(state_id)
	if resolved == "":
		return
	var changed := resolved != _state
	_state = resolved
	_refresh_targets()
	if _wanted_playing:
		_ensure_streams()
	if changed:
		state_changed.emit(_state)
	mix_changed.emit()


func set_wave_intensity(value: float) -> void:
	_ensure()
	var next := clampf(value, 0.0, 1.0)
	if is_equal_approx(next, _intensity) and _state in ["early_wave", "high_intensity"]:
		_intensity = next
		_refresh_targets()
		return
	_intensity = next
	## Combat intensity drives the early/high beds unless a scene override is up.
	if _state in ["early_wave", "high_intensity", "combat"]:
		_state = "high_intensity" if _intensity >= 0.72 else "early_wave"
	_refresh_targets()
	if _wanted_playing:
		_ensure_streams()
	intensity_changed.emit(_intensity)
	mix_changed.emit()


func apply_match_context(menu: bool, shop: bool, boss: bool, blood_moon: bool, wave_intensity: float) -> void:
	_ensure()
	_intensity = clampf(wave_intensity, 0.0, 1.0)
	if blood_moon:
		_intensity = maxf(_intensity, 0.82)
	if menu:
		set_state("main_menu")
	elif shop:
		set_state("shop")
	elif boss:
		set_state("boss_fight")
	elif blood_moon or _intensity >= 0.72:
		set_state("high_intensity")
	else:
		set_state("early_wave")
	intensity_changed.emit(_intensity)


func current_state() -> String:
	return _state


func current_title() -> String:
	_ensure()
	return synth.state_title(_dominant_state())


func wave_intensity() -> float:
	return _intensity


func current_bpm() -> float:
	_ensure()
	return synth.state_bpm(_dominant_state())


func weight_of(state_id: String) -> float:
	_ensure()
	return float(_weights.get(state_id, 0.0))


func target_of(state_id: String) -> float:
	_ensure()
	return float(_targets.get(state_id, 0.0))


func combat_weights(intensity: float) -> Dictionary:
	var x := clampf(intensity, 0.0, 1.0)
	var high := _smoothstep(0.28, 0.78, x)
	return {
		"early_wave": 1.0 - high,
		"high_intensity": high,
	}


func set_master(linear: float) -> void:
	_ensure()
	store.set_master(linear)
	_apply_volumes()
	store.save_to_disk()
	mix_changed.emit()


func set_music(linear: float) -> void:
	_ensure()
	store.set_music(linear)
	_apply_volumes()
	store.save_to_disk()
	mix_changed.emit()


func set_sfx_volume(linear: float) -> void:
	_ensure()
	store.set_sfx(linear)
	_apply_volumes()
	store.save_to_disk()
	mix_changed.emit()


func set_muted(muted: bool) -> void:
	_ensure()
	store.set_muted(muted)
	_apply_volumes()
	store.save_to_disk()
	mix_changed.emit()


func toggle_mute() -> void:
	_ensure()
	store.toggle_mute()
	_apply_volumes()
	store.save_to_disk()
	mix_changed.emit()


func master_volume() -> float:
	_ensure()
	return store.master


func music_volume() -> float:
	_ensure()
	return store.music


func sfx_volume() -> float:
	_ensure()
	return store.sfx


func is_muted() -> bool:
	_ensure()
	return store.muted


func is_playing() -> bool:
	return _wanted_playing


func play_sfx(sfx_id: Variant) -> bool:
	_ensure()
	var resolved := sfx_bank.resolve_sfx_id(sfx_id)
	if resolved == "":
		return false
	var stream := sfx_bank.build(resolved)
	if stream == null:
		return false
	if _sfx_voices.is_empty():
		return false
	var voice := _sfx_voices[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_voices.size()
	voice.stream = stream
	voice.volume_db = _sfx_volume_db()
	voice.play()
	last_sfx = resolved
	sfx_play_count += 1
	_sfx_punch = 1.0
	sfx_played.emit(resolved)
	return true


func beat_pulse() -> float:
	var bpm := current_bpm()
	var phase := fmod(_clock * bpm / 60.0, 1.0)
	return pow(1.0 - phase, 2.2)


func vu_level() -> float:
	_ensure()
	if store.muted or store.effective_music() <= 0.001:
		return clampf(_sfx_punch * store.effective_sfx(), 0.0, 1.0)
	var bed := 0.22 + 0.55 * beat_pulse()
	bed *= store.effective_music()
	bed += _sfx_punch * 0.45 * maxf(store.effective_sfx(), 0.15)
	return clampf(bed, 0.0, 1.0)


func tick(delta: float) -> void:
	_ensure()
	_clock += maxf(delta, 0.0)
	_sfx_punch = move_toward(_sfx_punch, 0.0, delta * 3.4)
	var step := maxf(delta, 0.0) / CROSSFADE
	for state_id in SynthScript.STATE_IDS:
		var current := float(_weights.get(state_id, 0.0))
		var target := float(_targets.get(state_id, 0.0))
		_weights[state_id] = move_toward(current, target, step)
	_apply_volumes()


func save_settings() -> bool:
	_ensure()
	store.store_path = settings_path
	return store.save_to_disk()


func load_settings() -> bool:
	_ensure()
	store.store_path = settings_path
	var ok := store.load_from_disk()
	_apply_volumes()
	return ok


func player_for(state_id: String) -> AudioStreamPlayer:
	_ensure()
	return _players.get(state_id, null)


func _refresh_targets() -> void:
	for state_id in SynthScript.STATE_IDS:
		_targets[state_id] = 0.0
	if _state == "main_menu" or _state == "shop" or _state == "boss_fight":
		_targets[_state] = 1.0
		return
	var combat := combat_weights(_intensity)
	_targets["early_wave"] = float(combat["early_wave"])
	_targets["high_intensity"] = float(combat["high_intensity"])


func _ensure_streams() -> void:
	for state_id in SynthScript.STATE_IDS:
		var player: AudioStreamPlayer = _players[state_id]
		var stream := synth.build_loop(state_id)
		if player.stream != stream:
			player.stream = stream
		if _wanted_playing and stream != null and not player.playing:
			player.play()


func _apply_volumes() -> void:
	var music_lin := store.effective_music()
	for state_id in SynthScript.STATE_IDS:
		var player: AudioStreamPlayer = _players.get(state_id, null)
		if player == null:
			continue
		var weight := float(_weights.get(state_id, 0.0))
		if not _wanted_playing or music_lin <= 0.001 or weight <= 0.001:
			player.volume_db = SILENT_DB
		else:
			player.volume_db = MUSIC_DB + linear_to_db(clampf(music_lin * weight, 0.0001, 1.0))
	var sfx_db := _sfx_volume_db()
	for voice in _sfx_voices:
		if voice != null:
			voice.volume_db = sfx_db


func _sfx_volume_db() -> float:
	var lin := store.effective_sfx()
	if lin <= 0.001:
		return SILENT_DB
	return SFX_DB + linear_to_db(lin)


func _dominant_state() -> String:
	var best := _state
	var best_w := -1.0
	for state_id in SynthScript.STATE_IDS:
		var w := float(_weights.get(state_id, 0.0))
		if w > best_w:
			best_w = w
			best = state_id
	return best


func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(edge1 - edge0, 0.0001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
