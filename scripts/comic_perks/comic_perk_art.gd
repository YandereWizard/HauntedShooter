extends RefCounted
class_name ComicPerkArt

## Procedural comic-issue illustrations for the 18 perk cards.
## Thick ink outlines, flat fills, and a tiny action burst.

const Ink := preload("res://scripts/comic_perks/comic_perk_ink.gd")
const Catalog := preload("res://scripts/comic_perks/comic_perk_catalog.gd")

const INK := Color("1A120C")


static func poly(canvas: CanvasItem, points: PackedVector2Array, fill: Color, outline: float = 3.2) -> void:
	if points.size() < 3:
		return
	canvas.draw_colored_polygon(points, fill)
	var loop := points.duplicate()
	loop.append(loop[0])
	canvas.draw_polyline(loop, INK, outline, true)


static func oval(canvas: CanvasItem, center: Vector2, rx: float, ry: float, fill: Color, outline: float = 3.2) -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var ang := TAU * float(i) / 18.0
		pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
	poly(canvas, pts, fill, outline)


static func draw_icon(canvas: CanvasItem, perk_id: String, at: Vector2, scale: float = 1.0) -> void:
	var row := Catalog.perk_row(perk_id)
	var icon := str(row.get("icon", perk_id))
	Ink.draw_burst(canvas, at + Vector2(38, -34) * scale, 18.0 * scale, Ink.YELLOW, 8)
	match icon:
		"salt_rounds":
			_salt_rounds(canvas, at, scale)
		"salt_circle":
			_salt_circle(canvas, at, scale)
		"salt_ring":
			_salt_ring(canvas, at, scale)
		"brimstone":
			_brimstone(canvas, at, scale)
		"cinder":
			_cinder(canvas, at, scale)
		"siphon":
			_siphon(canvas, at, scale)
		"magnet":
			_magnet(canvas, at, scale)
		"ecto":
			_ecto(canvas, at, scale)
		"tithe":
			_tithe(canvas, at, scale)
		"hunger":
			_hunger(canvas, at, scale)
		"deadeye":
			_deadeye(canvas, at, scale)
		"double_tap":
			_double_tap(canvas, at, scale)
		"ricochet":
			_ricochet(canvas, at, scale)
		"lightning":
			_lightning(canvas, at, scale)
		"headshot":
			_headshot(canvas, at, scale)
		"boots":
			_boots(canvas, at, scale)
		"tripwire":
			_tripwire(canvas, at, scale)
		"turret":
			_turret(canvas, at, scale)
		_:
			oval(canvas, at, 22.0 * scale, 22.0 * scale, Ink.GOLD)


static func _salt_rounds(canvas: CanvasItem, at: Vector2, s: float) -> void:
	for i in 3:
		var origin := at + Vector2(-22 + i * 18, 16 - i * 8) * s
		poly(canvas, PackedVector2Array([
			origin + Vector2(-5, 10) * s,
			origin + Vector2(5, 10) * s,
			origin + Vector2(5, -16) * s,
			origin + Vector2(-5, -16) * s,
		]), Color("F4E2B0"), 2.6 * s)
		oval(canvas, origin + Vector2(0, -18) * s, 6.0 * s, 6.0 * s, Color("FFF8E6"), 2.4 * s)
	oval(canvas, at + Vector2(26, 18) * s, 12.0 * s, 8.0 * s, Color("E8F4FF"), 2.6 * s)


static func _salt_circle(canvas: CanvasItem, at: Vector2, s: float) -> void:
	canvas.draw_arc(at, 28.0 * s, 0.0, TAU, 28, INK, 7.0 * s, true)
	canvas.draw_arc(at, 28.0 * s, 0.0, TAU, 28, Color("F4F7FF"), 3.4 * s, true)
	oval(canvas, at, 12.0 * s, 12.0 * s, Ink.GOLD, 2.8 * s)
	canvas.draw_line(at + Vector2(-8, 0) * s, at + Vector2(8, 0) * s, INK, 2.4 * s, true)
	canvas.draw_line(at + Vector2(0, -8) * s, at + Vector2(0, 8) * s, INK, 2.4 * s, true)


static func _salt_ring(canvas: CanvasItem, at: Vector2, s: float) -> void:
	oval(canvas, at, 30.0 * s, 18.0 * s, Color("FFE7A0"), 3.0 * s)
	canvas.draw_arc(at, 22.0 * s, 0.2, TAU - 0.2, 24, Color("FF7A2A"), 5.0 * s, true)
	oval(canvas, at, 8.0 * s, 8.0 * s, Color("FFF4D6"), 2.4 * s)


