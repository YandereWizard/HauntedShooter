extends Node2D
class_name HauntedWeatherFx

## Comic weather overlays: crimson moon, teal fog, lightning, acid rain.

const Ink := preload("res://scripts/haunted_weather/haunted_weather_ink.gd")
const Catalog := preload("res://scripts/haunted_weather/haunted_weather_catalog.gd")

var director
var sim
var clock: float = 0.0
var lantern_at: Vector2 = Vector2(1100.0, 150.0)
var roof_y: float = 136.0
var player_marks: Array = []
var enemy_marks: Array = []

var _rng := RandomNumberGenerator.new()
var _rain: Array = []
var _fog_banks: Array = []
var _clouds: Array = []


func _ready() -> void:
	z_as_relative = false
	z_index = 2400
	_rng.seed = 77
	_seed_fx()


func bind(next_director, next_sim = null) -> void:
	director = next_director
	sim = next_sim
	queue_redraw()


func tick(delta: float) -> void:
	clock += maxf(delta, 0.0)
	_sync_marks()
	_tick_rain(delta)
	_tick_fog(delta)
	queue_redraw()


func _process(delta: float) -> void:
	tick(delta)


func _draw() -> void:
	if director == null:
		return
	var id: String = director.shift_id
	if director.phase == director.Phase.IDLE:
		return
	var fade := 1.0
	if director.phase == director.Phase.TELEGRAPH:
		fade = 0.45
	elif director.phase == director.Phase.TEARDOWN:
		fade = clampf(director.phase_left / 0.45, 0.0, 1.0)
	match id:
		Catalog.BLOOD_MOON:
			_draw_blood_moon(fade)
		Catalog.BAYOU_FOG:
			_draw_fog(fade)
		Catalog.THUNDERBOLT:
			_draw_thunder(fade)
		Catalog.ACID_RAIN:
			_draw_acid(fade)
	_draw_shouts()
	_draw_ambush_eyes()


func _draw_blood_moon(fade: float) -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.55, 0.05, 0.10, 0.28 * fade), true)
	var moon := Vector2(470.0, 188.0)
	draw_circle(moon, 168.0, Color(0.55, 0.08, 0.12, 0.35 * fade))
	draw_circle(moon, 132.0, Color(0.86, 0.16, 0.22, 0.95 * fade))
	draw_circle(moon, 132.0, Ink.INK, false, 8.0)
	Ink.halftone(self, Rect2(moon - Vector2(132, 132), Vector2(264, 264)), Color(0.45, 0.04, 0.08, 0.45 * fade), 16.0, 3.0, clock * 10.0)
	draw_circle(moon + Vector2(-28, -22), 18.0, Color(0.55, 0.08, 0.12, 0.55 * fade))
	draw_circle(moon + Vector2(36, 18), 26.0, Color(0.55, 0.08, 0.12, 0.40 * fade))
	draw_circle(moon + Vector2(8, 48), 12.0, Color(0.55, 0.08, 0.12, 0.50 * fade))
	for cloud in _clouds:
		_draw_ink_cloud(cloud, Color(0.72, 0.12, 0.18, 0.55 * fade))


func _draw_fog(fade: float) -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.05, 0.18, 0.18, 0.42 * fade), true)
	for bank in _fog_banks:
		_draw_fog_bank(bank, fade)
	var radius: float = director.lantern_radius()
	if radius > 1.0:
		var at := lantern_at
		if player_marks.size() > 0:
			at = player_marks[0]
		draw_circle(at, radius + 18.0, Color(1.0, 0.86, 0.42, 0.10 * fade))
		draw_circle(at, radius, Color(1.0, 0.92, 0.55, 0.16 * fade))
		draw_arc(at, radius, 0.0, TAU, 48, Color(Ink.GOLD.r, Ink.GOLD.g, Ink.GOLD.b, 0.85 * fade), 5.0)
		draw_circle(at + Vector2(0, -18), 16.0, Ink.GOLD)
		draw_circle(at + Vector2(0, -18), 16.0, Ink.INK, false, 4.0)


