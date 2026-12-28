extends Control
class_name ComicStampBadge

## Rubber-stamp mastery badge. Locked stamps stay faded cork; unlocked
## stamps sit at a jaunty comic angle with a thick ink ring.

const INK := Color("1A120C")
const LOCKED := Color("C9B48A")

var stamp_text := "INK"
var fill := Color("F5C542")
var unlocked := false
var tilt := -8.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(54, 54)


func configure(text: String, color: Color, is_unlocked: bool, angle: float = -8.0) -> void:
	stamp_text = text
	fill = color
	unlocked = is_unlocked
	tilt = angle
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	draw_set_transform(center, deg_to_rad(tilt), Vector2.ONE)
	var radius := minf(size.x, size.y) * 0.42
	var body := fill if unlocked else LOCKED
	var ink := INK if unlocked else Color("6B4A28")
	draw_circle(Vector2(2, 3), radius, Color(0.08, 0.04, 0.02, 0.35))
	draw_circle(Vector2.ZERO, radius, body)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, ink, 4.0, true)
	draw_arc(Vector2.ZERO, radius - 6.0, 0.0, TAU, 28, ink, 2.0, true)
	var font := ThemeDB.fallback_font
	var font_size := 13 if stamp_text.length() <= 3 else 10
	var text_size := font.get_string_size(stamp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2(-text_size.x * 0.5, text_size.y * 0.32)
	draw_string(font, pos + Vector2(1, 1), stamp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 0.96, 0.86, 0.55 if unlocked else 0.2))
	draw_string(font, pos, stamp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
