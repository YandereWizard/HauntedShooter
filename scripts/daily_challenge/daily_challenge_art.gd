extends RefCounted
class_name DailyChallengeArt

## Procedural cartoon-comic drawings for the Daily Challenge splash.
## Maps, mutators, weapons, defenders, medals, tape, and starbursts.

const Ink := preload("res://scripts/daily_challenge/daily_challenge_ink.gd")


static func ink_outline_rect(canvas: CanvasItem, rect: Rect2, fill: Color, width: float = 4.0) -> void:
	canvas.draw_rect(Rect2(rect.position + Vector2(5, 5), rect.size), Color(0.10, 0.06, 0.04, 0.55))
	canvas.draw_rect(rect, fill)
	canvas.draw_rect(rect, Ink.INK, false, width)


static func halftone(canvas: CanvasItem, rect: Rect2, color: Color, step: float = 10.0, radius: float = 1.6) -> void:
	var y := rect.position.y + 4.0
	var row := 0
	while y < rect.end.y - 3.0:
		var x := rect.position.x + 4.0 + (step * 0.5 if row % 2 == 1 else 0.0)
		while x < rect.end.x - 3.0:
			canvas.draw_circle(Vector2(x, y), radius, color)
			x += step
		y += step
		row += 1


static func tape(canvas: CanvasItem, origin: Vector2, length: float = 54.0, angle: float = -0.4) -> void:
	var dir := Vector2(cos(angle), sin(angle))
	var n := Vector2(-dir.y, dir.x) * 8.0
	var a := origin - dir * length * 0.5
	var b := origin + dir * length * 0.5
	var pts := PackedVector2Array([a + n, b + n, b - n, a - n])
	canvas.draw_colored_polygon(pts, Color("F5C542"))
	canvas.draw_polyline(PackedVector2Array([a + n, b + n, b - n, a - n, a + n]), Ink.INK, 2.0, true)


static func pin(canvas: CanvasItem, point: Vector2, color: Color = Ink.PIN_RED) -> void:
	canvas.draw_circle(point + Vector2(2, 3), 8.0, Color(0.10, 0.06, 0.04, 0.35))
	canvas.draw_circle(point, 8.0, Ink.INK)
	canvas.draw_circle(point, 5.5, color)
	canvas.draw_circle(point + Vector2(-1.6, -1.6), 1.8, Ink.CREAM)


static func starburst(canvas: CanvasItem, center: Vector2, radius: float, fill: Color, points: int = 12) -> void:
	var pts := PackedVector2Array()
	for i in points * 2:
		var ang := -PI * 0.5 + float(i) * PI / float(points)
		var r := radius if i % 2 == 0 else radius * 0.58
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	canvas.draw_colored_polygon(pts, Ink.INK)
	var inner := PackedVector2Array()
	for i in points * 2:
		var ang := -PI * 0.5 + float(i) * PI / float(points)
		var r := (radius - 5.0) if i % 2 == 0 else radius * 0.52
		inner.append(center + Vector2(cos(ang), sin(ang)) * r)
	canvas.draw_colored_polygon(inner, fill)


static func draw_map(canvas: CanvasItem, rect: Rect2, map_id: String) -> void:
	ink_outline_rect(canvas, rect, Color("1B1430"), 5.0)
	var sky := Rect2(rect.position + Vector2(6, 6), rect.size - Vector2(12, 12))
	match map_id:
		"cemetery":
			canvas.draw_rect(sky, Color("24304A"))
			_moon(canvas, sky.position + Vector2(sky.size.x * 0.78, 28), 18.0, Color("F5C542"))
			_hill(canvas, sky, Color("1A2430"))
			_chapel(canvas, sky)
			_graves(canvas, sky)
		"orchard":
			canvas.draw_rect(sky, Color("3A2048"))
			_moon(canvas, sky.position + Vector2(sky.size.x * 0.22, 30), 16.0, Color("F08A24"))
			_hill(canvas, sky, Color("2A1830"))
			_mill(canvas, sky)
			_trees(canvas, sky)
		_:
			canvas.draw_rect(sky, Color("241848"))
			_moon(canvas, sky.position + Vector2(sky.size.x * 0.76, 26), 20.0, Color("FFF4D6"))
			_hill(canvas, sky, Color("1A1228"))
			_mansion(canvas, sky)
	halftone(canvas, sky, Color(1, 1, 1, 0.08), 12.0, 1.4)
	tape(canvas, rect.position + Vector2(28, 10), 48.0, -0.35)
	pin(canvas, rect.position + Vector2(rect.size.x - 16, 14), Ink.PIN_RED)


