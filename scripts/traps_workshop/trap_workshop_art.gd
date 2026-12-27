extends RefCounted
class_name TrapWorkshopArt

## Chunky cartoon silhouettes and comic impact bursts for the workshop.

const Ink := preload("res://scripts/traps_workshop/trap_workshop_ink.gd")
const Catalog := preload("res://scripts/traps_workshop/trap_workshop_catalog.gd")

const INK := Color("1A120C")


static func poly(canvas: CanvasItem, points: PackedVector2Array, fill: Color, outline: float = 3.0) -> void:
	if points.size() < 3:
		return
	canvas.draw_colored_polygon(points, fill)
	var loop := points.duplicate()
	loop.append(loop[0])
	canvas.draw_polyline(loop, INK, outline, true)


static func oval(canvas: CanvasItem, center: Vector2, rx: float, ry: float, fill: Color, outline: float = 3.0) -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var ang := TAU * float(i) / 18.0
		pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
	poly(canvas, pts, fill, outline)


static func burst(canvas: CanvasItem, at: Vector2, radius: float, fill: Color, spikes: int = 10) -> void:
	var pts := PackedVector2Array()
	for i in spikes * 2:
		var ang := -PI * 0.5 + TAU * float(i) / float(spikes * 2)
		var reach := radius if i % 2 == 0 else radius * 0.52
		pts.append(at + Vector2(cos(ang), sin(ang)) * reach)
	poly(canvas, pts, fill, 4.0)


static func draw_trap_icon(canvas: CanvasItem, trap_id: String, at: Vector2, scale: float = 1.0) -> void:
	match trap_id:
		Catalog.SPRING_COFFIN:
			_coffin(canvas, at, scale, 0.0)
		Catalog.GARLIC_FAN:
			_fan(canvas, at, scale, 0.0)
		Catalog.PUMPKIN_COIL:
			_coil(canvas, at, scale, 0.0)
		Catalog.MOLASSES_PIT:
			_pit(canvas, at, scale, 0.0)
		_:
			canvas.draw_circle(at, 18.0 * scale, Ink.GOLD)


static func draw_trap_live(canvas: CanvasItem, trap_id: String, at: Vector2, scale: float, t: float, firing: bool) -> void:
	match trap_id:
		Catalog.SPRING_COFFIN:
			_coffin(canvas, at, scale, t if firing else 0.0)
		Catalog.GARLIC_FAN:
			_fan(canvas, at, scale, t if firing else t * 0.4)
		Catalog.PUMPKIN_COIL:
			_coil(canvas, at, scale, t if firing else 0.0)
		Catalog.MOLASSES_PIT:
			_pit(canvas, at, scale, t)
		_:
			pass


static func draw_dummy(canvas: CanvasItem, at: Vector2, scale: float, hp_ratio: float, airborne: float, flash: float) -> void:
	var body := at + Vector2(0, -airborne)
	canvas.draw_circle(at + Vector2(0, 10) * scale, 16.0 * scale, Color(0.08, 0.06, 0.04, 0.28))
	var skin := Color("8FBF6A").lerp(Color("F4F0C8"), flash)
	oval(canvas, body + Vector2(0, -38) * scale, 16.0 * scale, 16.0 * scale, skin, 3.2 * scale)
	poly(canvas, PackedVector2Array([
		body + Vector2(-16, -24) * scale,
		body + Vector2(16, -24) * scale,
		body + Vector2(18, 8) * scale,
		body + Vector2(-18, 8) * scale,
	]), Color("5A3A78").lerp(Color.WHITE, flash * 0.5), 3.2 * scale)
	canvas.draw_line(body + Vector2(-10, -40) * scale, body + Vector2(-4, -36) * scale, INK, 2.4 * scale, true)
	canvas.draw_line(body + Vector2(10, -40) * scale, body + Vector2(4, -36) * scale, INK, 2.4 * scale, true)
	canvas.draw_circle(body + Vector2(-6, -38) * scale, 2.2 * scale, INK)
	canvas.draw_circle(body + Vector2(6, -38) * scale, 2.2 * scale, INK)
	canvas.draw_arc(body + Vector2(0, -30) * scale, 6.0 * scale, 0.3, PI - 0.3, 8, INK, 2.0 * scale, true)
	poly(canvas, PackedVector2Array([
		body + Vector2(-18, -8) * scale,
		body + Vector2(-28, 10) * scale,
		body + Vector2(-16, 8) * scale,
	]), Color("8FBF6A"), 2.6 * scale)
	poly(canvas, PackedVector2Array([
		body + Vector2(18, -8) * scale,
		body + Vector2(28, 10) * scale,
		body + Vector2(16, 8) * scale,
	]), Color("8FBF6A"), 2.6 * scale)
	var bar_w := 46.0 * scale
	var bar := Rect2(body + Vector2(-bar_w * 0.5, -62.0 * scale), Vector2(bar_w, 8.0 * scale))
	canvas.draw_rect(bar, INK, true)
	canvas.draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2((bar_w - 4.0) * clampf(hp_ratio, 0.0, 1.0), 4.0 * scale)), Color("E23D3D"), true)


