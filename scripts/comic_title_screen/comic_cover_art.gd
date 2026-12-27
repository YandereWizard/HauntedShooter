extends Control
class_name ComicCoverArt

## Full-bleed ISSUE #1 cover: cream/ink border, price box, barcode,
## halftone lightning sky, haunted house, and four hunter silhouettes.

const Ink := preload("res://scripts/comic_title_screen/comic_title_ink.gd")

var clock: float = 0.0
var flash: float = 0.0
var strike_count: int = 0
var bolt_seed: int = 17
var next_strike: float = 1.15
var auto_strike: bool = true

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ink.fill_rect(self)
	_rng.seed = 41
	set_process(true)


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	clock += delta
	flash = maxf(flash - delta * 3.4, 0.0)
	if auto_strike:
		next_strike -= delta
		if next_strike <= 0.0:
			cue_lightning()
	queue_redraw()


func cue_lightning(power: float = 1.0) -> void:
	flash = clampf(power, 0.35, 1.0)
	strike_count += 1
	bolt_seed = 17 + strike_count * 13
	next_strike = 1.35 + float(strike_count % 3) * 0.42
	queue_redraw()


func lightning_state() -> Dictionary:
	return {
		"clock": clock,
		"flash": flash,
		"strike_count": strike_count,
		"bolt_visible": flash > 0.18,
		"next_strike": next_strike,
		"bolt_seed": bolt_seed,
	}


func is_flashing() -> bool:
	return flash > 0.18


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, size)
	if full.size.x < 64.0 or full.size.y < 64.0:
		return
	draw_rect(full, Ink.CREAM, true)
	var art := Rect2(Vector2(28.0, 28.0), size - Vector2(56.0, 56.0))
	_draw_sky(art)
	_draw_halftone(art)
	_draw_moon(art)
	_draw_lightning(art)
	_draw_hill(art)
	_draw_trees(art)
	_draw_house(art)
	_draw_hunters(art)
	_draw_title(art)
	_draw_price_box(art)
	_draw_barcode(art)
	_draw_border(art)


func _draw_sky(art: Rect2) -> void:
	var bands := 28
	for i in bands:
		var t := float(i) / float(bands - 1)
		var color := Ink.SKY_TOP.lerp(Ink.SKY_MID, clampf(t * 1.2, 0.0, 1.0)).lerp(Ink.SKY_LOW, clampf((t - 0.45) * 1.6, 0.0, 1.0))
		if flash > 0.02:
			color = color.lerp(Color(0.98, 0.94, 0.78, 1.0), clampf(flash * 0.72, 0.0, 0.78))
		var y := art.position.y + art.size.y * float(i) / float(bands)
		draw_rect(Rect2(art.position.x, y, art.size.x, art.size.y / float(bands) + 1.0), color)


func _draw_halftone(art: Rect2) -> void:
	var sky := Rect2(art.position, Vector2(art.size.x, art.size.y * 0.62))
	var pulse := 0.10 + 0.06 * (0.5 + 0.5 * sin(clock * 1.7))
	Ink.halftone(self, sky, Color(Ink.GOLD.r, Ink.GOLD.g, Ink.GOLD.b, pulse + flash * 0.18), 18.0, 2.5 + flash * 1.1, fmod(clock * 6.0, 18.0))
	Ink.halftone(self, sky.grow(-10.0), Color(Ink.CHERRY.r, Ink.CHERRY.g, Ink.CHERRY.b, 0.07 + flash * 0.10), 26.0, 1.8, 8.0)


func _draw_moon(art: Rect2) -> void:
	var at := art.position + Vector2(art.size.x * 0.72, art.size.y * 0.16)
	draw_circle(at, 92.0, Color(Ink.MOON.r, Ink.MOON.g, Ink.MOON.b, 0.16 + flash * 0.18))
	draw_circle(at, 58.0, Ink.MOON if flash < 0.35 else Color.WHITE)
	draw_arc(at, 58.0, 0.0, TAU, 36, Ink.INK, 4.0, true)
	draw_circle(at + Vector2(-14.0, -8.0), 9.0, Color(0.86, 0.78, 0.52, 0.35))
	draw_circle(at + Vector2(16.0, 12.0), 6.0, Color(0.86, 0.78, 0.52, 0.28))


