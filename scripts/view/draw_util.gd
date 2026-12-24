extends RefCounted
class_name DrawUtil

static func ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, points: int = 14) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	var poly := PackedVector2Array()
	for i in points:
		var angle := TAU * float(i) / float(points)
		poly.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	canvas.draw_colored_polygon(poly, color)

## Layered ellipse so a contact shadow falls off instead of reading as a hard stamp.
static func soft_ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, color: Color) -> void:
	if rx <= 0.0 or ry <= 0.0 or color.a <= 0.0:
		return
	ellipse(canvas, center, rx * 1.22, ry * 1.34, Color(color.r, color.g, color.b, color.a * 0.22), 22)
	ellipse(canvas, center, rx, ry, Color(color.r, color.g, color.b, color.a * 0.48), 20)
	ellipse(canvas, center, rx * 0.58, ry * 0.52, color, 16)
