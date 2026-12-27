extends Control
class_name WaveSandboxSkullMeter

## Ten comic skulls. Filled skulls match the current Difficulty Rating.

const Ink := preload("res://scripts/sandbox/wave_sandbox_ink.gd")

var rating: int = 1
var caption: String = "1 SKULL"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(280, 52)


func set_rating(value: int) -> void:
	rating = clampi(value, 1, 10)
	caption = "%d SKULL%s" % [rating, "" if rating == 1 else "S"]
	queue_redraw()


func _draw() -> void:
	var skull_w := 22.0
	var gap := 6.0
	var total_w := 10.0 * skull_w + 9.0 * gap
	var origin := Vector2((size.x - total_w) * 0.5, 4.0)
	for i in 10:
		var filled := i < rating
		var center := origin + Vector2(i * (skull_w + gap) + skull_w * 0.5, 16.0)
		_draw_skull(center, filled)
	var font := ThemeDB.fallback_font
	var font_size := 14
	var text_size := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, Vector2((size.x - text_size.x) * 0.5, size.y - 4.0), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Ink.INK)


func _draw_skull(center: Vector2, filled: bool) -> void:
	var fill := Ink.CHERRY if filled else Ink.PAPER_DEEP
	if filled and rating >= 8:
		fill = Ink.PUMPKIN
	elif filled and rating >= 5:
		fill = Ink.GOLD
	draw_circle(center, 11.0, Ink.INK)
	draw_circle(center, 8.5, fill)
	draw_circle(center + Vector2(-3.2, -1.2), 2.1, Ink.INK)
	draw_circle(center + Vector2(3.2, -1.2), 2.1, Ink.INK)
	draw_rect(Rect2(center + Vector2(-4.0, 4.0), Vector2(8.0, 4.0)), Ink.INK)
	draw_rect(Rect2(center + Vector2(-3.0, 5.0), Vector2(1.6, 2.4)), fill)
	draw_rect(Rect2(center + Vector2(-0.8, 5.0), Vector2(1.6, 2.4)), fill)
	draw_rect(Rect2(center + Vector2(1.4, 5.0), Vector2(1.6, 2.4)), fill)