static func draw_vfx(canvas: CanvasItem, trap_id: String, origin: Vector2, dummy: Vector2, t: float, stats: Dictionary) -> void:
	var fade := clampf(1.0 - t, 0.0, 1.0)
	if fade <= 0.0:
		return
	match trap_id:
		Catalog.SPRING_COFFIN:
			_vfx_coffin(canvas, origin, dummy, t, fade)
		Catalog.GARLIC_FAN:
			_vfx_fan(canvas, origin, dummy, t, fade, stats)
		Catalog.PUMPKIN_COIL:
			_vfx_coil(canvas, origin, dummy, t, fade, stats)
		Catalog.MOLASSES_PIT:
			_vfx_pit(canvas, origin, dummy, t, fade, stats)


static func _coffin(canvas: CanvasItem, at: Vector2, scale: float, pop: float) -> void:
	var lift := sin(clampf(pop, 0.0, 1.0) * PI) * 18.0 * scale
	var lid_at := at + Vector2(0, -lift)
	canvas.draw_circle(at + Vector2(0, 16) * scale, 22.0 * scale, Color(0.08, 0.05, 0.04, 0.28))
	for i in 5:
		var y := 10.0 + float(i) * 5.0
		canvas.draw_arc(at + Vector2(0, y) * scale, (10.0 - float(i)) * scale, 0.2, PI - 0.2, 10, Color("C9B48A"), 2.4 * scale, true)
	poly(canvas, PackedVector2Array([
		at + Vector2(-16, -8) * scale,
		at + Vector2(16, -8) * scale,
		at + Vector2(20, 18) * scale,
		at + Vector2(-20, 18) * scale,
	]), Color("6B3A22"), 3.2 * scale)
	poly(canvas, PackedVector2Array([
		lid_at + Vector2(-18, -28) * scale,
		lid_at + Vector2(18, -28) * scale,
		lid_at + Vector2(22, -6) * scale,
		lid_at + Vector2(-22, -6) * scale,
	]), Color("8A4A28"), 3.2 * scale)
	canvas.draw_line(lid_at + Vector2(0, -26) * scale, lid_at + Vector2(0, -8) * scale, Color("F5C542"), 3.0 * scale, true)
	canvas.draw_line(lid_at + Vector2(-8, -18) * scale, lid_at + Vector2(8, -18) * scale, Color("F5C542"), 3.0 * scale, true)
	canvas.draw_circle(lid_at + Vector2(-8, -20) * scale, 2.4 * scale, INK)
	canvas.draw_circle(lid_at + Vector2(8, -20) * scale, 2.4 * scale, INK)


static func _fan(canvas: CanvasItem, at: Vector2, scale: float, spin: float) -> void:
	canvas.draw_circle(at + Vector2(0, 18) * scale, 16.0 * scale, Color(0.08, 0.05, 0.04, 0.28))
	poly(canvas, PackedVector2Array([
		at + Vector2(-8, 8) * scale,
		at + Vector2(8, 8) * scale,
		at + Vector2(12, 22) * scale,
		at + Vector2(-12, 22) * scale,
	]), Color("8A6230"), 3.0 * scale)
	canvas.draw_circle(at, 22.0 * scale, INK)
	canvas.draw_circle(at, 18.0 * scale, Color("D9C27A"))
	for i in 3:
		var ang := spin * 8.0 + float(i) * TAU / 3.0
		var tip := at + Vector2(cos(ang), sin(ang)) * 16.0 * scale
		var left := at + Vector2(cos(ang - 0.5), sin(ang - 0.5)) * 7.0 * scale
		var right := at + Vector2(cos(ang + 0.5), sin(ang + 0.5)) * 7.0 * scale
		poly(canvas, PackedVector2Array([tip, left, at, right]), Color("F4F0C8"), 2.2 * scale)
	canvas.draw_circle(at, 5.0 * scale, Color("3FAE5A"))
	canvas.draw_arc(at, 5.0 * scale, 0.0, TAU, 12, INK, 2.0 * scale, true)
	oval(canvas, at + Vector2(16, -16) * scale, 7.0 * scale, 9.0 * scale, Color("F7F4EA"), 2.2 * scale)
	canvas.draw_line(at + Vector2(16, -24) * scale, at + Vector2(16, -8) * scale, Color("3FAE5A"), 1.6 * scale, true)