static func draw_mutator_icon(canvas: CanvasItem, center: Vector2, mutator_id: String, scale: float = 1.0) -> void:
	match mutator_id:
		"foggy_reloads":
			_cloud(canvas, center, scale)
		"big_head_zombies":
			_skull(canvas, center, scale, true)
		"double_candy_drops":
			_candy(canvas, center, scale)
		"blood_moon_rush":
			_moon(canvas, center, 18.0 * scale, Color("E23D3D"))
		"glass_cannon":
			_crosshair(canvas, center, scale)
		"turbo_skeletons":
			_bolt(canvas, center, scale)
		_:
			_skull(canvas, center, scale, false)


static func draw_weapon(canvas: CanvasItem, rect: Rect2, weapon_id: String) -> void:
	ink_outline_rect(canvas, rect, Ink.CREAM, 4.0)
	halftone(canvas, rect.grow(-6), Color(Ink.PUMPKIN, 0.18), 9.0, 1.3)
	var c := rect.get_center() + Vector2(0, 2)
	var scale := clampf(minf(rect.size.x, rect.size.y) / 70.0, 1.8, 4.0)
	match weapon_id:
		"rifle":
			_gun(canvas, c, 1.15 * scale, Color("6B3A1F"), 46.0)
		"smg":
			_gun(canvas, c, 0.9 * scale, Color("2C2238"), 34.0)
		"shotgun":
			_gun(canvas, c, 1.05 * scale, Color("8C5230"), 40.0)
		"crossbow":
			_bow(canvas, c, scale)
		"revolver":
			_revolver(canvas, c, scale)
		_:
			_gun(canvas, c, 0.85 * scale, Color("3C2E4C"), 28.0)


static func draw_defender(canvas: CanvasItem, rect: Rect2, defender_id: String) -> void:
	ink_outline_rect(canvas, rect, Ink.PAPER, 4.0)
	var coat := Color("C43A28")
	var hat := Color("1A120C")
	match defender_id:
		"p2":
			coat = Color("C46A2A")
		"p3":
			coat = Color("2E6BFF")
		"p4":
			coat = Color("7B4DFF")
		"p5_agnes":
			coat = Color("F7E4B8")
			hat = Color("FFF4D6")
		"p6_barnaby":
			coat = Color("6B3A1F")
			hat = Color("3E2112")
	var c := rect.get_center() + Vector2(0, 6)
	var s := clampf(minf(rect.size.x, rect.size.y) / 110.0, 1.5, 3.0)
	canvas.draw_circle(c + Vector2(0, 22) * s, 30.0 * s, Ink.INK)
	canvas.draw_circle(c + Vector2(0, 22) * s, 25.0 * s, coat)
	canvas.draw_circle(c + Vector2(0, -12) * s, 22.0 * s, Ink.INK)
	canvas.draw_circle(c + Vector2(0, -12) * s, 18.0 * s, Color("F0C9A0"))
	canvas.draw_circle(c + Vector2(-7, -14) * s, 2.8 * s, Ink.INK)
	canvas.draw_circle(c + Vector2(7, -14) * s, 2.8 * s, Ink.INK)
	canvas.draw_arc(c + Vector2(0, -7) * s, 7.0 * s, 0.2, PI - 0.2, 10, Ink.INK, 2.4, true)
	if defender_id == "p5_agnes":
		canvas.draw_rect(Rect2(c + Vector2(-20, -34) * s, Vector2(40, 14) * s), Ink.INK)
		canvas.draw_rect(Rect2(c + Vector2(-17, -31) * s, Vector2(34, 10) * s), hat)
	elif defender_id == "p6_barnaby":
		canvas.draw_rect(Rect2(c + Vector2(-18, -36) * s, Vector2(36, 12) * s), Ink.INK)
		canvas.draw_rect(Rect2(c + Vector2(-15, -33) * s, Vector2(30, 8) * s), hat)
	else:
		canvas.draw_colored_polygon(PackedVector2Array([
			c + Vector2(-18, -20) * s, c + Vector2(0, -40) * s, c + Vector2(18, -20) * s
		]), Ink.INK)
		canvas.draw_colored_polygon(PackedVector2Array([
			c + Vector2(-13, -20) * s, c + Vector2(0, -34) * s, c + Vector2(13, -20) * s
		]), hat)


