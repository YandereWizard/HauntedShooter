extends RefCounted
class_name BossRushInk

## Drawn comic chrome for the Boss Rush ladder: halftone paper, ink medallions,
## crown stamps, and perk-card illustrations.

const ComicInk := preload("res://scripts/codex/comic_ink.gd")

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const CREAM := Color("FFF4D6")
const CHERRY := Color("E23D3D")
const PUMPKIN := Color("F08A24")
const GOLD := Color("F5C542")
const TEAL := Color("2EC4B6")
const VIOLET := Color("7B4DFF")
const MOSS := Color("3FAE5A")
const GREEN := Color("2FBF5A")
const RED := Color("E23D3D")
const NIGHT := Color("24182C")


static func tone_color(tone: String) -> Color:
	if tone == "GREEN":
		return GREEN
	if tone == "RED":
		return RED
	return Color("6B4A28")


static func draw_halftone(canvas: CanvasItem, rect: Rect2, ink: Color = Color(0.10, 0.06, 0.04, 0.16), step: float = 14.0) -> void:
	var y := rect.position.y + 4.0
	var row := 0
	while y < rect.end.y:
		var x := rect.position.x + (6.0 if row % 2 == 0 else 13.0)
		while x < rect.end.x:
			var wobble := 1.4 + 0.7 * sin(x * 0.07 + y * 0.05)
			canvas.draw_circle(Vector2(x, y), wobble, ink)
			x += step
		y += step
		row += 1


static func draw_ink_rect(canvas: CanvasItem, rect: Rect2, fill: Color, border: float = 7.0) -> void:
	canvas.draw_rect(rect.grow(4.0), Color(0.10, 0.06, 0.04, 0.35), true)
	canvas.draw_rect(rect, fill, true)
	canvas.draw_rect(rect, INK, false, border)


static func draw_burst(canvas: CanvasItem, center: Vector2, radius: float, fill: Color, spikes: int = 12) -> void:
	var poly := PackedVector2Array()
	for i in spikes * 2:
		var ang := -PI * 0.5 + TAU * float(i) / float(spikes * 2)
		var r := radius if i % 2 == 0 else radius * 0.62
		poly.append(center + Vector2(cos(ang), sin(ang)) * r)
	canvas.draw_colored_polygon(poly, INK)
	var inner := PackedVector2Array()
	for i in spikes * 2:
		var ang := -PI * 0.5 + TAU * float(i) / float(spikes * 2)
		var r := (radius - 6.0) if i % 2 == 0 else radius * 0.52
		inner.append(center + Vector2(cos(ang), sin(ang)) * r)
	canvas.draw_colored_polygon(inner, fill)


static func draw_crown(canvas: CanvasItem, center: Vector2, scale: float = 1.0) -> void:
	var s := scale
	var pts := PackedVector2Array([
		center + Vector2(-16, 8) * s,
		center + Vector2(-16, -2) * s,
		center + Vector2(-8, 4) * s,
		center + Vector2(0, -12) * s,
		center + Vector2(8, 4) * s,
		center + Vector2(16, -2) * s,
		center + Vector2(16, 8) * s,
	])
	canvas.draw_colored_polygon(pts, INK)
	var inner := PackedVector2Array([
		center + Vector2(-13, 6) * s,
		center + Vector2(-13, 0) * s,
		center + Vector2(-8, 4) * s,
		center + Vector2(0, -8) * s,
		center + Vector2(8, 4) * s,
		center + Vector2(13, 0) * s,
		center + Vector2(13, 6) * s,
	])
	canvas.draw_colored_polygon(inner, GOLD)
	canvas.draw_circle(center + Vector2(0, -12) * s, 2.6 * s, CHERRY)
	canvas.draw_circle(center + Vector2(-16, -2) * s, 2.2 * s, TEAL)
	canvas.draw_circle(center + Vector2(16, -2) * s, 2.2 * s, TEAL)