static func _coil(canvas: CanvasItem, at: Vector2, scale: float, zap: float) -> void:
	canvas.draw_circle(at + Vector2(0, 16) * scale, 20.0 * scale, Color(0.08, 0.05, 0.04, 0.28))
	oval(canvas, at + Vector2(-10, 2) * scale, 12.0 * scale, 14.0 * scale, Color("D96A18"), 2.8 * scale)
	oval(canvas, at + Vector2(10, 2) * scale, 12.0 * scale, 14.0 * scale, Color("E07A22"), 2.8 * scale)
	oval(canvas, at, 18.0 * scale, 16.0 * scale, Color("F08A24"), 3.2 * scale)
	poly(canvas, PackedVector2Array([
		at + Vector2(-4, -16) * scale,
		at + Vector2(4, -16) * scale,
		at + Vector2(2, -26) * scale,
		at + Vector2(-2, -28) * scale,
	]), Color("3E6B2A"), 2.2 * scale)
	canvas.draw_colored_polygon(PackedVector2Array([
		at + Vector2(-8, -2) * scale,
		at + Vector2(-2, -8) * scale,
		at + Vector2(-1, -1) * scale,
	]), INK)
	canvas.draw_colored_polygon(PackedVector2Array([
		at + Vector2(8, -2) * scale,
		at + Vector2(2, -8) * scale,
		at + Vector2(1, -1) * scale,
	]), INK)
	canvas.draw_colored_polygon(PackedVector2Array([
		at + Vector2(-6, 6) * scale,
		at + Vector2(0, 12) * scale,
		at + Vector2(7, 5) * scale,
	]), Color("3A1810"))
	var coil_col := Color("F5C542") if zap <= 0.0 else Color("FFF4A8")
	for i in 4:
		canvas.draw_arc(at + Vector2(0, -2) * scale, (20.0 + float(i) * 3.0) * scale, -0.4, PI + 0.4, 14, coil_col, 2.0 * scale, true)
	if zap > 0.0:
		canvas.draw_circle(at + Vector2(0, -30) * scale, 6.0 * scale, Color("FFF4A8"))


static func _pit(canvas: CanvasItem, at: Vector2, scale: float, bubble: float) -> void:
	oval(canvas, at + Vector2(0, 6) * scale, 34.0 * scale, 16.0 * scale, Color("3A2418"), 3.4 * scale)
	oval(canvas, at + Vector2(0, 4) * scale, 28.0 * scale, 12.0 * scale, Color("5A2E78"), 2.4 * scale)
	oval(canvas, at + Vector2(-6, 2) * scale, 10.0 * scale, 5.0 * scale, Color("C9A15A"), 1.8 * scale)
	var bob := sin(bubble * 6.0) * 3.0 * scale
	canvas.draw_circle(at + Vector2(10, -2) * scale + Vector2(0, bob), 4.0 * scale, Color("E8C98A"))
	canvas.draw_arc(at + Vector2(10, -2) * scale + Vector2(0, bob), 4.0 * scale, 0.0, TAU, 10, INK, 1.6 * scale, true)
	canvas.draw_circle(at + Vector2(-12, 4) * scale, 3.0 * scale, Color("F5C542"))


