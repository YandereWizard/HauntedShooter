extends SceneTree

## Cartoon-comic night weather pack: atmospheres, wave drive, intensity,
## flash reduction, thunder hook, and the playable preview scene.
##   godot --headless --path . -s res://tests/weather_pack_test.gd

const ControllerScript := preload("res://scripts/weather/comic_weather_controller.gd")
const BackdropScript := preload("res://scripts/weather/comic_backdrop.gd")
const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var checks := [
		["scripts compile", _check_scripts()],
		["wave map", _check_wave_map()],
		["selectable atmospheres", _check_select()],
		["intensity budget", _check_intensity()],
		["flash reduction", _check_flash()],
		["thunder hook", _check_thunder()],
		["preview scene", _check_preview()],
		["backdrop flash", _check_backdrop()],
	]
	var failed := false
	for row in checks:
		var message := str(row[1])
		if message != "":
			push_error(message)
			print("FAIL ", row[0], ": ", message)
			failed = true
		else:
			print("PASS ", row[0])
	if failed:
		quit(1)
		return
	print("WEATHER PACK PASS")
	quit(0)


func _fresh():
	var weather = ControllerScript.new()
	root.add_child(weather)
	weather.setup(11)
	weather.set_process(false)
	weather.set_wave_driven(false)
	return weather


func _check_scripts() -> String:
	var paths := [
		"res://scripts/weather/comic_weather_controller.gd",
		"res://scripts/weather/comic_weather_palette.gd",
		"res://scripts/weather/weather_layer.gd",
		"res://scripts/weather/graveyard_mist_layer.gd",
		"res://scripts/weather/thunderstorm_layer.gd",
		"res://scripts/weather/autumn_gale_layer.gd",
		"res://scripts/weather/ember_night_layer.gd",
		"res://scripts/weather/firefly_hollow_layer.gd",
		"res://scripts/weather/comic_backdrop.gd",
		"res://scripts/weather/weather_preview.gd",
		"res://scripts/weather/weather_qa_capture.gd",
		"res://scripts/weather/comic_fog.gdshader",
		"res://scripts/weather/comic_rain.gdshader",
		"res://scripts/weather/comic_flash.gdshader",
		"res://scenes/weather/weather_preview.tscn",
		"res://scenes/weather/weather_qa_capture.tscn",
	]
	for path in paths:
		if not ResourceLoader.exists(path):
			return "missing %s" % path
		var res = load(path)
		if res == null:
			return "could not load %s" % path
	var script: GDScript = load("res://scripts/weather/comic_weather_controller.gd")
	if script == null or not script.can_instantiate():
		return "ComicWeatherController did not compile"
	return ""


func _check_wave_map() -> String:
	if ControllerScript.atmosphere_for_wave(1) != ControllerScript.Atmosphere.FIREFLY_HOLLOW:
		return "wave 1 should be Firefly Hollow"
	if ControllerScript.atmosphere_for_wave(6) != ControllerScript.Atmosphere.FIREFLY_HOLLOW:
		return "wave 6 should stay Firefly Hollow"
	if ControllerScript.atmosphere_for_wave(7) != ControllerScript.Atmosphere.GRAVEYARD_MIST:
		return "wave 7 should be Graveyard Mist"
	if ControllerScript.atmosphere_for_wave(13) != ControllerScript.Atmosphere.AUTUMN_GALE:
		return "wave 13 should be Autumn Gale"
	if ControllerScript.atmosphere_for_wave(18) != ControllerScript.Atmosphere.SPOOKY_THUNDERSTORM:
		return "wave 18 should be Spooky Thunderstorm"
	if ControllerScript.atmosphere_for_wave(20) != ControllerScript.Atmosphere.EMBER_NIGHT:
		return "boss wave 20 should be Ember Night"
	if ControllerScript.atmosphere_for_wave(22) != ControllerScript.Atmosphere.SPOOKY_THUNDERSTORM:
		return "wave 22 should return to Spooky Thunderstorm"
	if ControllerScript.atmosphere_for_wave(25) != ControllerScript.Atmosphere.EMBER_NIGHT:
		return "late wave 25 should be Ember Night"
	if ControllerScript.atmosphere_for_wave(30) != ControllerScript.Atmosphere.EMBER_NIGHT:
		return "wave 30 should be Ember Night"
	var weather = _fresh()
	weather.set_wave_driven(true)
	weather.set_wave(3)
	if weather.atmosphere != ControllerScript.Atmosphere.FIREFLY_HOLLOW:
		weather.queue_free()
		return "wave-driven wave 3 did not pick fireflies"
	weather.set_wave(20)
	if weather.atmosphere != ControllerScript.Atmosphere.EMBER_NIGHT:
		weather.queue_free()
		return "wave-driven wave 20 did not pick embers"
	weather.queue_free()
	return ""


