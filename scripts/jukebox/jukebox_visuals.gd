extends RefCounted
class_name JukeboxVisuals

## Procedural cartoon-comic drawing for the haunted jukebox cabinet,
## spinning vinyl, neon tubes, and punchy equalizer bars.

const ComicInkScript := preload("res://scripts/codex/comic_ink.gd")

const INK := Color("1A120C")
const NEON_PURPLE := Color("C45CFF")
const NEON_ORANGE := Color("FF8A1F")
const NEON_TEAL := Color("2EF0DC")
const NIGHT := Color("1A0E28")
const CABINET := Color("3A1848")
const CABINET_DEEP := Color("24102F")
const CREAM := Color("FFF4D6")
const VINYL := Color("161018")
const LABEL := Color("F08A24")


static func draw_night(canvas: CanvasItem, size: Vector2, t: float) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
	## Chunky comic moon.
	var moon := Vector2(size.x * 0.86, size.y * 0.16)
	canvas.draw_circle(moon, 78.0, Color("FFE9A0"))
	canvas.draw_arc(moon, 78.0, 0.0, TAU, 48, INK, 8.0, true)
	canvas.draw_circle(moon + Vector2(-18, -10), 12.0, Color("F0C975"))
	canvas.draw_circle(moon + Vector2(16, 14), 8.0, Color("F0C975"))
	## Paper stars.
	for i in 18:
		var px := fmod(97.0 * float(i) * 13.0, size.x - 40.0) + 20.0
		var py := fmod(53.0 * float(i) * 7.0, size.y * 0.42) + 16.0
		var twinkle := 0.55 + 0.45 * sin(t * 2.4 + float(i))
		_star(canvas, Vector2(px, py), 7.0 + float(i % 3), Color(CREAM, twinkle))
	## Distant comic hills.
	var hill := PackedVector2Array([
		Vector2(0, size.y),
		Vector2(0, size.y * 0.78),
		Vector2(size.x * 0.22, size.y * 0.70),
		Vector2(size.x * 0.48, size.y * 0.80),
		Vector2(size.x * 0.74, size.y * 0.68),
		Vector2(size.x, size.y * 0.76),
		Vector2(size.x, size.y),
	])
	canvas.draw_colored_polygon(hill, Color("2A1638"))
	canvas.draw_polyline(hill, INK, 6.0, true)


static func draw_cabinet(canvas: CanvasItem, rect: Rect2, t: float, intensity: int) -> void:
	var glow := 0.55 + 0.45 * sin(t * 3.2)
	## Drop shadow.
	canvas.draw_rect(Rect2(rect.position + Vector2(14, 16), rect.size), Color(0.06, 0.03, 0.08, 0.55), true)
	## Outer ink body.
	_round_box(canvas, rect, CABINET, 28.0)
	var inner := rect.grow(-18.0)
	_round_box(canvas, inner, CABINET_DEEP, 22.0)
	## Neon tubes.
	_neon_tube(canvas, Vector2(rect.position.x + 28.0, rect.position.y + 36.0), Vector2(rect.position.x + 28.0, rect.end.y - 36.0), NEON_PURPLE, glow)
	_neon_tube(canvas, Vector2(rect.end.x - 28.0, rect.position.y + 36.0), Vector2(rect.end.x - 28.0, rect.end.y - 36.0), NEON_TEAL, glow)
	_neon_tube(canvas, Vector2(rect.position.x + 48.0, rect.position.y + 26.0), Vector2(rect.end.x - 48.0, rect.position.y + 26.0), NEON_ORANGE, glow)
	_neon_tube(canvas, Vector2(rect.position.x + 48.0, rect.end.y - 26.0), Vector2(rect.end.x - 48.0, rect.end.y - 26.0), NEON_PURPLE, 0.7 + 0.3 * float(intensity) / 2.0)
	## Speaker grille sits under the spinning vinyl.
	var grille := Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.62), Vector2(rect.size.x * 0.64, rect.size.y * 0.08))
	_round_box(canvas, grille, Color("1A1020"), 12.0)
	var cols := 10
	var rows := 2
	for y in rows:
		for x in cols:
			var cx := grille.position.x + 16.0 + float(x) * (grille.size.x - 28.0) / float(cols - 1)
			var cy := grille.position.y + 12.0 + float(y) * maxf(8.0, grille.size.y - 24.0) / float(maxi(rows - 1, 1))
			canvas.draw_circle(Vector2(cx, cy), 4.0, Color("0C0810"))
			canvas.draw_arc(Vector2(cx, cy), 4.0, 0.0, TAU, 10, INK, 2.0, true)
	## Marquee bulbs.
	for i in 11:
		var bx := rect.position.x + 70.0 + float(i) * (rect.size.x - 140.0) / 10.0
		var by := rect.position.y + 52.0
		var on := 0.45 + 0.55 * absf(sin(t * 5.0 + float(i) * 0.7))
		var bulb := NEON_ORANGE.lerp(NEON_TEAL, float(i) / 10.0)
		canvas.draw_circle(Vector2(bx, by), 8.0, Color(bulb, on))
		canvas.draw_arc(Vector2(bx, by), 8.0, 0.0, TAU, 14, INK, 3.0, true)


