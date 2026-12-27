extends Control
class_name DailyChallengeWaxSeal

## Comic wax seal stamped on the daily flyer.

const Ink := preload("res://scripts/daily_challenge/daily_challenge_ink.gd")

var caption := "DAILY"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(96, 96)


func set_caption(text: String) -> void:
	caption = text
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.40
	draw_circle(center + Vector2(5, 6), radius, Color(0.10, 0.06, 0.04, 0.40))
	_blob(center, radius + 6.0, Ink.INK)
	_blob(center, radius, Ink.WAX)
	draw_circle(center, radius * 0.70, Ink.WAX_DEEP)
	draw_arc(center, radius * 0.76, 0.0, TAU, 32, Ink.GOLD, 4.0, true)
	draw_circle(center + Vector2(-radius * 0.28, -radius * 0.30), radius * 0.16, Color(1, 0.85, 0.85, 0.35))
	var font := ThemeDB.fallback_font
	var font_size := 15
	var text_size := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var origin := center - text_size * 0.5 + Vector2(0, text_size.y * 0.38)
	draw_string(font, origin + Vector2(2, 2), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Ink.INK)
	draw_string(font, origin, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Ink.CREAM)


func _blob(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius, color)
	for i in 8:
		var angle := float(i) * TAU / 8.0 + 0.2
		var bump := center + Vector2(cos(angle), sin(angle)) * (radius * 0.78)
		draw_circle(bump, radius * 0.28, color)