static func _brimstone(canvas: CanvasItem, at: Vector2, s: float) -> void:
	poly(canvas, PackedVector2Array([
		at + Vector2(-8, 22) * s,
		at + Vector2(10, 22) * s,
		at + Vector2(16, -4) * s,
		at + Vector2(4, -10) * s,
		at + Vector2(8, -26) * s,
		at + Vector2(-10, -8) * s,
		at + Vector2(-16, 6) * s,
	]), Color("FF6A2A"), 3.0 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(-2, 16) * s,
		at + Vector2(6, 16) * s,
		at + Vector2(8, 0) * s,
		at + Vector2(0, -12) * s,
		at + Vector2(-6, 2) * s,
	]), Color("FFE14A"), 2.4 * s)


static func _cinder(canvas: CanvasItem, at: Vector2, s: float) -> void:
	poly(canvas, PackedVector2Array([
		at + Vector2(-26, 8) * s,
		at + Vector2(8, 14) * s,
		at + Vector2(28, 4) * s,
		at + Vector2(10, -2) * s,
		at + Vector2(-8, -8) * s,
	]), Color("5A3A28"), 3.0 * s)
	oval(canvas, at + Vector2(-18, -10) * s, 7.0 * s, 7.0 * s, Color("FF7A2A"), 2.4 * s)
	oval(canvas, at + Vector2(4, -16) * s, 5.0 * s, 5.0 * s, Color("FFE14A"), 2.2 * s)
	oval(canvas, at + Vector2(20, -8) * s, 6.0 * s, 6.0 * s, Color("FF9A3A"), 2.2 * s)


static func _siphon(canvas: CanvasItem, at: Vector2, s: float) -> void:
	oval(canvas, at + Vector2(0, 8) * s, 16.0 * s, 20.0 * s, Color("E23D3D"), 3.0 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(-8, -8) * s,
		at + Vector2(8, -8) * s,
		at + Vector2(0, -28) * s,
	]), Color("F7E4B8"), 2.6 * s)
	oval(canvas, at + Vector2(-18, -6) * s, 8.0 * s, 10.0 * s, Color("C9F4FF"), 2.4 * s)
	oval(canvas, at + Vector2(18, -10) * s, 7.0 * s, 9.0 * s, Color("C9F4FF"), 2.4 * s)


static func _magnet(canvas: CanvasItem, at: Vector2, s: float) -> void:
	poly(canvas, PackedVector2Array([
		at + Vector2(-22, -18) * s,
		at + Vector2(-8, -18) * s,
		at + Vector2(-8, 8) * s,
		at + Vector2(8, 8) * s,
		at + Vector2(8, -18) * s,
		at + Vector2(22, -18) * s,
		at + Vector2(22, 16) * s,
		at + Vector2(-22, 16) * s,
	]), Color("E23D3D"), 3.0 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(-22, 8) * s,
		at + Vector2(-8, 8) * s,
		at + Vector2(-8, 16) * s,
		at + Vector2(-22, 16) * s,
	]), Color("D8DEE8"), 2.4 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(8, 8) * s,
		at + Vector2(22, 8) * s,
		at + Vector2(22, 16) * s,
		at + Vector2(8, 16) * s,
	]), Color("D8DEE8"), 2.4 * s)
	oval(canvas, at + Vector2(0, -26) * s, 8.0 * s, 8.0 * s, Color("C9F4FF"), 2.4 * s)


static func _ecto(canvas: CanvasItem, at: Vector2, s: float) -> void:
	oval(canvas, at + Vector2(0, 4) * s, 22.0 * s, 26.0 * s, Color("7CFFB2"), 3.0 * s)
	oval(canvas, at + Vector2(-7, -4) * s, 4.0 * s, 5.0 * s, INK, 1.6 * s)
	oval(canvas, at + Vector2(7, -4) * s, 4.0 * s, 5.0 * s, INK, 1.6 * s)
	canvas.draw_arc(at + Vector2(0, 8) * s, 8.0 * s, 0.2, PI - 0.2, 10, INK, 2.4 * s, true)
	canvas.draw_line(at + Vector2(-18, -22) * s, at + Vector2(-8, -12) * s, Ink.GOLD, 3.0 * s, true)
	canvas.draw_line(at + Vector2(18, -22) * s, at + Vector2(8, -12) * s, Ink.GOLD, 3.0 * s, true)