static func draw_vinyl(canvas: CanvasItem, center: Vector2, radius: float, angle: float) -> void:
	canvas.draw_circle(center + Vector2(8, 10), radius, Color(0.05, 0.03, 0.06, 0.45))
	canvas.draw_circle(center, radius, VINYL)
	canvas.draw_arc(center, radius, 0.0, TAU, 64, INK, 8.0, true)
	for i in 9:
		var r := radius * (0.38 + float(i) * 0.06)
		canvas.draw_arc(center, r, 0.0, TAU, 48, Color(0.28, 0.24, 0.32, 0.55), 2.0, true)
	## Spinning shine wedge.
	var shine := PackedVector2Array()
	shine.append(center)
	for i in 8:
		var a := angle + float(i) * 0.08
		shine.append(center + Vector2(cos(a), sin(a)) * (radius - 10.0))
	canvas.draw_colored_polygon(shine, Color(1, 1, 1, 0.08))
	## Label.
	canvas.draw_circle(center, radius * 0.28, LABEL)
	canvas.draw_arc(center, radius * 0.28, 0.0, TAU, 32, INK, 5.0, true)
	canvas.draw_circle(center, radius * 0.07, CREAM)
	canvas.draw_arc(center, radius * 0.07, 0.0, TAU, 16, INK, 3.0, true)
	## Cartoon skull stamp on the label, rotated with the record.
	var skull := center + Vector2(cos(angle), sin(angle)) * (radius * 0.14)
	canvas.draw_circle(skull, radius * 0.07, CREAM)
	canvas.draw_arc(skull, radius * 0.07, 0.0, TAU, 14, INK, 3.0, true)
	var eye_l := skull + Vector2(cos(angle + 0.6), sin(angle + 0.6)) * 4.0
	var eye_r := skull + Vector2(cos(angle - 0.6), sin(angle - 0.6)) * 4.0
	canvas.draw_circle(eye_l, 2.4, INK)
	canvas.draw_circle(eye_r, 2.4, INK)
	## Tonearm.
	var pivot := center + Vector2(radius * 0.92, -radius * 0.78)
	var needle := center + Vector2(cos(angle * 0.15) * radius * 0.42, sin(0.4) * radius * 0.18)
	canvas.draw_circle(pivot, 10.0, NEON_TEAL)
	canvas.draw_arc(pivot, 10.0, 0.0, TAU, 16, INK, 3.0, true)
	canvas.draw_line(pivot, needle, INK, 7.0, true)
	canvas.draw_line(pivot, needle, Color("F5C542"), 3.0, true)
	canvas.draw_circle(needle, 6.0, NEON_ORANGE)
	canvas.draw_arc(needle, 6.0, 0.0, TAU, 12, INK, 2.5, true)


static func draw_equalizer(canvas: CanvasItem, rect: Rect2, t: float, energy: float, muted: bool) -> void:
	_round_box(canvas, rect, Color("140C1C"), 12.0)
	var bars := 12
	var gap := 6.0
	var width := (rect.size.x - 20.0 - gap * float(bars - 1)) / float(bars)
	for i in bars:
		var wave := 0.25 + 0.75 * absf(sin(t * (3.4 + float(i) * 0.37) + float(i)))
		var bounce := 0.35 + 0.65 * absf(sin(t * 7.0 + float(i) * 1.3))
		var h := rect.size.y * 0.12
		if not muted:
			h = rect.size.y * (0.16 + 0.72 * wave * bounce * clampf(energy, 0.2, 1.0))
		var x := rect.position.x + 10.0 + float(i) * (width + gap)
		var y := rect.end.y - 10.0 - h
		var fill := NEON_TEAL.lerp(NEON_ORANGE, float(i) / float(bars - 1))
		if i % 3 == 0:
			fill = NEON_PURPLE.lerp(fill, 0.45)
		var bar := Rect2(Vector2(x, y), Vector2(width, h))
		canvas.draw_rect(bar, fill, true)
		canvas.draw_rect(bar, INK, false, 3.0)


static func _neon_tube(canvas: CanvasItem, a: Vector2, b: Vector2, color: Color, glow: float) -> void:
	canvas.draw_line(a, b, Color(color, 0.18 * glow), 22.0, true)
	canvas.draw_line(a, b, Color(color, 0.45 * glow), 12.0, true)
	canvas.draw_line(a, b, color.lightened(0.25), 5.0, true)
	canvas.draw_line(a, b, INK, 2.0, true)


static func _round_box(canvas: CanvasItem, rect: Rect2, fill: Color, radius: float) -> void:
	var style_pts := _rounded_points(rect, radius)
	canvas.draw_colored_polygon(style_pts, fill)
	var outline := style_pts.duplicate()
	outline.append(style_pts[0])
	canvas.draw_polyline(outline, INK, 8.0, true)


static func _rounded_points(rect: Rect2, radius: float) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var pts := PackedVector2Array()
	var corners := [
		[rect.position + Vector2(r, r), PI, PI * 1.5],
		[Vector2(rect.end.x - r, rect.position.y + r), PI * 1.5, TAU],
		[rect.end - Vector2(r, r), 0.0, PI * 0.5],
		[Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5, PI],
	]
	for corner in corners:
		var c: Vector2 = corner[0]
		var a0: float = corner[1]
		var a1: float = corner[2]
		for i in 7:
			var a := lerpf(a0, a1, float(i) / 6.0)
			pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func _star(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + float(i) * PI / 5.0
		var r := radius if i % 2 == 0 else radius * 0.42
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	canvas.draw_colored_polygon(pts, color)
	var outline := pts.duplicate()
	outline.append(pts[0])
	canvas.draw_polyline(outline, INK, 2.0, true)