static func draw_boss(canvas: CanvasItem, boss_id: String, center: Vector2, radius: float) -> void:
	canvas.draw_circle(center + Vector2(5, 6), radius, Color(0.10, 0.06, 0.04, 0.35))
	canvas.draw_circle(center, radius, INK)
	canvas.draw_circle(center, radius - 7.0, CREAM)
	match boss_id:
		"rindwalker":
			_draw_rindwalker(canvas, center, radius)
		"choirless_bishop":
			_draw_bishop(canvas, center, radius)
		"crypt_warden":
			_draw_warden(canvas, center, radius)
		"phantom_locomotive":
			_draw_loco(canvas, center, radius)
		"pumpkin_sovereign":
			_draw_sovereign(canvas, center, radius)
		_:
			canvas.draw_circle(center, radius * 0.35, PUMPKIN)


static func draw_perk_icon(canvas: CanvasItem, icon: String, center: Vector2, radius: float) -> void:
	canvas.draw_circle(center, radius, INK)
	canvas.draw_circle(center, maxf(8.0, radius - 6.0), CREAM)
	var s := radius / 78.0
	canvas.draw_set_transform(center, 0.0, Vector2(s, s))
	match icon:
		"fire_rate":
			_icon_fire_rate(canvas, Vector2.ZERO, 78.0)
		"vampiric":
			_icon_vampiric(canvas, Vector2.ZERO, 78.0)
		"reload":
			_icon_reload(canvas, Vector2.ZERO, 78.0)
		"cursed_crit":
			_icon_crit(canvas, Vector2.ZERO, 78.0)
		"medkit":
			_icon_medkit(canvas, Vector2.ZERO, 78.0)
		"turbo_dash":
			_icon_dash(canvas, Vector2.ZERO, 78.0)
		_:
			canvas.draw_circle(Vector2.ZERO, 22.0, GOLD)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_rindwalker(canvas: CanvasItem, c: Vector2, r: float) -> void:
	var body := r * 0.52
	canvas.draw_circle(c + Vector2(0, 6), body + 4.0, INK)
	canvas.draw_circle(c + Vector2(0, 6), body, PUMPKIN)
	canvas.draw_arc(c + Vector2(0, 6), body * 0.72, 0.2, PI - 0.2, 16, Color("C45A12"), 4.0, true)
	_eye_triangle(canvas, c + Vector2(-14, -2), 9.0)
	_eye_triangle(canvas, c + Vector2(14, -2), 9.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-18, 16),
		c + Vector2(18, 16),
		c + Vector2(10, 28),
		c + Vector2(-10, 28),
	]), INK)
	canvas.draw_rect(Rect2(c + Vector2(-5, -body - 10), Vector2(10, 16)), INK, true)
	canvas.draw_circle(c + Vector2(0, -body - 12), 7.0, MOSS)
	canvas.draw_circle(c + Vector2(10, -body - 4), 5.0, Color("F5C542"))


static func _draw_bishop(canvas: CanvasItem, c: Vector2, r: float) -> void:
	var mitre := PackedVector2Array([
		c + Vector2(0, -r * 0.72),
		c + Vector2(r * 0.34, -r * 0.18),
		c + Vector2(-r * 0.34, -r * 0.18),
	])
	canvas.draw_colored_polygon(mitre, INK)
	var mitre_in := PackedVector2Array([
		c + Vector2(0, -r * 0.62),
		c + Vector2(r * 0.24, -r * 0.20),
		c + Vector2(-r * 0.24, -r * 0.20),
	])
	canvas.draw_colored_polygon(mitre_in, TEAL)
	canvas.draw_circle(c + Vector2(0, 8), r * 0.34, INK)
	canvas.draw_circle(c + Vector2(0, 8), r * 0.28, Color("F4E2C4"))
	canvas.draw_circle(c + Vector2(-10, 4), 4.0, INK)
	canvas.draw_circle(c + Vector2(10, 4), 4.0, INK)
	canvas.draw_rect(Rect2(c + Vector2(-16, 18), Vector2(32, 8)), INK, true)
	canvas.draw_rect(Rect2(c + Vector2(-22, 28), Vector2(44, 18)), INK, true)
	canvas.draw_rect(Rect2(c + Vector2(-18, 30), Vector2(36, 12)), VIOLET, true)
	canvas.draw_circle(c + Vector2(-28, -8), 6.0, GOLD)
	canvas.draw_circle(c + Vector2(28, -8), 6.0, GOLD)


