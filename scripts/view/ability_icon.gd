extends Control
class_name AbilityIcon

## Flat cartoon mark for one ability. Drawn, not a texture, so the cards and
## the meter share one picture.

var kind: String = "flask"

func _ready() -> void:
	custom_minimum_size = Vector2(72, 72)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.46
	draw_circle(center, radius, Color("2A1C16"))
	draw_arc(center, radius - 3.0, 0.0, TAU, 32, Color("F0D7A4"), 4.0, true)
	match kind:
		"salt":
			_salt(center)
		"spectral":
			_ghost(center)
		"prayer":
			_prayer(center)
		"belfry_toll":
			_belfry(center)
		"grave_briar":
			_briar(center)
		_:
			_flask(center)


func _flask(center: Vector2) -> void:
	var body := Rect2(center + Vector2(-12, -8), Vector2(24, 30))
	draw_rect(body, Color("1C4C86"), false, 3.0)
	draw_rect(Rect2(body.position + Vector2(3, 8), Vector2(18, 16)), Color("7EC8F0"))
	draw_rect(Rect2(center + Vector2(-6, -18), Vector2(12, 10)), Color("E7C48A"))
	draw_circle(center + Vector2(16, 8), 5.0, Color("D6F4FF"))
	draw_circle(center + Vector2(-16, 14), 4.0, Color("9AD7F5"))


func _salt(center: Vector2) -> void:
	draw_line(center + Vector2(-24, 8), center + Vector2(24, 8), Color("FFF6D0"), 8.0, true)
	draw_line(center + Vector2(-24, 8), center + Vector2(24, 8), Color("FFFFFF"), 3.0, true)
	for i in 5:
		var x := -20.0 + float(i) * 10.0
		draw_circle(center + Vector2(x, -6.0 if i % 2 == 0 else 0.0), 3.5, Color("FFFBEA"))
	draw_rect(Rect2(center + Vector2(-26, 2), Vector2(6, 14)), Color("C9B89A"))
	draw_rect(Rect2(center + Vector2(20, 2), Vector2(6, 14)), Color("C9B89A"))


func _ghost(center: Vector2) -> void:
	draw_line(center + Vector2(-22, 6), center + Vector2(18, -8), Color("9EE7FF"), 8.0, true)
	draw_line(center + Vector2(-22, 6), center + Vector2(18, -8), Color("F4FEFF"), 3.0, true)
	draw_circle(center + Vector2(18, -8), 7.0, Color("E8FBFF"))
	draw_arc(center, 20.0, -0.6, 2.4, 18, Color("7EC8F0"), 3.0, true)


func _prayer(center: Vector2) -> void:
	draw_arc(center, 22.0, 0.0, TAU, 28, Color("F0D48A"), 3.0, true)
	draw_arc(center, 16.0, 0.0, TAU, 24, Color("FFE9A8"), 2.0, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -18),
		center + Vector2(14, -4),
		center + Vector2(10, 16),
		center + Vector2(-10, 16),
		center + Vector2(-14, -4),
	]), Color("F6E7C8"))
	draw_line(center + Vector2(0, -10), center + Vector2(0, 12), Color("C9A227"), 3.0, true)
	draw_line(center + Vector2(-8, -1), center + Vector2(8, -1), Color("C9A227"), 3.0, true)
	draw_circle(center + Vector2(0, -18), 3.2, Color("FFF6D0"))


func _belfry(center: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-16, -6),
		center + Vector2(16, -6),
		center + Vector2(20, 16),
		center + Vector2(-20, 16),
	]), Color("8A6230"))
	draw_rect(Rect2(center + Vector2(-6, -20), Vector2(12, 16)), Color("C89B54"))
	draw_circle(center + Vector2(0, 18), 5.0, Color("F5B951"))
	draw_arc(center, 26.0, 0.2, 2.9, 16, Color("F5E9D3"), 2.0, true)


func _briar(center: Vector2) -> void:
	draw_line(center + Vector2(-18, 16), center + Vector2(-6, -16), Color("5CE1B8"), 3.0, true)
	draw_line(center + Vector2(4, 18), center + Vector2(16, -14), Color("2C3B35"), 3.0, true)
	draw_line(center + Vector2(-8, 10), center + Vector2(18, 4), Color("8E2E2B"), 2.4, true)
	draw_circle(center + Vector2(-6, -16), 4.0, Color("B58E5A"))
	draw_circle(center + Vector2(16, -14), 3.4, Color("5CE1B8"))
