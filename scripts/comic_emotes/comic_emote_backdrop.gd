extends Node2D
class_name ComicEmoteBackdrop

## Moonlit comic rooftop for the taunt-wheel demo. Bright inks, no grimdark.

const Ink := preload("res://scripts/comic_emotes/comic_emote_ink.gd")

var clock: float = 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	_draw_sky()
	_draw_moon()
	_draw_stars()
	_draw_mansion()
	_draw_roof()
	_draw_banner()


func _draw_sky() -> void:
	var bands := 20
	for i in bands:
		var t := float(i) / float(bands - 1)
		var color := Color("2A1848").lerp(Color("4A2A6A"), t).lerp(Color("F08A24"), clampf((t - 0.72) * 1.4, 0.0, 0.35))
		var y := 1080.0 * float(i) / float(bands)
		draw_rect(Rect2(0.0, y, 1920.0, 1080.0 / float(bands) + 1.0), color)


func _draw_moon() -> void:
	var at := Vector2(1580, 150)
	draw_circle(at, 108.0, Color(Ink.MOON.r, Ink.MOON.g, Ink.MOON.b, 0.16))
	draw_circle(at, 70.0, Ink.MOON)
	draw_arc(at, 70.0, 0.0, TAU, 36, Ink.INK, 5.0, true)
	draw_circle(at + Vector2(-18, -10), 10.0, Color(0.86, 0.74, 0.42, 0.35))
	draw_circle(at + Vector2(16, 14), 7.0, Color(0.86, 0.74, 0.42, 0.28))


func _draw_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	for i in 42:
		var at := Vector2(rng.randf_range(30.0, 1880.0), rng.randf_range(20.0, 340.0))
		if at.distance_to(Vector2(1580, 150)) < 96.0:
			continue
		var twinkle := 0.45 + 0.5 * (0.5 + 0.5 * sin(clock * 1.7 + float(i)))
		draw_circle(at, 1.6 + rng.randf() * 1.6, Color(Ink.CREAM.r, Ink.CREAM.g, Ink.CREAM.b, twinkle))


func _draw_mansion() -> void:
	var body := PackedVector2Array([
		Vector2(430, 800), Vector2(430, 430), Vector2(560, 340), Vector2(700, 430),
		Vector2(700, 380), Vector2(860, 290), Vector2(1020, 380), Vector2(1020, 430),
		Vector2(1160, 350), Vector2(1290, 430), Vector2(1290, 800),
	])
	draw_colored_polygon(_inflate_poly(body, Vector2(860, 460), 8.0), Ink.INK)
	draw_colored_polygon(body, Color("3A2154"))
	_window(Vector2(520, 520))
	_window(Vector2(620, 520))
	_window(Vector2(820, 480))
	_window(Vector2(940, 480))
	_window(Vector2(1100, 520))
	_window(Vector2(1200, 520))
	draw_rect(Rect2(900, 620, 70, 100), Ink.INK)
	draw_rect(Rect2(908, 628, 54, 92), Color("F5C542"))


func _window(at: Vector2) -> void:
	draw_rect(Rect2(at, Vector2(46, 58)), Ink.INK)
	draw_rect(Rect2(at + Vector2(6, 6), Vector2(34, 46)), Color("FFE08A"))
	draw_line(at + Vector2(23, 6), at + Vector2(23, 52), Ink.INK, 3.0)
	draw_line(at + Vector2(6, 29), at + Vector2(40, 29), Ink.INK, 3.0)


func _draw_roof() -> void:
	draw_rect(Rect2(0, 800, 1920, 280), Ink.INK)
	draw_rect(Rect2(0, 812, 1920, 268), Ink.ROOF)
	draw_rect(Rect2(0, 812, 1920, 18), Ink.ROOF_LIT)
	for i in 16:
		var x := 40.0 + float(i) * 120.0
		draw_rect(Rect2(x, 838, 18, 62), Ink.INK)
		draw_rect(Rect2(x + 4, 842, 10, 54), Color("C89B54"))
	draw_rect(Rect2(0, 900, 1920, 10), Ink.INK)


func _draw_banner() -> void:
	var rect := Rect2(36, 28, 620, 78)
	Ink.draw_ink_round_rect(self, rect, Ink.PAPER, 16.0, 6.0)
	Ink.draw_halftone(self, rect.grow(-12), Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.10), 12.0, 1.6)
	var face := Ink.font()
	if face == null:
		return
	draw_string(face, Vector2(58, 78), "COMIC SQUAD CALLOUTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Ink.INK)


func _inflate_poly(pts: PackedVector2Array, mid: Vector2, amount: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		var dir: Vector2 = p - mid
		if dir.length() < 0.001:
			out.append(p)
		else:
			out.append(p + dir.normalized() * amount)
	return out
