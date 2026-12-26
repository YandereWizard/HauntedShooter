extends Node

## Night ambience and boss battle music. One of each player lives on the
## battlefield. Restarts reuse those players instead of stacking new ones.

const AMBIENCE_PATH := "res://assets/audio/haunted_ambience.ogg"
const AMBIENCE_MANSION := "res://assets/audio/ambience_mansion.ogg"
const AMBIENCE_CHAPEL := "res://assets/audio/ambience_chapel.ogg"
const AMBIENCE_ORCHARD := "res://assets/audio/ambience_orchard.ogg"
const BOSS_PATH := "res://assets/audio/boss_theme.ogg"
## Gentle bed so gunshots stay in front. The source sits near -21 LUFS.
const AMBIENCE_DB := -18.0
## About 6 dB under the bed while the boss theme is up.
const AMBIENCE_DUCK_DB := -24.0
## Recommended sit for the -14 LUFS boss mix, beside combat SFX at -8 dB.
const BOSS_DB := -7.0
const SILENT_DB := -80.0
const BOSS_FADE_IN := 1.25
const BOSS_FADE_OUT := 1.75
const BOSS_TYPE_IDS: Array[String] = ["grave_colossus"]

var ambience_player: AudioStreamPlayer
var boss_player: AudioStreamPlayer
var ambience_stream: AudioStream
var boss_stream: AudioStream

var _boss_wanted := false
var _boss_mix := 0.0
var _paused := false
var _ended := false
var _started := false
var _stage_id := "northgate"
var _ambience_path := AMBIENCE_PATH


func halt() -> void:
	if ambience_player != null:
		ambience_player.stop()
		ambience_player.stream = null
	if boss_player != null:
		boss_player.stop()
		boss_player.stream = null
	ambience_stream = null
	boss_stream = null


func _exit_tree() -> void:
	## Headless suites quit while the night bed is still looping. Stop and drop
	## the streams so the Ogg playback objects are not left alive at exit.
	halt()


func setup() -> void:
	AudioBuses.ensure_layout()
	if ambience_player != null and boss_player != null:
		return
	_ensure_music_bus()
	_stage_id = _detect_stage_id()
	_ambience_path = ambience_path_for_stage(_stage_id)
	ambience_stream = load_looping_ogg(_ambience_path)
	boss_stream = load_looping_ogg(BOSS_PATH)
	ambience_player = _make_player("Ambience", ambience_stream, AMBIENCE_DB, AudioBuses.AMBIENCE)
	boss_player = _make_player("BossTheme", boss_stream, SILENT_DB, AudioBuses.MUSIC)


func start_gameplay() -> void:
	setup()
	set_stage(_detect_stage_id())
	_ended = false
	_started = true
	_apply_pause()
	if ambience_player != null and ambience_stream != null and not ambience_player.playing:
		ambience_player.volume_db = _ambience_target_db()
		ambience_player.play()
	_apply_volumes()


func reset_run() -> void:
	## Co-op restart keeps this node. Drop the boss theme and lift the duck.
	_ended = false
	_boss_wanted = false
	_boss_mix = 0.0
	_stop_boss()
	_started = true
	_apply_pause()
	if ambience_player != null and ambience_stream != null:
		if not ambience_player.playing:
			ambience_player.play()
		ambience_player.volume_db = AMBIENCE_DB
	_apply_volumes()


func sync_match(sim: GameSimulation, db: ContentDB, paused: bool) -> void:
	if sim == null:
		return
	if not _started:
		start_gameplay()
	_paused = paused
	_ended = sim.phase == GameSimulation.Phase.WON or sim.phase == GameSimulation.Phase.LOST
	set_boss_active((not _ended) and living_boss_present(sim, db))
	_apply_pause()


func set_boss_active(active: bool) -> void:
	var next := active and not _ended
	if next and not _boss_wanted:
		AudioBuses.duck_stinger(0.7)
	_boss_wanted = next
	if _boss_wanted:
		_ensure_boss_playing()


func set_stage(stage_id: String) -> void:
	var resolved := stage_id.strip_edges()
	if resolved == "":
		resolved = "northgate"
	var path := ambience_path_for_stage(resolved)
	_stage_id = resolved
	if path == _ambience_path and ambience_stream != null:
		return
	_ambience_path = path
	ambience_stream = load_looping_ogg(path)
	if ambience_player == null:
		return
	var was_playing := ambience_player.playing
	ambience_player.stream = ambience_stream
	if was_playing and ambience_stream != null:
		ambience_player.play()


func stage_id() -> String:
	return _stage_id


func ambience_path() -> String:
	return _ambience_path


static func ambience_path_for_stage(stage_id: String) -> String:
	match stage_id:
		"cemetery":
			if _ogg_available(AMBIENCE_CHAPEL):
				return AMBIENCE_CHAPEL
		"orchard":
			if _ogg_available(AMBIENCE_ORCHARD):
				return AMBIENCE_ORCHARD
		_:
			if _ogg_available(AMBIENCE_MANSION):
				return AMBIENCE_MANSION
	if _ogg_available(AMBIENCE_PATH):
		return AMBIENCE_PATH
	return AMBIENCE_MANSION


static func _ogg_available(res_path: String) -> bool:
	if ResourceLoader.exists(res_path):
		return true
	if FileAccess.file_exists(res_path):
		return true
	var disk := ProjectSettings.globalize_path(res_path)
	return disk != "" and FileAccess.file_exists(disk)


