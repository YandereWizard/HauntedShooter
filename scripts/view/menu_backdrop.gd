extends Node2D

## The mansion at night, with slow clouds and a sheet of fog for the title screen.

var _config: MatchConfig
var _environment: Node2D
var _time := 0.0
var _clouds: Array = []
var _fog: Array = []

func build(config: MatchConfig) -> void:
	_config = config
	_environment = preload("res://scripts/view/environment_view.gd").new()
	_environment.build(config, Net.current_stage())
	add_child(_environment)
	var cloud_layer := preload("res://scripts/view/menu_fog.gd").new()
	cloud_layer.z_as_relative = false
	cloud_layer.z_index = 2
	cloud_layer.tint = Color("C9D2E4")
	cloud_layer.blobs = _clouds
	add_child(cloud_layer)
	var fog_layer := preload("res://scripts/view/menu_fog.gd").new()
	fog_layer.z_as_relative = false
	fog_layer.z_index = 30
	fog_layer.tint = Color("C5D0D8")
	fog_layer.blobs = _fog
	add_child(fog_layer)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 5:
		_clouds.append({
			"x": rng.randf_range(-200.0, 1700.0),
			"y": rng.randf_range(40.0, 220.0),
			"rx": rng.randf_range(140.0, 280.0),
			"ry": rng.randf_range(28.0, 52.0),
			"speed": rng.randf_range(8.0, 18.0),
			"alpha": rng.randf_range(0.05, 0.11),
		})
	for i in 7:
		_fog.append({
			"x": rng.randf_range(-300.0, 1800.0),
			"y": rng.randf_range(620.0, 1040.0),
			"rx": rng.randf_range(220.0, 420.0),
			"ry": rng.randf_range(36.0, 70.0),
			"speed": rng.randf_range(12.0, 28.0),
			"alpha": rng.randf_range(0.05, 0.10),
		})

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
	pass
