extends Control
class_name ComicProgressBar

## Bold ink progress bar with a comic halftone fill.

const INK := Color("1A120C")
const TRACK := Color("F4E2B8")

var ratio := 0.0
var fill := Color("F5C542")
var caption := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(120, 22)


func set_progress(value: float, color: Color, text: String = "") -> void:
	ratio = clampf(value, 0.0, 1.0)
	fill = color
	caption = text
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, INK)
	var inner := rect.grow(-3.0)
	draw_rect(inner, TRACK)
	if ratio > 0.0:
		var filled := Rect2(inner.position, Vector2(inner.size.x * ratio, inner.size.y))
		draw_rect(filled, fill)
		_halftone(filled)
	draw_rect(inner, INK, false, 2.0)
	if caption != "":
		var font := ThemeDB.fallback_font
		var font_size := 12
		var text_size := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pos := Vector2((size.x - text_size.x) * 0.5, (size.y + text_size.y) * 0.5 - 2.0)
		draw_string(font, pos + Vector2(1, 1), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("FFF8E6"))
		draw_string(font, pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)


func _halftone(filled: Rect2) -> void:
	var y := filled.position.y + 3.0
	var row := 0
	while y < filled.end.y - 2.0:
		var x := filled.position.x + 3.0 + (4.0 if row % 2 == 1 else 0.0)
		while x < filled.end.x - 2.0:
			draw_circle(Vector2(x, y), 1.3, Color(0.10, 0.07, 0.05, 0.28))
			x += 7.0
		y += 6.0
		row += 1
