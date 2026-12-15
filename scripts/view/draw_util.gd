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
