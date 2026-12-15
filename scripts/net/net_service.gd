extends Node

## Autoload. Holds settings and at most one coop session. Solo play leaves
## [member session] empty, so the battlefield never opens a network peer.

const SETTINGS_PATH := "user://settings.cfg"
const MENU_SCENE := "res://scenes/main_menu.tscn"
const BATTLE_SCENE := "res://scenes/battlefield.tscn"

var volume := 1.0
var fullscreen := false
var player_name := "Defender"
var last_port := CoopSession.DEFAULT_PORT
var last_address := "127.0.0.1:24555"
var notice := ""
var session: CoopSession
var extras: Array = []
var capture_coop := false
var hold_net := false

func _ready() -> void:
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
		return
	volume = clampf(float(file.get_value("audio", "master", 1.0)), 0.0, 1.0)
	fullscreen = bool(file.get_value("video", "fullscreen", false))
	player_name = str(file.get_value("player", "name", "Defender"))
	last_port = int(file.get_value("net", "port", CoopSession.DEFAULT_PORT))
	last_address = str(file.get_value("net", "address", "127.0.0.1:24555"))
	if last_port < 1 or last_port > 65535:
		last_port = CoopSession.DEFAULT_PORT

func save_settings() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "master", volume)
	file.set_value("video", "fullscreen", fullscreen)
	file.set_value("player", "name", player_name)
	file.set_value("net", "port", last_port)
	file.set_value("net", "address", last_address)
	file.save(SETTINGS_PATH)

func apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	if volume <= 0.001:
		AudioServer.set_bus_mute(bus, true)
		return
	AudioServer.set_bus_mute(bus, false)
	AudioServer.set_bus_volume_db(bus, linear_to_db(volume))

func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	var fullscreen_now := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen and not fullscreen_now:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and fullscreen_now:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