static func _vfx_coffin(canvas: CanvasItem, origin: Vector2, dummy: Vector2, t: float, fade: float) -> void:
	burst(canvas, origin + Vector2(0, -20), 28.0 + t * 36.0, Color(0.96, 0.77, 0.26, 0.85 * fade), 9)
	var peak := dummy + Vector2(18, -90.0 * sin(clampf(t, 0.0, 1.0) * PI))
	canvas.draw_arc(peak, 16.0, 0.0, TAU, 16, Color(1, 1, 1, fade), 3.0, true)
	for i in 5:
		var p := origin + Vector2(-20.0 + float(i) * 10.0, -40.0 - t * 50.0 - float(i) * 4.0)
		canvas.draw_circle(p, 3.0, Color(0.96, 0.90, 0.55, fade))


static func _vfx_fan(canvas: CanvasItem, origin: Vector2, dummy: Vector2, t: float, fade: float, stats: Dictionary) -> void:
	var reach := float(stats.get("radius", 140.0)) * 0.55
	var cone := deg_to_rad(float(stats.get("cone_deg", 50.0)))
	var dir := (dummy - origin).angle()
	var pts := PackedVector2Array([origin])
	for i in 9:
		var ang := dir - cone * 0.5 + cone * float(i) / 8.0
		pts.append(origin + Vector2(cos(ang), sin(ang)) * (reach * (0.55 + t * 0.45)))
	canvas.draw_colored_polygon(pts, Color(0.55, 0.86, 0.42, 0.28 * fade))
	canvas.draw_polyline(pts, Color(0.18, 0.42, 0.16, fade), 3.0, true)
	for i in 6:
		var ang := dir + sin(t * 10.0 + float(i)) * cone * 0.35
		var p := origin + Vector2(cos(ang), sin(ang)) * (30.0 + t * reach)
		oval(canvas, p, 6.0, 8.0, Color(0.96, 0.96, 0.90, fade), 2.0)
	burst(canvas, dummy, 22.0 + t * 10.0, Color(0.45, 0.82, 0.38, 0.8 * fade), 8)


static func _vfx_coil(canvas: CanvasItem, origin: Vector2, dummy: Vector2, t: float, fade: float, stats: Dictionary) -> void:
	var hops := int(stats.get("chains", 2))
	var prev := origin + Vector2(0, -18)
	for hop in hops:
		var dest := dummy + Vector2(float(hop) * 18.0 - 12.0, -20.0 + float(hop % 2) * 10.0)
		_bolt(canvas, prev, dest, fade, t + float(hop) * 0.13)
		prev = dest
	burst(canvas, dummy + Vector2(0, -24), 26.0 + t * 18.0, Color(1.0, 0.92, 0.35, 0.85 * fade), 11)
	canvas.draw_circle(origin + Vector2(0, -28), 8.0 + t * 6.0, Color(1.0, 0.95, 0.55, fade))


static func _vfx_pit(canvas: CanvasItem, origin: Vector2, dummy: Vector2, t: float, fade: float, stats: Dictionary) -> void:
	var radius := float(stats.get("radius", 70.0)) * 0.42
	canvas.draw_circle(origin, radius * (0.8 + t * 0.3), Color(0.42, 0.22, 0.62, 0.28 * fade))
	canvas.draw_arc(origin, radius, 0.0, TAU, 24, Color(0.96, 0.77, 0.26, fade), 3.0, true)
	for i in 7:
		var ang := float(i) * 0.9 + t * 4.0
		var p := origin + Vector2(cos(ang), sin(ang) * 0.55) * (12.0 + float(i) * 4.0)
		canvas.draw_circle(p, 3.5, Color(0.90, 0.72, 0.32, fade))
	burst(canvas, dummy + Vector2(0, -10), 20.0, Color(0.95, 0.45, 0.18, 0.75 * fade), 8)
	canvas.draw_string(ThemeDB.fallback_font, dummy + Vector2(-28, -58), "FIRE x2", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.15, 0.08, 0.04, fade))


static func _bolt(canvas: CanvasItem, a: Vector2, b: Vector2, fade: float, seed: float) -> void:
	var pts := PackedVector2Array()
	pts.append(a)
	for i in range(1, 6):
		var u := float(i) / 6.0
		var mid := a.lerp(b, u)
		var n := Vector2(-(b.y - a.y), b.x - a.x).normalized()
		mid += n * sin(seed * 20.0 + float(i) * 2.2) * 10.0
		pts.append(mid)
	pts.append(b)
	canvas.draw_polyline(pts, Color(0.12, 0.10, 0.04, fade), 6.0, true)
	canvas.draw_polyline(pts, Color(1.0, 0.94, 0.45, fade), 3.0, true)