static func _tithe(canvas: CanvasItem, at: Vector2, s: float) -> void:
	poly(canvas, PackedVector2Array([
		at + Vector2(-20, 18) * s,
		at + Vector2(20, 18) * s,
		at + Vector2(16, -6) * s,
		at + Vector2(-16, -6) * s,
	]), Color("C9A15A"), 3.0 * s)
	oval(canvas, at + Vector2(0, -16) * s, 14.0 * s, 12.0 * s, Color("C9F4FF"), 2.8 * s)
	canvas.draw_circle(at + Vector2(-5, -17) * s, 2.0 * s, INK)
	canvas.draw_circle(at + Vector2(5, -17) * s, 2.0 * s, INK)


static func _hunger(canvas: CanvasItem, at: Vector2, s: float) -> void:
	oval(canvas, at, 26.0 * s, 26.0 * s, Color("7B4DFF"), 3.2 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(-14, 4) * s,
		at + Vector2(-6, 14) * s,
		at + Vector2(0, 4) * s,
		at + Vector2(6, 14) * s,
		at + Vector2(14, 4) * s,
		at + Vector2(10, -2) * s,
		at + Vector2(-10, -2) * s,
	]), Color("FFF4D6"), 2.4 * s)
	oval(canvas, at + Vector2(-9, -8) * s, 4.0 * s, 5.0 * s, INK, 1.6 * s)
	oval(canvas, at + Vector2(9, -8) * s, 4.0 * s, 5.0 * s, INK, 1.6 * s)


static func _deadeye(canvas: CanvasItem, at: Vector2, s: float) -> void:
	canvas.draw_arc(at, 28.0 * s, 0.0, TAU, 28, INK, 6.0 * s, true)
	canvas.draw_arc(at, 18.0 * s, 0.0, TAU, 24, Ink.CHERRY, 4.0 * s, true)
	oval(canvas, at, 7.0 * s, 7.0 * s, Ink.GOLD, 2.4 * s)
	canvas.draw_line(at + Vector2(-32, 0) * s, at + Vector2(-22, 0) * s, INK, 3.0 * s, true)
	canvas.draw_line(at + Vector2(22, 0) * s, at + Vector2(32, 0) * s, INK, 3.0 * s, true)
	canvas.draw_line(at + Vector2(0, -32) * s, at + Vector2(0, -22) * s, INK, 3.0 * s, true)
	canvas.draw_line(at + Vector2(0, 22) * s, at + Vector2(0, 32) * s, INK, 3.0 * s, true)


static func _double_tap(canvas: CanvasItem, at: Vector2, s: float) -> void:
	poly(canvas, PackedVector2Array([
		at + Vector2(-28, 6) * s,
		at + Vector2(6, 6) * s,
		at + Vector2(10, -8) * s,
		at + Vector2(-10, -8) * s,
		at + Vector2(-14, -18) * s,
		at + Vector2(-24, -18) * s,
	]), Color("8A5A32"), 3.0 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(-4, 16) * s,
		at + Vector2(28, 16) * s,
		at + Vector2(30, 2) * s,
		at + Vector2(12, 2) * s,
		at + Vector2(8, -8) * s,
		at + Vector2(-2, -8) * s,
	]), Color("C47A32"), 3.0 * s)
	canvas.draw_circle(at + Vector2(18, -18) * s, 5.0 * s, Ink.GOLD)


static func _ricochet(canvas: CanvasItem, at: Vector2, s: float) -> void:
	canvas.draw_line(at + Vector2(-28, 16) * s, at + Vector2(-4, -6) * s, INK, 6.0 * s, true)
	canvas.draw_line(at + Vector2(-28, 16) * s, at + Vector2(-4, -6) * s, Ink.GOLD, 3.0 * s, true)
	canvas.draw_line(at + Vector2(-4, -6) * s, at + Vector2(26, 10) * s, INK, 6.0 * s, true)
	canvas.draw_line(at + Vector2(-4, -6) * s, at + Vector2(26, 10) * s, Ink.CYAN, 3.0 * s, true)
	oval(canvas, at + Vector2(26, 10) * s, 7.0 * s, 7.0 * s, Ink.CHERRY, 2.4 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(-8, -10) * s,
		at + Vector2(2, -22) * s,
		at + Vector2(6, -8) * s,
	]), Ink.YELLOW, 2.2 * s)


