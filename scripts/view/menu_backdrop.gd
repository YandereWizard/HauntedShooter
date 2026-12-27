extends Node2D

## The mansion at night, with slow clouds, fog, fireflies, and a rooftop
## defender for the title screen.

var _config: MatchConfig
var _environment: Node2D
var _time := 0.0
var _clouds: Array = []
var _fog: Array = []
var _fireflies: Array = []
var _defender: PlayerView
var _defender_skin := 0

class FireflyLayer extends Node2D:
	var bugs: Array = []
	var clock := 0.0

	func _ready() -> void:
		z_as_relative = false
		z_index = 28

	func _process(delta: float) -> void:
		clock += delta
		queue_redraw()

	func _draw() -> void:
		for bug in bugs:
			var phase := float(bug["phase"]) + clock * float(bug["speed"])
			var x := float(bug["x"]) + sin(phase * 0.7) * float(bug["drift"])
			var y := float(bug["y"]) + cos(phase * 0.9) * 10.0
			var glow := 0.35 + 0.65 * (0.5 + 0.5 * sin(phase * 2.4))
			var warm := Color(1.0, 0.82, 0.38, 0.10 * glow)
			draw_circle(Vector2(x, y), 7.0 + glow * 3.0, warm)
			draw_circle(Vector2(x, y), 2.1, Color(1.0, 0.93, 0.62, 0.55 + 0.4 * glow))


func build(config: MatchConfig) -> void:
	_config = config
	_environment = preload("res://scripts/view/environment_view.gd").new()
	_environment.build(config, Net.current_stage())
	add_child(_environment)
	var cloud_layer := preload("res://scripts/view/menu_fog.gd").new()
	cloud_layer.z_as_relative = false
	cloud_layer.z_index = 2
	cloud_layer.tint = Color("D5DCEC")
	cloud_layer.blobs = _clouds
	add_child(cloud_layer)
	var fog_layer := preload("res://scripts/view/menu_fog.gd").new()
	fog_layer.z_as_relative = false
	fog_layer.z_index = 30
	fog_layer.tint = Color("D5DDE4")
	fog_layer.blobs = _fog
	add_child(fog_layer)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 6:
		_clouds.append({
			"x": rng.randf_range(-200.0, 1700.0),
			"y": rng.randf_range(36.0, 210.0),
			"rx": rng.randf_range(150.0, 300.0),
			"ry": rng.randf_range(30.0, 56.0),
			"speed": rng.randf_range(8.0, 18.0),
			"alpha": rng.randf_range(0.07, 0.14),
		})
	for i in 8:
		_fog.append({
			"x": rng.randf_range(-300.0, 1800.0),
			"y": rng.randf_range(600.0, 1040.0),
			"rx": rng.randf_range(240.0, 440.0),
			"ry": rng.randf_range(38.0, 74.0),
			"speed": rng.randf_range(12.0, 28.0),
			"alpha": rng.randf_range(0.07, 0.13),
		})
	for i in 16:
		_fireflies.append({
			"x": rng.randf_range(80.0, 1500.0),
			"y": rng.randf_range(540.0, 980.0),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.7, 1.6),
			"drift": rng.randf_range(18.0, 46.0),
		})
	var flies := FireflyLayer.new()
	flies.name = "Fireflies"
	flies.bugs = _fireflies
	add_child(flies)
	_spawn_defender()


func refresh_defender(skin_index: int) -> void:
	_defender_skin = skin_index
	_pose_defender()


func _spawn_defender() -> void:
	_defender = PlayerView.new()
	_defender.name = "MenuDefender"
	var art := ArtBank.new()
	art.load_all()
	_defender.setup(0, art.get_frames("player"))
	_defender.bind_weapons({
		"starter_pistol": art.get_frames("player"),
	})
	add_child(_defender)
	_defender_skin = Net.solo_skin
	# Pose after the rig is in the tree so GothRig attachments can resolve.
	call_deferred("_pose_defender")


func _pose_defender() -> void:
	if _defender == null or _config == null:
		return
	# Stand on the open balcony so the roof reads as a defended house.
	var feet := Vector2(_config.mansion_center_x + 8.0, _config.player_feet_y)
	_defender.pose_idle_at(_defender_skin, 0, feet, _config.player_height)


func _process(delta: float) -> void:
	_time += delta
	for blob in _clouds:
		blob["x"] = float(blob["x"]) + float(blob["speed"]) * delta
		if float(blob["x"]) - float(blob["rx"]) > 2000.0:
			blob["x"] = -float(blob["rx"]) - 40.0
	for blob in _fog:
		blob["x"] = float(blob["x"]) + float(blob["speed"]) * delta
		if float(blob["x"]) - float(blob["rx"]) > 2100.0:
			blob["x"] = -float(blob["rx"]) - 80.0
	if _environment != null and _environment.mansion != null:
		var pulse := 0.94 + 0.06 * (0.5 + 0.5 * sin(_time * 1.55))
		_environment.mansion.modulate = Color(pulse, pulse * 0.97, pulse * 0.92)
	if _defender != null and _config != null:
		var bob := sin(_time * 1.8) * 1.6
		_defender.position.y = _config.player_feet_y + bob
