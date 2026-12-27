extends "res://scripts/weather/weather_layer.gd"

## Swirling bold cartoon autumn leaves and dust gusts.

const Palette := preload("res://scripts/weather/comic_weather_palette.gd")

var leaves: Array = []
var dust: Array = []
var gusts: Array = []


func rebuild() -> void:
	super.rebuild()
	leaves.clear()
	dust.clear()
	gusts.clear()
	var leaf_n := scaled_count(34)
	var dust_n := scaled_count(22)
	var gust_n := scaled_count(5)
	var colors: Array[Color] = [Palette.LEAF_GOLD, Palette.LEAF_ORANGE, Palette.LEAF_CRIMSON]
	for i in leaf_n:
		leaves.append({
			"x": rng.randf_range(-60.0, 1980.0),
			"y": rng.randf_range(80.0, 980.0),
			"spin": rng.randf() * TAU,
			"spin_speed": rng.randf_range(-4.2, 4.2),
			"size": rng.randf_range(16.0, 30.0),
			"speed": rng.randf_range(90.0, 180.0),
			"bob": rng.randf_range(18.0, 42.0),
			"phase": rng.randf() * TAU,
			"color": colors[i % colors.size()],
		})
	for i in dust_n:
		dust.append({
			"x": rng.randf_range(-40.0, 1960.0),
			"y": rng.randf_range(420.0, 1040.0),
			"len": rng.randf_range(10.0, 22.0),
			"speed": rng.randf_range(160.0, 280.0),
			"phase": rng.randf() * TAU,
		})
	for i in gust_n:
		gusts.append({
			"y": rng.randf_range(360.0, 920.0),
			"speed": rng.randf_range(220.0, 340.0),
			"phase": rng.randf() * 1920.0,
			"amp": rng.randf_range(18.0, 36.0),
		})


func tick(delta: float) -> void:
	super.tick(delta)
	if budget <= 0.001:
		return
	for leaf in leaves:
		leaf["x"] = float(leaf["x"]) + float(leaf["speed"]) * delta
		leaf["spin"] = float(leaf["spin"]) + float(leaf["spin_speed"]) * delta
		if float(leaf["x"]) > 2020.0:
			leaf["x"] = rng.randf_range(-80.0, -10.0)
			leaf["y"] = rng.randf_range(80.0, 980.0)
	for speck in dust:
		speck["x"] = float(speck["x"]) + float(speck["speed"]) * delta
		if float(speck["x"]) > 2000.0:
			speck["x"] = rng.randf_range(-60.0, -8.0)
			speck["y"] = rng.randf_range(420.0, 1040.0)


func particle_count() -> int:
	return leaves.size() + dust.size() + gusts.size()


func _draw() -> void:
	if budget <= 0.001:
		return
	for gust in gusts:
		_draw_gust(gust)
	for speck in dust:
		var y := float(speck["y"]) + sin(clock * 3.0 + float(speck["phase"])) * 6.0
		var head := Vector2(float(speck["x"]), y)
		var tail := head - Vector2(float(speck["len"]), 2.0)
		draw_line(tail, head, Color(Palette.DUST.r, Palette.DUST.g, Palette.DUST.b, 0.55 * budget), 2.2, true)
	for leaf in leaves:
		_draw_leaf(leaf)


func _draw_gust(gust: Dictionary) -> void:
	var x := fposmod(float(gust["phase"]) + clock * float(gust["speed"]), 2300.0) - 180.0
	var y := float(gust["y"])
	var amp := float(gust["amp"])
	var points := PackedVector2Array()
	for i in 10:
		var t := float(i) / 9.0
		points.append(Vector2(x + t * 220.0, y + sin(t * TAU + clock * 2.0) * amp))
	draw_polyline(points, Color(Palette.DUST.r, Palette.DUST.g, Palette.DUST.b, 0.28 * budget), 3.0, true)
	draw_polyline(points, Color(Palette.MOON.r, Palette.MOON.g, Palette.MOON.b, 0.18 * budget), 1.2, true)


func _draw_leaf(leaf: Dictionary) -> void:
	var y := float(leaf["y"]) + sin(clock * 2.2 + float(leaf["phase"])) * float(leaf["bob"])
	var at := Vector2(float(leaf["x"]), y)
	var size := float(leaf["size"])
	var spin := float(leaf["spin"])
	var color: Color = leaf["color"]
	color.a = 0.92 * budget
	var ink := Color(Palette.LEAF_INK.r, Palette.LEAF_INK.g, Palette.LEAF_INK.b, 0.9 * budget)
	var points := PackedVector2Array()
	for i in 8:
		var a := spin + TAU * float(i) / 8.0
		var rx := size * (0.55 if i % 2 == 0 else 1.0)
		var ry := size * (1.15 if i % 2 == 0 else 0.62)
		points.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	ink_poly(points, color, ink, 2.0)
	var stem := at + Vector2(cos(spin + PI * 0.5), sin(spin + PI * 0.5)) * size * 1.15
	draw_line(at, stem, ink, 2.0, true)