static func _lightning(canvas: CanvasItem, at: Vector2, s: float) -> void:
	poly(canvas, PackedVector2Array([
		at + Vector2(-22, 10) * s,
		at + Vector2(-6, 10) * s,
		at + Vector2(-10, 24) * s,
		at + Vector2(8, 2) * s,
		at + Vector2(-2, 2) * s,
		at + Vector2(6, -22) * s,
		at + Vector2(-16, 2) * s,
		at + Vector2(-6, 2) * s,
	]), Color("7AD7FF"), 3.0 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(8, 16) * s,
		at + Vector2(28, 8) * s,
		at + Vector2(18, 6) * s,
		at + Vector2(30, -16) * s,
		at + Vector2(10, 0) * s,
		at + Vector2(18, 2) * s,
	]), Ink.YELLOW, 2.6 * s)


static func _headshot(canvas: CanvasItem, at: Vector2, s: float) -> void:
	oval(canvas, at + Vector2(-4, 2) * s, 20.0 * s, 22.0 * s, Color("8FBF6A"), 3.0 * s)
	canvas.draw_circle(at + Vector2(-10, -2) * s, 2.4 * s, INK)
	canvas.draw_circle(at + Vector2(2, -2) * s, 2.4 * s, INK)
	Ink.draw_burst(canvas, at + Vector2(18, -16) * s, 16.0 * s, Ink.CHERRY, 9)
	canvas.draw_line(at + Vector2(-2, 12) * s, at + Vector2(8, 12) * s, INK, 2.4 * s, true)


static func _boots(canvas: CanvasItem, at: Vector2, s: float) -> void:
	poly(canvas, PackedVector2Array([
		at + Vector2(-24, -16) * s,
		at + Vector2(-8, -16) * s,
		at + Vector2(-6, 8) * s,
		at + Vector2(8, 8) * s,
		at + Vector2(10, 18) * s,
		at + Vector2(-26, 18) * s,
	]), Color("C0C8D4"), 3.0 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(0, -10) * s,
		at + Vector2(16, -10) * s,
		at + Vector2(18, 10) * s,
		at + Vector2(30, 10) * s,
		at + Vector2(32, 20) * s,
		at + Vector2(-2, 20) * s,
	]), Color("E8EEF6"), 3.0 * s)
	canvas.draw_line(at + Vector2(-22, 4) * s, at + Vector2(-8, 4) * s, Ink.GOLD, 3.0 * s, true)


static func _tripwire(canvas: CanvasItem, at: Vector2, s: float) -> void:
	poly(canvas, PackedVector2Array([
		at + Vector2(-28, 16) * s,
		at + Vector2(-20, 16) * s,
		at + Vector2(-20, -18) * s,
		at + Vector2(-28, -18) * s,
	]), Color("8A5A32"), 2.6 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(20, 16) * s,
		at + Vector2(28, 16) * s,
		at + Vector2(28, -18) * s,
		at + Vector2(20, -18) * s,
	]), Color("8A5A32"), 2.6 * s)
	canvas.draw_line(at + Vector2(-20, -8) * s, at + Vector2(20, 6) * s, INK, 4.0 * s, true)
	canvas.draw_line(at + Vector2(-20, -8) * s, at + Vector2(20, 6) * s, Ink.GOLD, 2.0 * s, true)
	oval(canvas, at + Vector2(0, 0) * s, 7.0 * s, 7.0 * s, Ink.CHERRY, 2.4 * s)


static func _turret(canvas: CanvasItem, at: Vector2, s: float) -> void:
	poly(canvas, PackedVector2Array([
		at + Vector2(-18, 20) * s,
		at + Vector2(18, 20) * s,
		at + Vector2(14, 4) * s,
		at + Vector2(-14, 4) * s,
	]), Color("8A5A32"), 3.0 * s)
	oval(canvas, at + Vector2(0, -2) * s, 16.0 * s, 14.0 * s, Color("C9A15A"), 3.0 * s)
	poly(canvas, PackedVector2Array([
		at + Vector2(8, -6) * s,
		at + Vector2(30, -10) * s,
		at + Vector2(30, -2) * s,
		at + Vector2(8, 2) * s,
	]), Color("5A3A28"), 2.6 * s)
	oval(canvas, at + Vector2(-4, -4) * s, 4.0 * s, 4.0 * s, Ink.GOLD, 2.0 * s)