func _detect_stage_id() -> String:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var net := (loop as SceneTree).root.get_node_or_null("Net")
		if net != null:
			var stage := str(net.get("stage_id"))
			if stage != "":
				return stage
	return "northgate"


func set_paused(paused: bool) -> void:
	_paused = paused
	_apply_pause()


func tick(delta: float) -> void:
	if _paused:
		return
	var target := 1.0 if _boss_wanted else 0.0
	if not is_equal_approx(_boss_mix, target):
		var span := BOSS_FADE_IN if target > _boss_mix else BOSS_FADE_OUT
		var step := delta / maxf(span, 0.001)
		_boss_mix = move_toward(_boss_mix, target, step)
	if _boss_mix <= 0.001 and not _boss_wanted:
		_boss_mix = 0.0
		_stop_boss()
	_apply_volumes()


func _process(delta: float) -> void:
	tick(delta)


func boss_mix() -> float:
	return _boss_mix


func boss_wanted() -> bool:
	return _boss_wanted


func ambience_volume_db() -> float:
	if ambience_player == null:
		return SILENT_DB
	return ambience_player.volume_db


func boss_volume_db() -> float:
	if boss_player == null:
		return SILENT_DB
	return boss_player.volume_db


func music_player_count() -> int:
	var count := 0
	for child in get_children():
		if child is AudioStreamPlayer:
			count += 1
	return count


static func living_boss_present(sim: GameSimulation, db: ContentDB) -> bool:
	if sim == null:
		return false
	for enemy in sim.enemies:
		if enemy == null or enemy.hp <= 0.0:
			continue
		if is_boss_type(str(enemy.type_id), db):
			return true
	return false


static func is_boss_type(type_id: String, db: ContentDB) -> bool:
	if type_id == "":
		return false
	if db != null and db.enemies.has(type_id):
		var data: EnemyData = db.enemies[type_id]
		if data != null and data.is_boss:
			return true
	if type_id in BOSS_TYPE_IDS:
		return true
	if db != null:
		for wave in db.waves:
			if wave != null and str(wave.lead_with) == type_id and type_id in BOSS_TYPE_IDS:
				return true
	return false


static func load_looping_ogg(res_path: String) -> AudioStream:
	if res_path == "":
		return null
	var stream: AudioStream = null
	if ResourceLoader.exists(res_path):
		var loaded: Variant = ResourceLoader.load(res_path, "", ResourceLoader.CACHE_MODE_REUSE)
		if loaded is AudioStream:
			stream = loaded
	if stream == null:
		stream = _load_ogg_from_disk(res_path)
	if stream == null:
		return null
	force_loop(stream)
	return stream


static func force_loop(stream: AudioStream) -> void:
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif "loop" in stream:
		stream.set("loop", true)


static func stream_loops(stream: AudioStream) -> bool:
	if stream == null:
		return false
	if stream is AudioStreamOggVorbis:
		return (stream as AudioStreamOggVorbis).loop
	if "loop" in stream:
		return bool(stream.get("loop"))
	return false


static func _load_ogg_from_disk(res_path: String) -> AudioStream:
	var candidates: Array[String] = [res_path]
	if res_path.begins_with("res://") or res_path.begins_with("user://"):
		var disk := ProjectSettings.globalize_path(res_path)
		if disk != "" and disk != res_path:
			candidates.append(disk)
	for path in candidates:
		if path == "" or not FileAccess.file_exists(path):
			continue
		var loaded := AudioStreamOggVorbis.load_from_file(path)
		if loaded != null:
			return loaded
	return null


func _make_player(player_name: String, stream: AudioStream, volume_db: float, bus_name: String = AudioBuses.MUSIC) -> AudioStreamPlayer:
	var existing := get_node_or_null(player_name)
	var player: AudioStreamPlayer
	if existing is AudioStreamPlayer:
		player = existing
	else:
		player = AudioStreamPlayer.new()
		player.name = player_name
		add_child(player)
	player.bus = AudioBuses.safe_bus(bus_name)
	player.volume_db = volume_db
	player.stream = stream
	return player


func _ensure_boss_playing() -> void:
	if boss_player == null or boss_stream == null:
		return
	if not boss_player.playing:
		boss_player.volume_db = SILENT_DB if _boss_mix <= 0.001 else _boss_target_db()
		boss_player.play()


func _stop_boss() -> void:
	if boss_player != null and boss_player.playing:
		boss_player.stop()
	if boss_player != null:
		boss_player.volume_db = SILENT_DB


func _apply_volumes() -> void:
	if ambience_player != null:
		ambience_player.volume_db = _ambience_target_db()
	if boss_player != null:
		if _boss_mix <= 0.001:
			boss_player.volume_db = SILENT_DB
		else:
			boss_player.volume_db = _boss_target_db()


func _ambience_target_db() -> float:
	return lerpf(AMBIENCE_DB, AMBIENCE_DUCK_DB, clampf(_boss_mix, 0.0, 1.0))


func _boss_target_db() -> float:
	return lerpf(SILENT_DB, BOSS_DB, clampf(_boss_mix, 0.0, 1.0))


func _apply_pause() -> void:
	if ambience_player != null:
		ambience_player.stream_paused = _paused
	if boss_player != null:
		boss_player.stream_paused = _paused


func _ensure_music_bus() -> void:
	AudioBuses.ensure_layout()
	if AudioServer.get_bus_index("Music") >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, "Music")
	var master := AudioBuses.safe_bus("Master")
	AudioServer.set_bus_send(idx, master)