static func _draw_warden(canvas: CanvasItem, c: Vector2, r: float) -> void:
	canvas.draw_rect(Rect2(c + Vector2(-28, -30), Vector2(56, 62)), INK, true)
	canvas.draw_rect(Rect2(c + Vector2(-22, -24), Vector2(44, 50)), Color("8A8F86"), true)
	canvas.draw_rect(Rect2(c + Vector2(-26, -38), Vector2(52, 16)), INK, true)
	canvas.draw_rect(Rect2(c + Vector2(-20, -34), Vector2(40, 10)), Color("6E746C"), true)
	canvas.draw_circle(c + Vector2(-10, -6), 5.0, TEAL)
	canvas.draw_circle(c + Vector2(10, -6), 5.0, TEAL)
	canvas.draw_rect(Rect2(c + Vector2(-6, 8), Vector2(12, 18)), INK, true)
	canvas.draw_circle(c + Vector2(0, 12), 5.0, GOLD)
	canvas.draw_circle(c + Vector2(-18, 22), 5.0, MOSS)
	canvas.draw_circle(c + Vector2(16, 18), 4.0, MOSS)


static func _draw_loco(canvas: CanvasItem, c: Vector2, r: float) -> void:
	canvas.draw_rect(Rect2(c + Vector2(-34, -8), Vector2(68, 28)), INK, true)
	canvas.draw_rect(Rect2(c + Vector2(-30, -4), Vector2(60, 20)), Color("D94A3A"), true)
	canvas.draw_rect(Rect2(c + Vector2(-8, -28), Vector2(28, 24)), INK, true)
	canvas.draw_rect(Rect2(c + Vector2(-4, -24), Vector2(20, 16)), Color("F4E2C4"), true)
	canvas.draw_circle(c + Vector2(6, -16), 4.0, INK)
	canvas.draw_rect(Rect2(c + Vector2(-30, -26), Vector2(12, 18)), INK, true)
	canvas.draw_circle(c + Vector2(-24, -32), 7.0, Color(0.85, 0.90, 0.95, 0.85))
	canvas.draw_circle(c + Vector2(-18, -40), 5.0, Color(0.85, 0.90, 0.95, 0.55))
	canvas.draw_circle(c + Vector2(-18, 22), 10.0, INK)
	canvas.draw_circle(c + Vector2(16, 22), 10.0, INK)
	canvas.draw_circle(c + Vector2(-18, 22), 5.0, GOLD)
	canvas.draw_circle(c + Vector2(16, 22), 5.0, GOLD)
	var cow := PackedVector2Array([
		c + Vector2(30, 4),
		c + Vector2(44, 18),
		c + Vector2(30, 18),
	])
	canvas.draw_colored_polygon(cow, INK)


static func _draw_sovereign(canvas: CanvasItem, c: Vector2, r: float) -> void:
	var cape := PackedVector2Array([
		c + Vector2(-36, 8),
		c + Vector2(-22, 38),
		c + Vector2(22, 38),
		c + Vector2(36, 8),
	])
	canvas.draw_colored_polygon(cape, INK)
	var cape_in := PackedVector2Array([
		c + Vector2(-30, 10),
		c + Vector2(-18, 34),
		c + Vector2(18, 34),
		c + Vector2(30, 10),
	])
	canvas.draw_colored_polygon(cape_in, Color("8E241C"))
	canvas.draw_circle(c + Vector2(0, 4), r * 0.42, INK)
	canvas.draw_circle(c + Vector2(0, 4), r * 0.36, PUMPKIN)
	_eye_triangle(canvas, c + Vector2(-12, 0), 8.0)
	_eye_triangle(canvas, c + Vector2(12, 0), 8.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-14, 14),
		c + Vector2(14, 14),
		c + Vector2(8, 26),
		c + Vector2(-8, 26),
	]), INK)
	draw_crown(canvas, c + Vector2(0, -r * 0.42), 1.05)