func _draw_lightning(art: Rect2) -> void:
	if flash <= 0.04:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = bolt_seed
	var start := art.position + Vector2(art.size.x * 0.58 + rng.randf_range(-40.0, 40.0), 18.0)
	var points := PackedVector2Array([start])
	var cursor := start
	for i in 7:
		cursor += Vector2(rng.randf_range(-46.0, 28.0), art.size.y * 0.07)
		points.append(cursor)
	var glow := Color(Ink.LIGHTNING.r, Ink.LIGHTNING.g, Ink.LIGHTNING.b, 0.35 + flash * 0.5)
	draw_polyline(points, glow, 16.0 + flash * 10.0, true)
	draw_polyline(points, Ink.LIGHTNING, 7.0 + flash * 4.0, true)
	draw_polyline(points, Ink.LIGHTNING_CORE, 2.6, true)
	if points.size() > 4:
		var branch := PackedVector2Array([
			points[3],
			points[3] + Vector2(rng.randf_range(40.0, 90.0), rng.randf_range(30.0, 70.0)),
			points[3] + Vector2(rng.randf_range(70.0, 130.0), rng.randf_range(70.0, 120.0)),
		])
		draw_polyline(branch, Ink.LIGHTNING, 4.0, true)
		draw_polyline(branch, Ink.LIGHTNING_CORE, 1.8, true)


func _draw_hill(art: Rect2) -> void:
	var base_y := art.position.y + art.size.y * 0.62
	var hill := PackedVector2Array([
		Vector2(art.position.x, base_y + 40.0),
		Vector2(art.position.x + art.size.x * 0.18, base_y - 10.0),
		Vector2(art.position.x + art.size.x * 0.40, base_y + 24.0),
		Vector2(art.position.x + art.size.x * 0.62, base_y - 18.0),
		Vector2(art.position.x + art.size.x * 0.84, base_y + 16.0),
		Vector2(art.end.x, base_y + 8.0),
		Vector2(art.end.x, art.end.y),
		Vector2(art.position.x, art.end.y),
	])
	draw_colored_polygon(hill, Ink.HILL.lerp(Color("3A3050"), flash * 0.25))
	draw_rect(Rect2(art.position.x, art.position.y + art.size.y * 0.78, art.size.x, art.size.y * 0.22), Ink.GRASS)
	draw_line(Vector2(art.position.x, art.position.y + art.size.y * 0.78), Vector2(art.end.x, art.position.y + art.size.y * 0.78), Ink.INK, 4.0, true)


func _draw_trees(art: Rect2) -> void:
	var bases: Array[Vector2] = [
		art.position + Vector2(art.size.x * 0.08, art.size.y * 0.70),
		art.position + Vector2(art.size.x * 0.16, art.size.y * 0.72),
		art.position + Vector2(art.size.x * 0.86, art.size.y * 0.71),
		art.position + Vector2(art.size.x * 0.93, art.size.y * 0.69),
	]
	for i in bases.size():
		_draw_dead_tree(bases[i], 92.0 + float(i % 3) * 18.0)


func _draw_dead_tree(base: Vector2, height: float) -> void:
	draw_line(base, base + Vector2(0.0, -height), Ink.INK, 8.0, true)
	draw_line(base + Vector2(0.0, -height * 0.55), base + Vector2(-28.0, -height * 0.78), Ink.INK, 5.0, true)
	draw_line(base + Vector2(0.0, -height * 0.62), base + Vector2(32.0, -height * 0.86), Ink.INK, 5.0, true)
	draw_line(base + Vector2(-28.0, -height * 0.78), base + Vector2(-40.0, -height * 0.70), Ink.INK, 3.4, true)


