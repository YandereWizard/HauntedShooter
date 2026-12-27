extends Node
class_name JukeboxController

## Adaptive haunted-jukebox transport. Owns procedural loops, intensity
## crossfades, mute/volume, track lock, and user:// persistence.

signal track_changed(track_id: String)
signal intensity_changed(level: int)
signal volume_changed(linear: float)
signal mute_changed(muted: bool)
signal lock_changed(locked: bool)

const SynthScript := preload("res://scripts/jukebox/jukebox_synth.gd")
const SETTINGS_PATH := "user://jukebox_settings.json"
const CROSSFADE := 0.55
const SILENT_DB := -80.0
const DEFAULT_VOLUME := 0.82

var settings_path := SETTINGS_PATH
var synth: JukeboxSynth

var _track_id := "porch_swing_blues"
var _intensity := JukeboxSynth.Intensity.WAVE
var _volume := DEFAULT_VOLUME
var _muted := false
var _track_locked := false
var _from_player: AudioStreamPlayer
var _to_player: AudioStreamPlayer
var _fade := 1.0
var _wanted_playing := false
var _ready_ok := false


func _ready() -> void:
	_ensure()
	load_settings()
	_ready_ok = true
	play_track(_track_id)


func _process(delta: float) -> void:
	tick(delta)


func _exit_tree() -> void:
	halt()


func _ensure() -> void:
	if synth == null:
		synth = SynthScript.new()
	if _from_player == null:
		_from_player = _make_player("JukeboxFrom")
	if _to_player == null:
		_to_player = _make_player("JukeboxTo")


func _make_player(player_name: String) -> AudioStreamPlayer:
	var existing := get_node_or_null(player_name)
	var player: AudioStreamPlayer
	if existing is AudioStreamPlayer:
		player = existing
	else:
		player = AudioStreamPlayer.new()
		player.name = player_name
		add_child(player)
	player.bus = _music_bus()
	player.volume_db = SILENT_DB
	return player


func _music_bus() -> String:
	if AudioServer.get_bus_index("Music") >= 0:
		return "Music"
	return "Master"


func play_track(track_id: Variant) -> void:
	_ensure()
	var resolved := synth.resolve_track_id(track_id)
	if resolved == "":
		return
	var changed := resolved != _track_id or not _wanted_playing
	_track_id = resolved
	_wanted_playing = true
	_start_crossfade(_current_stream())
	save_settings()
	if changed:
		track_changed.emit(_track_id)


func set_intensity(level: Variant) -> void:
	_ensure()
	var next := synth.resolve_intensity(level)
	if next == _intensity and _wanted_playing:
		return
	_intensity = next
	if _wanted_playing:
		_start_crossfade(_current_stream())
	save_settings()
	intensity_changed.emit(_intensity)


func set_volume(linear: float) -> void:
	_volume = clampf(linear, 0.0, 1.0)
	_apply_volumes()
	save_settings()
	volume_changed.emit(_volume)


func toggle_mute() -> void:
	_muted = not _muted
	_apply_volumes()
	save_settings()
	mute_changed.emit(_muted)


func set_muted(muted: bool) -> void:
	if _muted == muted:
		return
	_muted = muted
	_apply_volumes()
	save_settings()
	mute_changed.emit(_muted)


func next_track() -> void:
	_ensure()
	var idx := synth.TRACK_IDS.find(_track_id)
	if idx < 0:
		idx = 0
	play_track(synth.TRACK_IDS[(idx + 1) % synth.TRACK_IDS.size()])


func prev_track() -> void:
	_ensure()
	var idx := synth.TRACK_IDS.find(_track_id)
	if idx < 0:
		idx = 0
	play_track(synth.TRACK_IDS[(idx - 1 + synth.TRACK_IDS.size()) % synth.TRACK_IDS.size()])


func set_track_locked(locked: bool) -> void:
	if _track_locked == locked:
		return
	_track_locked = locked
	save_settings()
	lock_changed.emit(_track_locked)


func toggle_track_lock() -> void:
	set_track_locked(not _track_locked)


func apply_wave_intensity(level: Variant) -> void:
	## Match flow can push CALM / WAVE / BOSS. Track lock keeps the current loop.
	set_intensity(level)


func current_track() -> String:
	return _track_id


func current_title() -> String:
	_ensure()
	return synth.track_title(_track_id)


func current_intensity() -> int:
	return _intensity


func current_intensity_name() -> String:
	_ensure()
	return synth.intensity_name(_intensity)


func volume() -> float:
	return _volume


func is_muted() -> bool:
	return _muted


func is_track_locked() -> bool:
	return _track_locked


func is_playing() -> bool:
	return _wanted_playing


func fade_amount() -> float:
	return _fade


func current_stream() -> AudioStreamWAV:
	return _current_stream()


func tick(delta: float) -> void:
	if _fade < 1.0:
		_fade = minf(1.0, _fade + delta / CROSSFADE)
	_apply_volumes()
	if _fade >= 1.0 and _from_player != null and _from_player.playing:
		_from_player.stop()
		_from_player.stream = null
		_from_player.volume_db = SILENT_DB


func halt() -> void:
	_wanted_playing = false
	if _from_player != null:
		_from_player.stop()
		_from_player.stream = null
	if _to_player != null:
		_to_player.stop()
		_to_player.stream = null
	if synth != null:
		synth.clear_cache()


func save_settings() -> bool:
	var payload := {
		"track_id": _track_id,
		"intensity": current_intensity_name(),
		"volume": _volume,
		"muted": _muted,
		"track_locked": _track_locked,
	}
	var file := FileAccess.open(settings_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_settings() -> bool:
	_ensure()
	if not FileAccess.file_exists(settings_path):
		return false
	var file := FileAccess.open(settings_path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	var track := synth.resolve_track_id(data.get("track_id", _track_id))
	if track != "":
		_track_id = track
	_intensity = synth.resolve_intensity(data.get("intensity", _intensity))
	_volume = clampf(float(data.get("volume", _volume)), 0.0, 1.0)
	_muted = bool(data.get("muted", _muted))
	_track_locked = bool(data.get("track_locked", _track_locked))
	return true


func settings_snapshot() -> Dictionary:
	return {
		"track_id": _track_id,
		"intensity": current_intensity_name(),
		"volume": _volume,
		"muted": _muted,
		"track_locked": _track_locked,
	}


func _current_stream() -> AudioStreamWAV:
	_ensure()
	return synth.build_loop(_track_id, _intensity)


func _start_crossfade(stream: AudioStreamWAV) -> void:
	_ensure()
	if stream == null:
		return
	if _to_player.playing and _to_player.stream == stream and _fade >= 1.0:
		_apply_volumes()
		return
	## Promote the audible deck, then fade the new loop in beside it.
	if _to_player.playing:
		var swap := _from_player
		_from_player = _to_player
		_to_player = swap
	_to_player.stream = stream
	_to_player.volume_db = SILENT_DB
	_to_player.play()
	if _from_player.stream == null or not _from_player.playing:
		_fade = 1.0
	else:
		_fade = 0.0
	_apply_volumes()


func _apply_volumes() -> void:
	var audible := 0.0 if _muted else _volume
	var to_gain := audible * _fade
	var from_gain := audible * (1.0 - _fade)
	if _to_player != null:
		_to_player.volume_db = _linear_db(to_gain)
	if _from_player != null:
		_from_player.volume_db = _linear_db(from_gain)


func _linear_db(linear: float) -> float:
	if linear <= 0.0008:
		return SILENT_DB
	return linear_to_db(linear)
