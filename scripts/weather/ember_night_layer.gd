extends "res://scripts/weather/weather_layer.gd"

## Rising glowing comic embers and ash for boss and late waves.

const Palette := preload("res://scripts/weather/comic_weather_palette.gd")

var embers: Array = []
var ash: Array = []


func rebuild() -> void:
	super.rebuild()
	embers.clear()
	ash.clear()
	var ember_n := scaled_count(46)
	var ash_n := scaled_count(24)
	for i in ember_n:
		embers.append({
			"x": rng.randf_range(40.0, 1880.0),
			"y": rng.randf_range(200.0, 1120.0),
			"rise": rng.randf_range(40.0, 110.0),
			"drift": rng.randf_range(-28.0, 28.0),
			"size": rng.randf_range(5.5, 11.0),
			"phase": rng.randf() * TAU,
			"hot": rng.randf() > 0.45,
		})
	for i in ash_n:
		ash.append({
			"x": rng.randf_range(0.0, 1920.0),
			"y": rng.randf_range(80.0, 1080.0),
			"rise": rng.randf_range(18.0, 46.0),
			"drift": rng.randf_range(-40.0, 40.0),
			"size": rng.randf_range(2.4, 5.0),
			"phase": rng.randf() * TAU,
			"spin": rng.randf() * TAU,
		})


func tick(delta: float) -> void:
	super.tick(delta)
	if budget <= 0.001:
		return
	for ember in embers:
		ember["y"] = float(ember["y"]) - float(ember["rise"]) * delta
		ember["x"] = float(ember["x"]) + float(ember["drift"]) * delta
		if float(ember["y"]) < -20.0:
			ember["y"] = rng.randf_range(980.0, 1140.0)
			ember["x"] = rng.randf_range(40.0, 1880.0)
	for flake in ash:
		flake["y"] = float(flake["y"]) - float(flake["rise"]) * delta
		flake["x"] = float(flake["x"]) + float(flake["drift"]) * delta
		flake["spin"] = float(flake["spin"]) + delta * 1.8
		if float(flake["y"]) < -16.0:
			flake["y"] = rng.randf_range(1000.0, 1120.0)
			flake["x"] = rng.randf_range(0.0, 1920.0)


func particle_count() -> int:
	return embers.size() + ash.size()


func _draw() -> void:
	if budget <= 0.001:
		return
	for flake in ash:
		_draw_ash(flake)
	for ember in embers:
		_draw_ember(ember)


func _draw_ember(ember: Dictionary) -> void:
	var pulse := 0.55 + 0.45 * (0.5 + 0.5 * sin(clock * 6.0 + float(ember["phase"])))
	var at := Vector2(float(ember["x"]), float(ember["y"]))
	var size := float(ember["size"])
	var glow := Color(Palette.EMBER.r, Palette.EMBER.g, Palette.EMBER.b, 0.18 * pulse * budget)
	draw_circle(at, size * 3.2, Color(glow.r, glow.g, glow.b, minf(glow.a * 1.6, 0.42)))
	var core := Palette.EMBER_HOT if bool(ember["hot"]) else Palette.EMBER
	var diamond := PackedVector2Array([
		at + Vector2(0.0, -size * 1.3),
		at + Vector2(size * 0.7, 0.0),
		at + Vector2(0.0, size * 1.3),
		at + Vector2(-size * 0.7, 0.0),
	])
	ink_poly(diamond, Color(core.r, core.g, core.b, 0.95 * budget), Color(Palette.INK.r, Palette.INK.g, Palette.INK.b, 0.7 * budget), 1.6)
	draw_circle(at, size * 0.28, Color(1.0, 0.96, 0.78, 0.9 * budget))


func _draw_ash(flake: Dictionary) -> void:
	var at := Vector2(
		float(flake["x"]) + sin(clock * 1.4 + float(flake["phase"])) * 10.0,
		float(flake["y"])
	)
	var size := float(flake["size"])
	var spin := float(flake["spin"])
	var fill := Color(Palette.ASH.r, Palette.ASH.g, Palette.ASH.b, 0.55 * budget)
	var ink := Color(Palette.INK.r, Palette.INK.g, Palette.INK.b, 0.45 * budget)
	var points := PackedVector2Array([
		at + Vector2(cos(spin), sin(spin)) * size,
		at + Vector2(cos(spin + 2.1), sin(spin + 2.1)) * size * 0.7,
		at + Vector2(cos(spin + 4.2), sin(spin + 4.2)) * size,
	])
	ink_poly(points, fill, ink, 1.4)
