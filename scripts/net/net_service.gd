extends Node

## Autoload. Holds settings and at most one coop session. Solo play leaves
## [member session] empty, so the battlefield never opens a network peer.

const SETTINGS_PATH := "user://settings.cfg"
const MENU_SCENE := "res://scenes/main_menu.tscn"
const BATTLE_SCENE := "res://scenes/battlefield.tscn"

var volume := 1.0
var music_volume := 1.0
var sfx_volume := 1.0
var fullscreen := false
var vsync := true
var screen_shake := true
var show_damage := true
var show_fps := false
## Loud debug look: aim cone, thick tracers, and the F2 hint. Off by default.
var testing := false
## Test playback speed. 1 or 2. Saved with the other settings.
var test_speed := 1
## Local cosmetic. Off keeps the goth girl. Not synced to other machines.
var play_survivor := false
## How fast juice (XP orbs, flashes, the level-up flourish) should play this frame.
## 0 while the match menu is open, so the pause freezes them too.
var presentation_scale := 1.0
var player_name := "Defender"
var last_port := CoopSession.DEFAULT_PORT
var last_address := "127.0.0.1:24555"
var notice := ""
var session: CoopSession
var extras: Array = []
var capture_coop := false
var hold_net := false
## Selected stage. Defaults to Northgate so existing tests and Play Solo stay on Level 1.
var stage_id := "northgate"
## Blood Moon mutators chosen before the run. Empty keeps the classic night.
var mutators: Array[String] = []
## Solo defender catalog index. 0 keeps the Pistol Guard default.
var solo_skin := 0
## classic, endless, daily, or weekly. Play Solo stays classic.
var run_mode := "classic"
var challenge_card: Dictionary = {}
## Set by the post-run Estate Ledger button so the title opens that screen.
var open_ledger := false

func _ready() -> void:
	_ensure_buses()
	load_settings()
	apply_audio()
	apply_display()

func _process(delta: float) -> void:
	if hold_net:
		return
	if session != null:
		session.poll(delta)
		if session.return_to_menu:
			notice = session.notice
			session.return_to_menu = false
			session.leave()
			session = null
			var current := get_tree().current_scene
			var path := current.scene_file_path if current != null else ""
			if path != MENU_SCENE:
				get_tree().call_deferred("change_scene_to_file", MENU_SCENE)
	for extra in extras:
		if extra != null:
			extra.poll(delta)

func load_settings() -> void:
	var file := ConfigFile.new()
	if file.load(SETTINGS_PATH) != OK:
		# A missing file is the default look. Do not keep a flag set in memory.
		testing = false
		play_survivor = false
		show_damage = true
		_apply_testing_flag()
		return
	volume = clampf(float(file.get_value("audio", "master", 1.0)), 0.0, 1.0)
	music_volume = clampf(float(file.get_value("audio", "music", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(file.get_value("audio", "sfx", 1.0)), 0.0, 1.0)
	fullscreen = bool(file.get_value("video", "fullscreen", false))
	vsync = bool(file.get_value("video", "vsync", true))
	screen_shake = bool(file.get_value("video", "screen_shake", true))
	show_damage = bool(file.get_value("video", "damage_numbers", true))
	show_fps = bool(file.get_value("video", "fps", false))
	testing = bool(file.get_value("video", "testing", false))
	test_speed = 2 if int(file.get_value("test", "speed", 1)) >= 2 else 1
	player_name = str(file.get_value("player", "name", "Defender"))
	play_survivor = bool(file.get_value("player", "survivor", false))
	solo_skin = clampi(int(file.get_value("player", "skin", 0)), 0, 5)
	last_port = int(file.get_value("net", "port", CoopSession.DEFAULT_PORT))
	last_address = str(file.get_value("net", "address", "127.0.0.1:24555"))
	if last_port < 1 or last_port > 65535:
		last_port = CoopSession.DEFAULT_PORT
	_apply_testing_flag()

func save_settings() -> void:
	var file := ConfigFile.new()
	file.load(SETTINGS_PATH)
	file.set_value("audio", "master", volume)
	file.set_value("audio", "music", music_volume)
	file.set_value("audio", "sfx", sfx_volume)
	file.set_value("video", "fullscreen", fullscreen)
	file.set_value("video", "vsync", vsync)
	file.set_value("video", "screen_shake", screen_shake)
	file.set_value("video", "damage_numbers", show_damage)
	file.set_value("video", "fps", show_fps)
	file.set_value("video", "testing", testing)
	file.set_value("test", "speed", test_speed)
	file.set_value("player", "name", player_name)
	file.set_value("player", "survivor", play_survivor)
	file.set_value("player", "skin", solo_skin)
	file.set_value("net", "port", last_port)
	file.set_value("net", "address", last_address)
	file.save(SETTINGS_PATH)

func current_stage() -> StageData:
	if session != null and str(session.stage_id) != "":
		return StageCatalog.by_id(session.stage_id)
	return StageCatalog.by_id(stage_id)


func set_stage(next_id: String) -> void:
	stage_id = StageCatalog.resolve_id(next_id)
	if session != null and session.is_host and session.phase == CoopSession.PHASE_LOBBY:
		session.set_stage(stage_id)


func current_mutators() -> Array[String]:
	if session != null:
		return BloodMoon.sanitize(session.mutators)
	return BloodMoon.sanitize(mutators)


func set_mutators(ids) -> void:
	mutators = BloodMoon.sanitize(ids)
	if session != null and session.is_host and session.phase == CoopSession.PHASE_LOBBY:
		session.set_mutators(mutators)


func set_testing(on: bool) -> void:
	testing = on
	_apply_testing_flag()
	save_settings()


func _apply_testing_flag() -> void:
	ShotStyle.enabled = testing


func set_test_speed(scale: int) -> void:
	test_speed = 2 if scale >= 2 else 1
	save_settings()
	if session != null and session.is_host:
		session.set_sim_speed(test_speed)

func apply_audio() -> void:
	_ensure_buses()
	_set_bus("Master", volume)
	_set_bus("Music", music_volume)
	_set_bus("Ambience", music_volume)
	_set_bus("SFX", sfx_volume)
	_set_bus("UI", sfx_volume)

func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	var fullscreen_now := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen and not fullscreen_now:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and fullscreen_now:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var vsync_mode := DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync_mode)

func _ensure_buses() -> void:
	_ensure_bus("Music")
	_ensure_bus("Ambience")
	_ensure_bus("SFX")
	_ensure_bus("UI")

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	var send := "Master"
	if AudioServer.get_bus_index(send) < 0:
		send = "Master"
	AudioServer.set_bus_send(idx, send)

func _set_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		# Headless or a missing layout still needs a valid index; never mute Master
		# just because a named bus failed to appear.
		idx = AudioServer.get_bus_index("Master")
		if idx < 0 or bus_name != "Master":
			return
	if idx < 0:
		return
	if linear <= 0.001:
		AudioServer.set_bus_mute(idx, true)
		return
	AudioServer.set_bus_mute(idx, false)
	AudioServer.set_bus_volume_db(idx, linear_to_db(linear))