func _check_select() -> String:
	var weather = _fresh()
	var names: PackedStringArray = PackedStringArray(ControllerScript.ATMOSPHERE_NAMES)
	if names.size() != 5:
		weather.queue_free()
		return "expected five atmospheres, got %d" % names.size()
	for i in 5:
		weather.set_atmosphere(i)
		if weather.atmosphere != i:
			weather.queue_free()
			return "could not select atmosphere %d" % i
		if weather.atmosphere_name() != names[i]:
			weather.queue_free()
			return "atmosphere name mismatch for %d" % i
		weather.set_intensity(ControllerScript.Intensity.HIGH)
		if weather.particle_count() <= 0:
			weather.queue_free()
			return "%s spawned no particles on HIGH" % names[i]
		var before: float = weather.active_layer().clock
		for _step in 30:
			weather.tick(STEP)
		if weather.active_layer().clock <= before:
			weather.queue_free()
			return "%s clock did not advance" % names[i]
	if weather.set_atmosphere_by_name("Autumn Gale") != true:
		weather.queue_free()
		return "named select failed"
	if weather.atmosphere != ControllerScript.Atmosphere.AUTUMN_GALE:
		weather.queue_free()
		return "named select picked the wrong atmosphere"
	if weather.set_atmosphere_by_name("Nope"):
		weather.queue_free()
		return "unknown atmosphere name should fail"
	weather.queue_free()
	return ""


func _check_intensity() -> String:
	var weather = _fresh()
	weather.set_atmosphere(ControllerScript.Atmosphere.AUTUMN_GALE)
	var counts: Array[int] = []
	for intensity in [
		ControllerScript.Intensity.OFF,
		ControllerScript.Intensity.LOW,
		ControllerScript.Intensity.MEDIUM,
		ControllerScript.Intensity.HIGH,
	]:
		weather.set_intensity(intensity)
		counts.append(weather.particle_count())
	if counts[0] != 0:
		weather.queue_free()
		return "OFF should spawn no particles, got %d" % counts[0]
	if not (counts[1] < counts[2] and counts[2] < counts[3]):
		weather.queue_free()
		return "intensity counts should rise LOW < MEDIUM < HIGH, got %s" % str(counts)
	if ControllerScript.intensity_scale(ControllerScript.Intensity.OFF) != 0.0:
		weather.queue_free()
		return "OFF scale should be 0"
	if ControllerScript.intensity_scale(ControllerScript.Intensity.HIGH) != 1.0:
		weather.queue_free()
		return "HIGH scale should be 1"
	weather.set_intensity(ControllerScript.Intensity.OFF)
	if weather.active_layer().visible:
		weather.queue_free()
		return "OFF should hide the active weather layer"
	weather.queue_free()
	return ""


func _check_flash() -> String:
	var weather = _fresh()
	weather.set_atmosphere(ControllerScript.Atmosphere.SPOOKY_THUNDERSTORM)
	weather.set_intensity(ControllerScript.Intensity.HIGH)
	weather.set_flash_reduction(false)
	weather.cue_lightning(1.0)
	var loud: float = weather.flash_amount()
	if loud < 0.7:
		weather.queue_free()
		return "full lightning flash %s was too weak" % loud
	weather.set_flash_reduction(true)
	weather.cue_lightning(1.0)
	var quiet: float = weather.flash_amount()
	if quiet >= loud:
		weather.queue_free()
		return "flash reduction did not lower the peak (%s vs %s)" % [quiet, loud]
	if quiet <= 0.05:
		weather.queue_free()
		return "flash reduction erased the lightning cue"
	if quiet > 0.45:
		weather.queue_free()
		return "flash reduction peak %s is still too bright" % quiet
	weather.queue_free()
	return ""


func _check_thunder() -> String:
	var weather = _fresh()
	weather.set_atmosphere(ControllerScript.Atmosphere.SPOOKY_THUNDERSTORM)
	weather.set_intensity(ControllerScript.Intensity.MEDIUM)
	var heard := {"count": 0, "power": 0.0}
	weather.thunder.connect(func(power: float) -> void:
		heard["count"] = int(heard["count"]) + 1
		heard["power"] = power
	)
	weather.cue_lightning(0.9)
	if int(heard["count"]) != 0:
		weather.queue_free()
		return "thunder fired on the same frame as the flash"
	for _step in 40:
		weather.tick(STEP)
	if int(heard["count"]) < 1:
		weather.queue_free()
		return "thunder signal hook never fired"
	if float(heard["power"]) <= 0.0:
		weather.queue_free()
		return "thunder hook reported no power"
	weather.queue_free()
	return ""


func _check_preview() -> String:
	var packed := load("res://scenes/weather/weather_preview.tscn") as PackedScene
	if packed == null:
		return "weather preview scene did not load"
	var preview := packed.instantiate()
	if preview == null:
		return "weather preview did not instantiate"
	root.add_child(preview)
	if preview.controller == null:
		preview.queue_free()
		return "preview did not build ComicWeatherController"
	if preview.backdrop == null:
		preview.queue_free()
		return "preview did not build the comic backdrop"
	preview.controller.set_wave_driven(false)
	preview.controller.set_atmosphere(ControllerScript.Atmosphere.FIREFLY_HOLLOW)
	preview.controller.set_intensity(ControllerScript.Intensity.HIGH)
	if preview.controller.particle_count() <= 0:
		preview.queue_free()
		return "preview fireflies did not spawn"
	preview.queue_free()
	return ""


func _check_backdrop() -> String:
	var backdrop = BackdropScript.new()
	root.add_child(backdrop)
	backdrop.set_silhouette(0.0)
	if backdrop.silhouette != 0.0:
		backdrop.queue_free()
		return "backdrop started in silhouette"
	backdrop.set_silhouette(0.9)
	if backdrop.silhouette < 0.8:
		backdrop.queue_free()
		return "backdrop did not take the lightning silhouette"
	backdrop.tick(STEP)
	backdrop.queue_redraw()
	backdrop.queue_free()
	return ""
