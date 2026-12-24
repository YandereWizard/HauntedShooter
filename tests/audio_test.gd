extends SceneTree

## Looping night ambience and boss battle music.
##   godot --headless --path . -s res://tests/audio_test.gd

const MusicScript := preload("res://scripts/view/music_player.gd")
const AMBIENCE_PATH := "res://assets/audio/haunted_ambience.ogg"
const BOSS_PATH := "res://assets/audio/boss_theme.ogg"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var message := _check_streams()
	if message == "":
		message = _check_disk_fallback()
	if message == "":
		message = await _check_match_lifecycle()
	if message != "":
		push_error(message)
		quit(1)
		return
	print("AUDIO PASS")
	await process_frame
	quit(0)


func _check_streams() -> String:
	var ambience: AudioStream = MusicScript.load_looping_ogg(AMBIENCE_PATH)
	var boss: AudioStream = MusicScript.load_looping_ogg(BOSS_PATH)
	if ambience == null:
		return "haunted_ambience.ogg did not load"
	if boss == null:
		return "boss_theme.ogg did not load"
	if not MusicScript.stream_loops(ambience):
		return "haunted_ambience.ogg should loop"
	if not MusicScript.stream_loops(boss):
		return "boss_theme.ogg should loop"
	if ambience.get_length() < 44.0 or ambience.get_length() > 46.0:
		return "ambience length should stay near 45 s, got %.3f" % ambience.get_length()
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
	if music.ambience_player.bus != "Music" or music.boss_player.bus != "Music":
		return "music players should sit on the Music bus"
	if absf(music.ambience_volume_db() - MusicScript.AMBIENCE_DB) > 0.05:
		return "ambience should start at the background level"
	if music.boss_player.playing:
		return "boss music should stay off before a boss appears"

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
	if music_bus < 0 or not AudioServer.is_bus_mute(music_bus):
		net.music_volume = previous_music
		net.apply_audio()
		return "music volume 0 should mute the Music bus"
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