func _draw_thunder(fade: float) -> void:
	draw_rect(Rect2(0, 0, 1920, 420), Color(0.12, 0.10, 0.22, 0.28 * fade), true)
	for cloud in _clouds:
		_draw_ink_cloud(cloud, Color(0.28, 0.26, 0.42, 0.70 * fade))
	var flash := 0.0
	for zone in director.lightning_zones:
		flash = maxf(flash, clampf(float(zone["life"]) / Catalog.LIGHTNING_LIFE, 0.0, 1.0))
		_draw_bolt(Vector2(float(zone["x"]), 40.0), Vector2(float(zone["x"]), float(zone["y"])), fade)
		var at := Vector2(float(zone["x"]), float(zone["y"]))
		draw_circle(at, float(zone["radius"]), Color(1.0, 0.92, 0.35, 0.16 * fade))
		draw_arc(at, float(zone["radius"]), 0.0, TAU, 36, Color(Ink.BOLT.r, Ink.BOLT.g, Ink.BOLT.b, 0.9 * fade), 5.0)
		Ink.halftone(self, Rect2(at - Vector2(zone["radius"], zone["radius"] * 0.45), Vector2(zone["radius"] * 2.0, zone["radius"] * 0.9)), Color(1.0, 0.9, 0.3, 0.35 * fade), 14.0, 2.2)
	if flash > 0.05:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(1.0, 0.97, 0.75, 0.18 * flash * fade), true)
	for mark in enemy_marks:
		if director.revealed_ids.has(int(mark.get("id", -1))):
			var at: Vector2 = mark["pos"]
			draw_circle(at, 28.0, Color(1.0, 0.95, 0.55, 0.35 * fade))
			draw_arc(at, 32.0, 0.0, TAU, 20, Ink.BOLT, 3.0)


func _draw_acid(fade: float) -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.18, 0.32, 0.05, 0.16 * fade), true)
	for cloud in _clouds:
		_draw_ink_cloud(cloud, Color(0.42, 0.62, 0.12, 0.62 * fade))
	for streak in _rain:
		var a := Vector2(float(streak["x"]), float(streak["y"]))
		var b := a + Vector2(10.0, float(streak["len"]))
		draw_line(a, b, Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.85 * fade), float(streak["width"]) + 2.2)
		draw_line(a, b, Color(Ink.ACID.r, Ink.ACID.g, Ink.ACID.b, 0.95 * fade), float(streak["width"]))
	for puddle in director.puddles:
		var at := Vector2(float(puddle["x"]), float(puddle["y"]))
		var rx := float(puddle["radius"])
		var ry := rx * 0.42
		draw_colored_polygon(_ellipse(at, rx + 6.0, ry + 4.0), Ink.INK)
		draw_colored_polygon(_ellipse(at, rx, ry), Color(Ink.ACID.r, Ink.ACID.g, Ink.ACID.b, 0.78 * fade))
		Ink.halftone(self, Rect2(at - Vector2(rx, ry), Vector2(rx * 2.0, ry * 2.0)), Color(0.35, 0.7, 0.08, 0.45 * fade), 11.0, 1.8, clock * 8.0)
		draw_circle(at + Vector2(-10, -4), 5.0, Color(0.9, 1.0, 0.55, 0.8 * fade))


func _draw_shouts() -> void:
	for shout in director.shouts:
		var life := clampf(float(shout["life"]) / 0.85, 0.0, 1.0)
		var at := Vector2(float(shout["x"]), float(shout["y"]) - (1.0 - life) * 28.0)
		var color: Color = shout.get("color", Ink.GOLD)
		Ink.speech_burst(self, at, 62.0 + (1.0 - life) * 10.0, color, clock)
		Ink.outlined_text(self, str(shout["text"]), at + Vector2(-78.0, 8.0), 22, Ink.INK, Ink.CREAM, 0, HORIZONTAL_ALIGNMENT_CENTER, 156.0)


func _draw_ambush_eyes() -> void:
	if director.ambush_marks.is_empty():
		return
	for mark in director.ambush_marks:
		var blink := 0.55 + 0.45 * sin(clock * 10.0)
		Ink.comic_eye(self, Vector2(float(mark["x"]), float(mark["y"]) - 36.0), 1.15, Ink.TEAL, blink)