static func draw_medal(canvas: CanvasItem, center: Vector2, medal: String, radius: float = 28.0) -> void:
	var fill := Ink.GOLD
	match medal:
		"SILVER":
			fill = Color("D9D3C5")
		"BRONZE":
			fill = Color("D08A3A")
		"CURSED":
			fill = Color("7B4DFF")
		"NONE":
			fill = Ink.PAPER_DEEP
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-10, radius - 4),
		center + Vector2(-18, radius + 22),
		center + Vector2(-2, radius + 14),
	]), Ink.CHERRY)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(10, radius - 4),
		center + Vector2(18, radius + 22),
		center + Vector2(2, radius + 14),
	]), Ink.PUMPKIN)
	canvas.draw_circle(center + Vector2(3, 4), radius, Color(0.10, 0.06, 0.04, 0.4))
	canvas.draw_circle(center, radius + 3.0, Ink.INK)
	canvas.draw_circle(center, radius, fill)
	canvas.draw_circle(center, radius * 0.68, fill.darkened(0.12))
	if medal == "CURSED":
		_skull(canvas, center, 0.72, false)
	else:
		canvas.draw_circle(center, radius * 0.22, Ink.INK)
		canvas.draw_circle(center, radius * 0.14, Ink.CREAM)


static func _moon(canvas: CanvasItem, center: Vector2, radius: float, fill: Color) -> void:
	canvas.draw_circle(center, radius + 3.0, Ink.INK)
	canvas.draw_circle(center, radius, fill)
	canvas.draw_circle(center + Vector2(-radius * 0.25, -radius * 0.2), radius * 0.22, Color(1, 1, 1, 0.35))


static func _hill(canvas: CanvasItem, sky: Rect2, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(sky.position.x, sky.end.y),
		Vector2(sky.position.x, sky.position.y + sky.size.y * 0.62),
		Vector2(sky.position.x + sky.size.x * 0.5, sky.position.y + sky.size.y * 0.48),
		Vector2(sky.end.x, sky.position.y + sky.size.y * 0.66),
		Vector2(sky.end.x, sky.end.y),
	]), color)


static func _mansion(canvas: CanvasItem, sky: Rect2) -> void:
	var base := Vector2(sky.position.x + sky.size.x * 0.50, sky.end.y - 8)
	canvas.draw_rect(Rect2(base + Vector2(-46, -62), Vector2(92, 62)), Ink.INK)
	canvas.draw_rect(Rect2(base + Vector2(-40, -56), Vector2(80, 56)), Color("3A2418"))
	canvas.draw_colored_polygon(PackedVector2Array([
		base + Vector2(-52, -62), base + Vector2(0, -98), base + Vector2(52, -62)
	]), Ink.INK)
	canvas.draw_colored_polygon(PackedVector2Array([
		base + Vector2(-44, -62), base + Vector2(0, -90), base + Vector2(44, -62)
	]), Color("5A3318"))
	for x in [-24, 0, 24]:
		canvas.draw_rect(Rect2(base + Vector2(x - 7, -42), Vector2(14, 16)), Color("F5C542"))
		canvas.draw_rect(Rect2(base + Vector2(x - 7, -42), Vector2(14, 16)), Ink.INK, false, 2.0)
	canvas.draw_rect(Rect2(base + Vector2(-8, -22), Vector2(16, 22)), Color("1A120C"))


