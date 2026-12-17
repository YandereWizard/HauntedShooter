extends Control
class_name UpgradeGlyph

var kind: String = "damage"

func _ready() -> void:
	custom_minimum_size = Vector2(88, 88)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.46
	draw_circle(center, radius, Color("3A291C"))
	draw_arc(center, radius - 2.0, 0.0, TAU, 40, Color("F0D7A4"), 4.0, true)
	var ink := Color("F6E2B8")
	var accent := Color("F0A030")
	match kind:
		"damage":
			_bolt(center, accent)
		"fire_rate":
			_bullets(center, ink)
		"crit_chance":
			_star(center, 26.0, accent)
		"crit_damage":
			_star(center, 30.0, Color("FFD56A"))
			draw_circle(center + Vector2(18, -18), 7.0, Color("FFF6D8"))
		"pierce":
			_arrow(center, ink)
		"projectile_speed":
			_chevron(center, accent)
		"move_speed":
			_boots(center, ink)
		"repair":
			_plus(center, Color("7DCEA0"))
		"max_hp":
			_shield(center, Color("F0D7A4"))
		"xp_gain":
			draw_circle(center, 16.0, accent)
			_text_bar(center, ink)
		"reload_speed":
			_reload(center, accent)
		"rifle_line":
			_arrow(center, ink)
			draw_line(center + Vector2(-8, 14), center + Vector2(18, 14), Color("E07A5F"), 4.0, true)
		"smg_focus":
			_bullets(center, ink)
			draw_arc(center, 30.0, -0.5, 0.5, 12, accent, 3.0, true)
		"starter_pistol":
			_bullets(center, ink)
		"smg":
			_bullets(center, accent)
		"rifle":
			_arrow(center, ink)
		"shotgun":
			_chevron(center, accent)
		"crossbow":
			_arrow(center, Color("E07A5F"))
		_:
			draw_circle(center, 12.0, accent)

func _bolt(center: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-6, -24),
		center + Vector2(12, -2),
		center + Vector2(0, -2),
		center + Vector2(8, 24),
		center + Vector2(-12, 0),
		center + Vector2(0, 0),
	]), color)

func _bullets(center: Vector2, color: Color) -> void:
	for i in 3:
		var origin := center + Vector2(-16 + i * 14, 10 - i * 8)
		draw_line(origin, origin + Vector2(0, -22), color, 5.0, true)
		draw_circle(origin + Vector2(0, -22), 4.0, color)

func _star(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var angle := -PI * 0.5 + float(i) * TAU / 10.0
		var length := radius if i % 2 == 0 else radius * 0.42
		points.append(center + Vector2(cos(angle), sin(angle)) * length)
	draw_colored_polygon(points, color)

func _arrow(center: Vector2, color: Color) -> void:
	draw_line(center + Vector2(-24, 8), center + Vector2(16, -16), color, 5.0, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(8, -28),
		center + Vector2(26, -18),
		center + Vector2(10, -6),
	]), color)
	draw_line(center + Vector2(-6, 16), center + Vector2(10, 16), Color("E07A5F"), 4.0, true)

func _chevron(center: Vector2, color: Color) -> void:
	for i in 3:
		var x := -16.0 + float(i) * 14.0
		draw_line(center + Vector2(x, -14), center + Vector2(x + 12, 0), color, 5.0, true)
		draw_line(center + Vector2(x + 12, 0), center + Vector2(x, 14), color, 5.0, true)

func _boots(center: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-22, 6),
		center + Vector2(-8, 6),
		center + Vector2(-8, -8),
		center + Vector2(-16, -14),
		center + Vector2(-22, -4),
	]), color)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, 8),
		center + Vector2(22, 8),
		center + Vector2(22, -2),
		center + Vector2(8, -2),
		center + Vector2(4, -16),
		center + Vector2(-2, -8),
	]), color)

func _plus(center: Vector2, color: Color) -> void:
	draw_rect(Rect2(center + Vector2(-6, -20), Vector2(12, 40)), color, true)
	draw_rect(Rect2(center + Vector2(-20, -6), Vector2(40, 12)), color, true)

func _shield(center: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-20, -16),
		center + Vector2(20, -16),
		center + Vector2(20, 2),
		center + Vector2(0, 24),
		center + Vector2(-20, 2),
	]), color)
	draw_rect(Rect2(center + Vector2(-4, -8), Vector2(8, 18)), Color("3A291C"), true)
	draw_rect(Rect2(center + Vector2(-10, -2), Vector2(20, 6)), Color("3A291C"), true)

func _reload(center: Vector2, color: Color) -> void:
	draw_arc(center, 16.0, PI * 0.2, TAU * 0.85, 24, color, 4.0, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(8, -16),
		center + Vector2(18, -6),
		center + Vector2(6, -4),
	]), color)

func _text_bar(center: Vector2, color: Color) -> void:
	draw_line(center + Vector2(-10, 4), center + Vector2(-2, -8), color, 4.0, true)
	draw_line(center + Vector2(-2, -8), center + Vector2(4, 2), color, 4.0, true)
	draw_line(center + Vector2(4, 2), center + Vector2(12, -10), color, 4.0, true)