func _draw_house(art: Rect2) -> void:
	var cx := art.position.x + art.size.x * 0.42
	var ground := art.position.y + art.size.y * 0.74
	var body := Rect2(cx - 168.0, ground - 210.0, 336.0, 210.0)
	var fill := Ink.MANSION.lerp(Color("2A2038"), flash * 0.35)
	draw_rect(body.grow(6.0), Ink.INK, true)
	draw_rect(body, fill, true)
	var roof := PackedVector2Array([
		Vector2(cx - 196.0, ground - 204.0),
		Vector2(cx, ground - 332.0),
		Vector2(cx + 196.0, ground - 204.0),
	])
	draw_colored_polygon(roof, Color("24182E").lerp(Color("4A3860"), flash * 0.3))
	var roof_loop := roof.duplicate()
	roof_loop.append(roof[0])
	draw_polyline(roof_loop, Ink.INK, 5.0, true)
	draw_rect(Rect2(cx - 18.0, ground - 368.0, 28.0, 52.0), fill)
	draw_rect(Rect2(cx - 18.0, ground - 368.0, 28.0, 52.0), Ink.INK, false, 3.0)
	var left_wing := Rect2(cx - 248.0, ground - 150.0, 86.0, 150.0)
	var right_wing := Rect2(cx + 162.0, ground - 150.0, 86.0, 150.0)
	draw_rect(left_wing.grow(5.0), Ink.INK, true)
	draw_rect(left_wing, fill, true)
	draw_rect(right_wing.grow(5.0), Ink.INK, true)
	draw_rect(right_wing, fill, true)
	var windows: Array[Rect2] = [
		Rect2(cx - 132.0, ground - 176.0, 42.0, 54.0),
		Rect2(cx - 62.0, ground - 176.0, 42.0, 54.0),
		Rect2(cx + 20.0, ground - 176.0, 42.0, 54.0),
		Rect2(cx + 90.0, ground - 176.0, 42.0, 54.0),
		Rect2(cx - 132.0, ground - 96.0, 42.0, 54.0),
		Rect2(cx + 90.0, ground - 96.0, 42.0, 54.0),
		Rect2(cx - 228.0, ground - 118.0, 36.0, 46.0),
		Rect2(cx + 186.0, ground - 118.0, 36.0, 46.0),
	]
	for window in windows:
		var glow := Ink.WINDOW.lerp(Color.WHITE, flash * 0.55)
		draw_rect(window.grow(3.0), Ink.INK, true)
		draw_rect(window, glow, true)
		draw_line(window.position + Vector2(window.size.x * 0.5, 0.0), window.position + Vector2(window.size.x * 0.5, window.size.y), Ink.INK, 2.0, true)
		draw_line(window.position + Vector2(0.0, window.size.y * 0.5), window.position + Vector2(window.size.x, window.size.y * 0.5), Ink.INK, 2.0, true)
	var door := Rect2(cx - 28.0, ground - 92.0, 56.0, 92.0)
	draw_rect(door.grow(4.0), Ink.INK, true)
	draw_rect(door, Color("2A1C22"), true)
	draw_circle(Vector2(cx + 16.0, ground - 44.0), 4.0, Ink.GOLD)
	draw_rect(Rect2(cx - 188.0, ground - 18.0, 376.0, 16.0), Color("3A2A28"))
	draw_rect(Rect2(cx - 188.0, ground - 18.0, 376.0, 16.0), Ink.INK, false, 3.0)
	for i in 9:
		var x := cx - 176.0 + float(i) * 42.0
		draw_line(Vector2(x, ground - 18.0), Vector2(x, ground - 46.0), Ink.INK, 3.0, true)
	draw_line(Vector2(cx - 188.0, ground - 46.0), Vector2(cx + 188.0, ground - 46.0), Ink.INK, 3.4, true)