static func _chapel(canvas: CanvasItem, sky: Rect2) -> void:
	var base := Vector2(sky.position.x + sky.size.x * 0.52, sky.end.y - 8)
	canvas.draw_rect(Rect2(base + Vector2(-34, -54), Vector2(68, 54)), Ink.INK)
	canvas.draw_rect(Rect2(base + Vector2(-28, -48), Vector2(56, 48)), Color("6A6E78"))
	canvas.draw_rect(Rect2(base + Vector2(-8, -86), Vector2(16, 34)), Ink.INK)
	canvas.draw_rect(Rect2(base + Vector2(-5, -82), Vector2(10, 30)), Color("8A8E98"))
	canvas.draw_colored_polygon(PackedVector2Array([
		base + Vector2(-10, -86), base + Vector2(0, -104), base + Vector2(10, -86)
	]), Ink.INK)
	canvas.draw_circle(base + Vector2(0, -28), 10.0, Color("7B4DFF"))
	canvas.draw_circle(base + Vector2(0, -28), 10.0, Ink.INK, false, 2.0)


static func _graves(canvas: CanvasItem, sky: Rect2) -> void:
	for i in 4:
		var p := Vector2(sky.position.x + 18 + i * 22, sky.end.y - 18)
		canvas.draw_rect(Rect2(p, Vector2(12, 16)), Ink.INK)
		canvas.draw_rect(Rect2(p + Vector2(2, 2), Vector2(8, 12)), Color("C9B48A"))


static func _mill(canvas: CanvasItem, sky: Rect2) -> void:
	var base := Vector2(sky.position.x + sky.size.x * 0.48, sky.end.y - 8)
	canvas.draw_rect(Rect2(base + Vector2(-28, -58), Vector2(56, 58)), Ink.INK)
	canvas.draw_rect(Rect2(base + Vector2(-22, -52), Vector2(44, 52)), Color("8C5230"))
	canvas.draw_circle(base + Vector2(0, -70), 22.0, Ink.INK)
	canvas.draw_circle(base + Vector2(0, -70), 16.0, Color("E8C98A"))
	canvas.draw_line(base + Vector2(0, -70), base + Vector2(0, -92), Ink.INK, 3.0)
	canvas.draw_line(base + Vector2(0, -70), base + Vector2(18, -58), Ink.INK, 3.0)
	canvas.draw_line(base + Vector2(0, -70), base + Vector2(-16, -54), Ink.INK, 3.0)


static func _trees(canvas: CanvasItem, sky: Rect2) -> void:
	for x in [22.0, sky.size.x - 28.0]:
		var p := Vector2(sky.position.x + x, sky.end.y - 10)
		canvas.draw_rect(Rect2(p + Vector2(-3, -28), Vector2(6, 28)), Color("3E2112"))
		canvas.draw_circle(p + Vector2(0, -36), 16.0, Ink.INK)
		canvas.draw_circle(p + Vector2(0, -36), 12.0, Color("3FAE5A"))


static func _cloud(canvas: CanvasItem, center: Vector2, scale: float) -> void:
	canvas.draw_circle(center + Vector2(-10, 2) * scale, 12.0 * scale, Ink.INK)
	canvas.draw_circle(center + Vector2(8, 0) * scale, 14.0 * scale, Ink.INK)
	canvas.draw_circle(center + Vector2(0, -8) * scale, 12.0 * scale, Ink.INK)
	canvas.draw_circle(center + Vector2(-10, 2) * scale, 9.0 * scale, Color("D9E4F0"))
	canvas.draw_circle(center + Vector2(8, 0) * scale, 11.0 * scale, Color("D9E4F0"))
	canvas.draw_circle(center + Vector2(0, -8) * scale, 9.0 * scale, Color("EEF4FA"))


