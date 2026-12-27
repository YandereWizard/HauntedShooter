extends Node2D
class_name ComicWeatherBackdrop

## Self-contained comic night yard used by the weather preview and QA sheet.
## Lightning can punch the scene into bright silhouette for a readable flash.

const Palette := preload("res://scripts/weather/comic_weather_palette.gd")

var silhouette: float = 0.0
var clock: float = 0.0


func set_silhouette(amount: float) -> void:
	silhouette = clampf(amount, 0.0, 1.0)
	queue_redraw()


func tick(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	_draw_sky()
	_draw_moon()
	_draw_stars()
	_draw_far_trees()
	_draw_hill()
	_draw_graveyard()
	_draw_mansion()
	_draw_foreground()


func _ink() -> Color:
	return Palette.INK if silhouette < 0.35 else Color(0.04, 0.03, 0.06, 1.0)


func _fill(color: Color) -> Color:
	if silhouette <= 0.02:
		return color
	var dark := Color(0.05, 0.04, 0.08, color.a)
	return color.lerp(dark, clampf(silhouette * 1.15, 0.0, 1.0))


func _draw_sky() -> void:
	var bands := 24
	for i in bands:
		var t := float(i) / float(bands - 1)
		var color := Palette.SKY_TOP.lerp(Palette.SKY_MID, clampf(t * 1.25, 0.0, 1.0)).lerp(Palette.SKY_LOW, clampf((t - 0.42) * 1.5, 0.0, 1.0))
		if silhouette > 0.02:
			color = color.lerp(Color(0.98, 0.94, 0.78, 1.0), clampf(silhouette * 0.95, 0.0, 0.92))
		var y := 1080.0 * float(i) / float(bands)
		draw_rect(Rect2(0.0, y, 1920.0, 1080.0 / float(bands) + 1.0), color)


func _draw_moon() -> void:
	var at := Vector2(1480.0, 168.0)
	var glow := Palette.MOON_GLOW
	if silhouette > 0.02:
		glow = glow.lerp(Color.WHITE, silhouette)
	draw_circle(at, 118.0, Color(glow.r, glow.g, glow.b, 0.16 + silhouette * 0.2))
	draw_circle(at, 78.0, Color(glow.r, glow.g, glow.b, 0.22))
	var disc := Palette.MOON if silhouette < 0.25 else Color(1.0, 0.98, 0.90, 1.0)
	draw_circle(at, 62.0, disc)
	draw_arc(at, 62.0, 0.0, TAU, 36, _ink(), 3.4, true)
	if silhouette < 0.25:
		draw_circle(at + Vector2(-16.0, -8.0), 10.0, Color(0.86, 0.78, 0.52, 0.35))
		draw_circle(at + Vector2(18.0, 12.0), 7.0, Color(0.86, 0.78, 0.52, 0.28))


func _draw_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i in 48:
		var at := Vector2(rng.randf_range(24.0, 1890.0), rng.randf_range(18.0, 360.0))
		if at.distance_to(Vector2(1480.0, 168.0)) < 90.0:
			continue
		var twinkle := 0.45 + 0.5 * (0.5 + 0.5 * sin(clock * 1.6 + float(i)))
		var size := 1.4 + rng.randf() * 1.8
		draw_circle(at, size, Color(Palette.MOON.r, Palette.MOON.g, Palette.MOON.b, twinkle * (1.0 - silhouette * 0.7)))


func _draw_far_trees() -> void:
	var bases: Array[Vector2] = [
		Vector2(80.0, 620.0), Vector2(180.0, 640.0), Vector2(300.0, 610.0),
		Vector2(1620.0, 630.0), Vector2(1740.0, 608.0), Vector2(1860.0, 642.0),
	]
	for i in bases.size():
		_draw_tree(bases[i], 70.0 + float(i % 3) * 16.0)


func _draw_tree(base: Vector2, height: float) -> void:
	var trunk := Rect2(base.x - 8.0, base.y - height * 0.35, 16.0, height * 0.35)
	draw_rect(trunk, _fill(Palette.TREE))
	draw_rect(trunk, _ink(), false, 2.4)
	var canopy := PackedVector2Array([
		base + Vector2(0.0, -height),
		base + Vector2(38.0, -height * 0.42),
		base + Vector2(22.0, -height * 0.28),
		base + Vector2(-22.0, -height * 0.28),
		base + Vector2(-38.0, -height * 0.42),
	])
	draw_colored_polygon(canopy, _fill(Palette.TREE))
	var loop := canopy.duplicate()
	loop.append(canopy[0])
	draw_polyline(loop, _ink(), 2.6, true)


func _draw_hill() -> void:
	var hill := PackedVector2Array([
		Vector2(0.0, 700.0),
		Vector2(280.0, 640.0),
		Vector2(640.0, 690.0),
		Vector2(980.0, 620.0),
		Vector2(1320.0, 680.0),
		Vector2(1680.0, 640.0),
		Vector2(1920.0, 700.0),
		Vector2(1920.0, 1080.0),
		Vector2(0.0, 1080.0),
	])
	draw_colored_polygon(hill, _fill(Palette.HILL))
	draw_polyline(PackedVector2Array([
		Vector2(0.0, 700.0), Vector2(280.0, 640.0), Vector2(640.0, 690.0),
		Vector2(980.0, 620.0), Vector2(1320.0, 680.0), Vector2(1680.0, 640.0), Vector2(1920.0, 700.0),
	]), _fill(Palette.HILL_RIM), 4.0, true)
	draw_rect(Rect2(0.0, 860.0, 1920.0, 220.0), _fill(Palette.GRASS))


func _draw_graveyard() -> void:
	var stones: Array[Vector2] = [
		Vector2(220.0, 860.0), Vector2(310.0, 890.0), Vector2(400.0, 850.0),
		Vector2(1520.0, 870.0), Vector2(1620.0, 900.0), Vector2(1720.0, 848.0),
	]
	for i in stones.size():
		_draw_tomb(stones[i], 34.0 + float(i % 3) * 6.0)


func _draw_tomb(at: Vector2, height: float) -> void:
	var body := Rect2(at.x - 16.0, at.y - height, 32.0, height)
	draw_rect(body, _fill(Palette.TOMB))
	draw_rect(body, _ink(), false, 2.4)
	draw_circle(Vector2(at.x, at.y - height), 16.0, _fill(Palette.TOMB))
	draw_arc(Vector2(at.x, at.y - height), 16.0, PI, TAU, 12, _ink(), 2.4, true)
	draw_line(Vector2(at.x, at.y - height + 10.0), Vector2(at.x, at.y - 12.0), _fill(Palette.TOMB_INK), 2.0, true)
	draw_line(Vector2(at.x - 7.0, at.y - height + 22.0), Vector2(at.x + 7.0, at.y - height + 22.0), _fill(Palette.TOMB_INK), 2.0, true)


func _draw_mansion() -> void:
	var body := Rect2(760.0, 430.0, 400.0, 250.0)
	draw_rect(body, _fill(Palette.MANSION))
	draw_rect(body, _ink(), false, 3.4)
	var roof := PackedVector2Array([
		Vector2(740.0, 438.0), Vector2(960.0, 300.0), Vector2(1180.0, 438.0),
	])
	draw_colored_polygon(roof, _fill(Color("24182E")))
	var roof_loop := roof.duplicate()
	roof_loop.append(roof[0])
	draw_polyline(roof_loop, _ink(), 3.4, true)
	draw_rect(Rect2(948.0, 248.0, 24.0, 60.0), _fill(Palette.MANSION))
	draw_rect(Rect2(948.0, 248.0, 24.0, 60.0), _ink(), false, 2.4)
	var windows: Array[Vector2] = [
		Vector2(820.0, 490.0), Vector2(900.0, 490.0), Vector2(1020.0, 490.0), Vector2(1100.0, 490.0),
		Vector2(820.0, 580.0), Vector2(1100.0, 580.0),
	]
	for at in windows:
		var glow := _fill(Palette.WINDOW)
		if silhouette > 0.2:
			glow = Color(0.08, 0.06, 0.1, 1.0)
		draw_rect(Rect2(at.x, at.y, 36.0, 48.0), glow)
		draw_rect(Rect2(at.x, at.y, 36.0, 48.0), _ink(), false, 2.2)
	var door := Rect2(930.0, 590.0, 60.0, 90.0)
	draw_rect(door, _fill(Color("2A1C22")))
	draw_rect(door, _ink(), false, 2.6)
	draw_circle(Vector2(978.0, 638.0), 4.0, _fill(Palette.WINDOW_HOT))
	var rail := Rect2(740.0, 668.0, 440.0, 14.0)
	draw_rect(rail, _fill(Color("3A2A28")))
	draw_rect(rail, _ink(), false, 2.2)


func _draw_foreground() -> void:
	draw_rect(Rect2(0.0, 1000.0, 1920.0, 80.0), _fill(Color("1A2830")))
	draw_line(Vector2(0.0, 1000.0), Vector2(1920.0, 1000.0), _ink(), 3.0, true)