static func _eye_triangle(canvas: CanvasItem, at: Vector2, size: float) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		at + Vector2(0, -size),
		at + Vector2(size * 0.8, size * 0.6),
		at + Vector2(-size * 0.8, size * 0.6),
	]), INK)


static func _icon_fire_rate(canvas: CanvasItem, c: Vector2, r: float) -> void:
	canvas.draw_rect(Rect2(c + Vector2(-8, -6), Vector2(28, 12)), INK, true)
	canvas.draw_rect(Rect2(c + Vector2(-4, -3), Vector2(20, 6)), Color("C9B48A"), true)
	canvas.draw_circle(c + Vector2(-16, 0), 10.0, INK)
	canvas.draw_circle(c + Vector2(-16, 0), 6.0, CHERRY)
	for i in 3:
		var y := -16.0 + float(i) * 14.0
		canvas.draw_line(c + Vector2(18, y), c + Vector2(30, y - 4), GOLD, 3.0, true)


static func _icon_vampiric(canvas: CanvasItem, c: Vector2, r: float) -> void:
	canvas.draw_circle(c + Vector2(0, 4), 16.0, INK)
	canvas.draw_circle(c + Vector2(0, 4), 12.0, VIOLET)
	canvas.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-8, 8),
		c + Vector2(-4, 20),
		c + Vector2(0, 8),
	]), CREAM)
	canvas.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, 8),
		c + Vector2(4, 20),
		c + Vector2(8, 8),
	]), CREAM)
	canvas.draw_circle(c + Vector2(10, -10), 5.0, CHERRY)


static func _icon_reload(canvas: CanvasItem, c: Vector2, r: float) -> void:
	canvas.draw_arc(c, 18.0, 0.4, TAU - 0.6, 20, INK, 6.0, true)
	canvas.draw_arc(c, 18.0, 0.4, TAU - 0.6, 20, TEAL, 3.0, true)
	canvas.draw_colored_polygon(PackedVector2Array([
		c + Vector2(16, -10),
		c + Vector2(26, -2),
		c + Vector2(12, 2),
	]), INK)
	canvas.draw_circle(c, 7.0, GOLD)


static func _icon_crit(canvas: CanvasItem, c: Vector2, r: float) -> void:
	draw_burst(canvas, c, 24.0, GOLD, 8)
	canvas.draw_circle(c, 7.0, CHERRY)
	canvas.draw_line(c + Vector2(-10, -10), c + Vector2(10, 10), INK, 3.0, true)


static func _icon_medkit(canvas: CanvasItem, c: Vector2, r: float) -> void:
	canvas.draw_rect(Rect2(c + Vector2(-18, -14), Vector2(36, 28)), INK, true)
	canvas.draw_rect(Rect2(c + Vector2(-14, -10), Vector2(28, 20)), MOSS, true)
	canvas.draw_rect(Rect2(c + Vector2(-4, -8), Vector2(8, 16)), CREAM, true)
	canvas.draw_rect(Rect2(c + Vector2(-10, -2), Vector2(20, 8)), CREAM, true)
	canvas.draw_circle(c + Vector2(16, -16), 8.0, TEAL)


static func _icon_dash(canvas: CanvasItem, c: Vector2, r: float) -> void:
	for i in 3:
		var y := -12.0 + float(i) * 12.0
		canvas.draw_line(c + Vector2(-26, y), c + Vector2(-6, y), PUMPKIN, 4.0, true)
	canvas.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-4, -16),
		c + Vector2(22, 0),
		c + Vector2(-4, 16),
		c + Vector2(4, 0),
	]), INK)
	canvas.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -10),
		c + Vector2(16, 0),
		c + Vector2(0, 10),
		c + Vector2(4, 0),
	]), GOLD)