static func _skull(canvas: CanvasItem, center: Vector2, scale: float, big_head: bool) -> void:
	var r := (16.0 if big_head else 12.0) * scale
	canvas.draw_circle(center + Vector2(0, -2) * scale, r + 3.0, Ink.INK)
	canvas.draw_circle(center + Vector2(0, -2) * scale, r, Ink.CREAM)
	canvas.draw_circle(center + Vector2(-5, -4) * scale, 3.2 * scale, Ink.INK)
	canvas.draw_circle(center + Vector2(5, -4) * scale, 3.2 * scale, Ink.INK)
	canvas.draw_rect(Rect2(center + Vector2(-6, 6) * scale, Vector2(12, 7) * scale), Ink.INK)


static func _candy(canvas: CanvasItem, center: Vector2, scale: float) -> void:
	canvas.draw_circle(center, 14.0 * scale, Ink.INK)
	canvas.draw_circle(center, 11.0 * scale, Ink.PUMPKIN)
	canvas.draw_circle(center + Vector2(-4, -3) * scale, 3.0 * scale, Ink.GOLD)
	canvas.draw_rect(Rect2(center + Vector2(-3, -18) * scale, Vector2(6, 8) * scale), Color("3FAE5A"))


static func _crosshair(canvas: CanvasItem, center: Vector2, scale: float) -> void:
	canvas.draw_circle(center, 16.0 * scale, Ink.INK)
	canvas.draw_circle(center, 12.0 * scale, Ink.CREAM)
	canvas.draw_circle(center, 12.0 * scale, Ink.INK, false, 3.0)
	canvas.draw_line(center + Vector2(-18, 0) * scale, center + Vector2(18, 0) * scale, Ink.CHERRY, 3.0)
	canvas.draw_line(center + Vector2(0, -18) * scale, center + Vector2(0, 18) * scale, Ink.CHERRY, 3.0)


static func _bolt(canvas: CanvasItem, center: Vector2, scale: float) -> void:
	var pts := PackedVector2Array([
		center + Vector2(4, -18) * scale,
		center + Vector2(-8, 0) * scale,
		center + Vector2(0, 0) * scale,
		center + Vector2(-6, 18) * scale,
		center + Vector2(10, -2) * scale,
		center + Vector2(2, -2) * scale,
	])
	canvas.draw_colored_polygon(pts, Ink.INK)
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(center + (p - center) * 0.78)
	canvas.draw_colored_polygon(inner, Ink.GOLD)


static func _gun(canvas: CanvasItem, center: Vector2, scale: float, fill: Color, barrel: float) -> void:
	canvas.draw_rect(Rect2(center + Vector2(-barrel, -6) * scale, Vector2(barrel + 10, 10) * scale), Ink.INK)
	canvas.draw_rect(Rect2(center + Vector2(-barrel + 2, -4) * scale, Vector2(barrel + 6, 6) * scale), fill)
	canvas.draw_rect(Rect2(center + Vector2(-6, 2) * scale, Vector2(12, 16) * scale), Ink.INK)
	canvas.draw_rect(Rect2(center + Vector2(-4, 4) * scale, Vector2(8, 12) * scale), fill.darkened(0.15))


static func _bow(canvas: CanvasItem, center: Vector2, scale: float = 1.0) -> void:
	canvas.draw_arc(center, 20.0 * scale, -1.2, 1.2, 16, Ink.INK, 5.0 * scale, true)
	canvas.draw_line(center + Vector2(8, -18) * scale, center + Vector2(8, 18) * scale, Ink.INK, 2.0 * scale)
	canvas.draw_line(center + Vector2(-16, 0) * scale, center + Vector2(22, 0) * scale, Ink.PUMPKIN, 3.0 * scale)


static func _revolver(canvas: CanvasItem, center: Vector2, scale: float = 1.0) -> void:
	canvas.draw_circle(center + Vector2(-4, 0) * scale, 12.0 * scale, Ink.INK)
	canvas.draw_circle(center + Vector2(-4, 0) * scale, 8.0 * scale, Color("8C5230"))
	_gun(canvas, center + Vector2(8, 0) * scale, 0.85 * scale, Color("6B3A1F"), 26.0)
