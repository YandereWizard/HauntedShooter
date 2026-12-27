extends RefCounted
class_name CinematicInk

## Shared bold cartoon-comic drawing for cinematic cards and banners.
## Thick ink, halftone dots, tilted plates, and punchy outlined type.

const INK := Color("120E18")
const PAPER := Color("F8EBC8")
const CREAM := Color("FFF6DE")
const BRASS := Color("F0C975")
const HOT := Color("FF5A3C")
const MAGENTA := Color("E23B7A")
const CYAN := Color("5CE1E6")
const LIME := Color("8BE04A")
const PUMPKIN := Color("F08A22")
const PLUM := Color("5A2A8C")
const NIGHT := Color("1B1430")


static func font() -> Font:
	return ThemeDB.fallback_font


static func outlined_text(
	canvas: CanvasItem,
	text: String,
	pos: Vector2,
	size: int,
	fill: Color,
	outline: Color = INK,
	outline_px: int = 8,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	width: float = -1.0
) -> void:
	var face := font()
	if outline_px > 0:
		canvas.draw_string_outline(face, pos, text, align, width, size, outline_px, outline)
	canvas.draw_string(face, pos, text, align, width, size, fill)


static func text_width(text: String, size: int) -> float:
	return font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func halftone(
	canvas: CanvasItem,
	rect: Rect2,
	dot: Color,
	spacing: float = 14.0,
	radius: float = 2.4,
	phase: float = 0.0
) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0 or spacing < 4.0:
		return
	var y := rect.position.y + spacing * 0.5
	var row := 0
	while y < rect.end.y:
		var x := rect.position.x + spacing * 0.5 + (spacing * 0.5 if row % 2 == 1 else 0.0) + phase
		while x < rect.end.x:
			canvas.draw_circle(Vector2(x, y), radius, dot)
			x += spacing
		y += spacing
		row += 1


static func ink_rect(canvas: CanvasItem, rect: Rect2, fill: Color, border: float = 7.0) -> void:
	canvas.draw_rect(rect.grow(border), INK, true)
	canvas.draw_rect(rect, fill, true)
	canvas.draw_rect(rect, INK, false, maxf(border * 0.55, 3.0))


static func tilted_plate(
	canvas: CanvasItem,
	center: Vector2,
	size: Vector2,
	fill: Color,
	tilt: float,
	border: float = 8.0
) -> PackedVector2Array:
	var poly := _rotated_rect(center, size, tilt)
	var outer := _rotated_rect(center, size + Vector2(border * 2.0, border * 2.0), tilt)
	canvas.draw_colored_polygon(outer, INK)
	canvas.draw_colored_polygon(poly, fill)
	_ink_loop(canvas, poly, maxf(border * 0.45, 3.0))
	return poly


static func slash_panel(
	canvas: CanvasItem,
	rect: Rect2,
	fill: Color,
	slash: float = 86.0,
	border: float = 10.0
) -> PackedVector2Array:
	var poly := PackedVector2Array([
		rect.position + Vector2(slash, 0.0),
		rect.position + Vector2(rect.size.x, 0.0),
		rect.position + Vector2(rect.size.x - slash, rect.size.y),
		rect.position + Vector2(0.0, rect.size.y),
	])
	var outer := PackedVector2Array([
		poly[0] + Vector2(-border, -border),
		poly[1] + Vector2(border, -border),
		poly[2] + Vector2(border, border),
		poly[3] + Vector2(-border, border),
	])
	canvas.draw_colored_polygon(outer, INK)
	canvas.draw_colored_polygon(poly, fill)
	_ink_loop(canvas, poly, maxf(border * 0.4, 4.0))
	return poly


static func starburst(
	canvas: CanvasItem,
	center: Vector2,
	outer_r: float,
	inner_r: float,
	points: int,
	fill: Color,
	spin: float = 0.0
) -> void:
	var poly := PackedVector2Array()
	var count := maxi(points, 5)
	for i in count * 2:
		var angle := spin + TAU * float(i) / float(count * 2) - PI * 0.5
		var radius := outer_r if i % 2 == 0 else inner_r
		poly.append(center + Vector2(cos(angle), sin(angle)) * radius)
	var ink := PackedVector2Array()
	for p in poly:
		ink.append(center + (p - center) * 1.08)
	canvas.draw_colored_polygon(ink, INK)
	canvas.draw_colored_polygon(poly, fill)
	_ink_loop(canvas, poly, 4.0)


static func speed_lines(canvas: CanvasItem, origin: Vector2, dir: Vector2, count: int, length: float, color: Color) -> void:
	var n := dir.normalized()
	var side := Vector2(-n.y, n.x)
	for i in count:
		var t := (float(i) / float(maxi(count - 1, 1))) - 0.5
		var start := origin + side * t * 220.0
		var thick := 3.0 + float(i % 3)
		canvas.draw_line(start, start + n * length, color, thick, true)


static func burst_ring(canvas: CanvasItem, center: Vector2, radius: float, color: Color, rays: int = 14) -> void:
	for i in rays:
		var angle := TAU * float(i) / float(rays)
		var inner := center + Vector2(cos(angle), sin(angle)) * (radius * 0.72)
		var outer := center + Vector2(cos(angle), sin(angle)) * (radius * 1.18)
		canvas.draw_line(inner, outer, color, 5.0, true)
	canvas.draw_arc(center, radius, 0.0, TAU, 36, INK, 8.0, true)
	canvas.draw_arc(center, radius - 6.0, 0.0, TAU, 36, color, 4.0, true)


static func _rotated_rect(center: Vector2, size: Vector2, tilt: float) -> PackedVector2Array:
	var half := size * 0.5
	var corners: Array[Vector2] = [
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y),
	]
	var poly := PackedVector2Array()
	var c := cos(tilt)
	var s := sin(tilt)
	for corner in corners:
		poly.append(center + Vector2(corner.x * c - corner.y * s, corner.x * s + corner.y * c))
	return poly


static func _ink_loop(canvas: CanvasItem, poly: PackedVector2Array, width: float) -> void:
	if poly.size() < 2:
		return
	for i in poly.size():
		canvas.draw_line(poly[i], poly[(i + 1) % poly.size()], INK, width, true)