func _draw_hunters(art: Rect2) -> void:
	var feet_y := art.position.y + art.size.y * 0.90
	var start_x := art.position.x + art.size.x * 0.18
	for i in Ink.HUNTERS.size():
		var hunter: Dictionary = Ink.HUNTERS[i]
		var bob := sin(clock * 2.4 + float(i) * 0.7) * 4.0
		var pose := "idle" if i % 2 == 0 else "aim"
		Ink.draw_hunter(
			self,
			Vector2(start_x + float(i) * 148.0, feet_y),
			1.18,
			hunter["coat"],
			pose,
			bob
		)
		Ink.outlined_text(
			self,
			str(hunter["name"]).to_upper(),
			Vector2(start_x + float(i) * 148.0 - 70.0, feet_y + 28.0),
			16,
			Ink.CREAM,
			Ink.INK,
			5,
			HORIZONTAL_ALIGNMENT_CENTER,
			140.0
		)


func _draw_title(art: Rect2) -> void:
	Ink.starburst(self, art.position + Vector2(art.size.x * 0.40, 118.0), 168.0, 118.0, 14, Ink.CHERRY, clock * 0.15)
	Ink.outlined_text(
		self,
		"HAUNTED SHOOTER",
		Vector2(art.position.x + 70.0, art.position.y + 118.0),
		78,
		Ink.CREAM,
		Ink.INK,
		16,
		HORIZONTAL_ALIGNMENT_CENTER,
		art.size.x * 0.70
	)
	Ink.outlined_text(
		self,
		"ISSUE #1",
		Vector2(art.position.x + 70.0, art.position.y + 178.0),
		42,
		Ink.GOLD,
		Ink.INK,
		12,
		HORIZONTAL_ALIGNMENT_CENTER,
		art.size.x * 0.70
	)
	Ink.ink_rect(self, Rect2(art.position + Vector2(art.size.x * 0.22, 196.0), Vector2(art.size.x * 0.36, 36.0)), Ink.GOLD, 5.0)
	Ink.outlined_text(
		self,
		"HOLD THE HILL  ·  30 WAVES  ·  4 HUNTERS",
		Vector2(art.position.x + art.size.x * 0.22, art.position.y + 222.0),
		18,
		Ink.INK,
		Ink.INK,
		0,
		HORIZONTAL_ALIGNMENT_CENTER,
		art.size.x * 0.36
	)


func _draw_price_box(art: Rect2) -> void:
	var box := Rect2(art.position + Vector2(18.0, 18.0), Vector2(168.0, 118.0))
	Ink.ink_rect(self, box, Ink.CARD, 6.0)
	Ink.outlined_text(self, "$0.75", box.position + Vector2(12.0, 42.0), 32, Ink.CHERRY, Ink.INK, 6, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 24.0)
	Ink.outlined_text(self, "ISSUE #1", box.position + Vector2(12.0, 74.0), 20, Ink.INK, Ink.INK, 0, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 24.0)
	Ink.outlined_text(self, "OCT", box.position + Vector2(12.0, 102.0), 20, Ink.MUTED, Ink.INK, 0, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 24.0)
	draw_line(box.position + Vector2(16.0, 50.0), box.position + Vector2(box.size.x - 16.0, 50.0), Ink.INK, 2.0, true)


func _draw_barcode(art: Rect2) -> void:
	var box := Rect2(Vector2(art.position.x + 18.0, art.end.y - 118.0), Vector2(210.0, 96.0))
	Ink.ink_rect(self, box, Ink.CARD, 6.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 75
	var x := box.position.x + 14.0
	var top := box.position.y + 12.0
	while x < box.end.x - 16.0:
		var w := rng.randf_range(2.0, 6.0)
		draw_rect(Rect2(x, top, w, 52.0), Ink.INK, true)
		x += w + rng.randf_range(2.0, 5.0)
	Ink.outlined_text(self, "7 50991 00001 7", box.position + Vector2(10.0, 84.0), 14, Ink.INK, Ink.INK, 0, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 20.0)


func _draw_border(art: Rect2) -> void:
	draw_rect(art, Ink.INK, false, 10.0)
	draw_rect(art.grow(-10.0), Ink.CREAM, false, 4.0)
	draw_rect(Rect2(Vector2.ZERO, size), Ink.INK, false, 8.0)