func _draw_ink_cloud(cloud: Dictionary, fill: Color) -> void:
	var at := Vector2(float(cloud["x"]), float(cloud["y"]))
	var s := float(cloud["s"])
	draw_circle(at, 46.0 * s, Ink.INK)
	draw_circle(at + Vector2(38, 8) * s, 34.0 * s, Ink.INK)
	draw_circle(at + Vector2(-34, 10) * s, 30.0 * s, Ink.INK)
	draw_circle(at, 40.0 * s, fill)
	draw_circle(at + Vector2(38, 8) * s, 28.0 * s, fill)
	draw_circle(at + Vector2(-34, 10) * s, 24.0 * s, fill)
	Ink.halftone(self, Rect2(at - Vector2(50, 30) * s, Vector2(110, 60) * s), Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.18), 12.0, 1.8)


func _draw_fog_bank(bank: Dictionary, fade: float) -> void:
	var at := Vector2(float(bank["x"]), float(bank["y"]))
	var s := float(bank["s"])
	var fill := Color(Ink.TEAL.r, Ink.TEAL.g, Ink.TEAL.b, 0.38 * fade)
	draw_circle(at, 90.0 * s, Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.55 * fade))
	draw_circle(at + Vector2(70, 12) * s, 70.0 * s, Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.50 * fade))
	draw_circle(at, 80.0 * s, fill)
	draw_circle(at + Vector2(70, 12) * s, 62.0 * s, fill)
	Ink.halftone(self, Rect2(at - Vector2(90, 40) * s, Vector2(200, 90) * s), Color(0.08, 0.28, 0.26, 0.35 * fade), 15.0, 2.4, clock * 6.0)


func _draw_bolt(from: Vector2, to: Vector2, fade: float) -> void:
	var pts := PackedVector2Array()
	pts.append(from)
	var steps := 7
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var p := from.lerp(to, t)
		p.x += sin(clock * 20.0 + float(i) * 1.7) * 18.0
		pts.append(p)
	pts.append(to)
	for i in pts.size() - 1:
		draw_line(pts[i], pts[i + 1], Ink.INK, 10.0)
	for i in pts.size() - 1:
		draw_line(pts[i], pts[i + 1], Color(Ink.BOLT.r, Ink.BOLT.g, Ink.BOLT.b, fade), 5.0)


func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in 18:
		var angle := TAU * float(i) / 18.0
		poly.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	return poly


func _seed_fx() -> void:
	_rain.clear()
	_fog_banks.clear()
	_clouds.clear()
	for i in 70:
		_rain.append({
			"x": _rng.randf_range(-40.0, 1960.0),
			"y": _rng.randf_range(-80.0, 1080.0),
			"len": _rng.randf_range(22.0, 42.0),
			"speed": _rng.randf_range(720.0, 1120.0),
			"width": _rng.randf_range(2.2, 3.8),
		})
	for i in 7:
		_fog_banks.append({
			"x": _rng.randf_range(-40.0, 1800.0),
			"y": _rng.randf_range(520.0, 980.0),
			"s": _rng.randf_range(0.8, 1.5),
			"speed": _rng.randf_range(18.0, 42.0),
		})
	for i in 5:
		_clouds.append({
			"x": 180.0 + float(i) * 360.0,
			"y": 78.0 + float(i % 2) * 28.0,
			"s": 1.0 + float(i % 3) * 0.12,
		})


func _tick_rain(delta: float) -> void:
	for streak in _rain:
		streak["y"] = float(streak["y"]) + float(streak["speed"]) * delta
		streak["x"] = float(streak["x"]) + 90.0 * delta
		if float(streak["y"]) > 1100.0:
			streak["y"] = _rng.randf_range(-80.0, -10.0)
			streak["x"] = _rng.randf_range(-40.0, 1960.0)


func _tick_fog(delta: float) -> void:
	for bank in _fog_banks:
		bank["x"] = float(bank["x"]) + float(bank["speed"]) * delta
		if float(bank["x"]) > 2040.0:
			bank["x"] = -120.0


func _sync_marks() -> void:
	player_marks.clear()
	enemy_marks.clear()
	if sim == null:
		return
	for player in sim.players:
		player_marks.append(Vector2(player.x, roof_y))
	if player_marks.size() > 0:
		lantern_at = player_marks[0]
	for enemy in sim.enemies:
		if enemy.hp > 0.0:
			enemy_marks.append({"id": enemy.id, "pos": Vector2(enemy.x, enemy.y)})
