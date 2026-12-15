extends Control
class_name AbilityMeter

## Charge meter beside the gun line. A full meter gets a steady gold rim and a pulse.

var ratio := 0.0
var meter_ready := false
var caption := "Ability"

func _ready() -> void:
	custom_minimum_size = Vector2(250, 28)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _process(_delta: float) -> void:
	if meter_ready:
		queue_redraw()


func _draw() -> void:
	var bar := Rect2(0, 4, size.x, size.y - 8)
	draw_rect(bar, Color(0.08, 0.06, 0.1, 0.9))
	var fill_w := maxf((bar.size.x - 6.0) * clampf(ratio, 0.0, 1.0), 0.0)
	var fill := Color("7EC8F0")
	var rim := Color("8A7352")
	if meter_ready:
		var pulse := 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) * 0.008)
		fill = Color(1.0, 0.82, 0.35)
		rim = Color(1.0, 0.86, 0.45).lerp(Color("FFF6D0"), pulse)
		draw_rect(bar.grow(3.0), Color(1.0, 0.75, 0.25, 0.35 + 0.25 * pulse))
	if fill_w > 0.5:
		draw_rect(Rect2(bar.position + Vector2(3, 3), Vector2(fill_w, bar.size.y - 6)), fill)
	draw_rect(bar, rim, false, 3.0 if meter_ready else 2.0)
	var font := ThemeDB.fallback_font
	if font != null:
		var at := Vector2(8, bar.position.y + bar.size.y * 0.78)
		draw_string(font, at + Vector2(1, 1), caption, HORIZONTAL_ALIGNMENT_LEFT, bar.size.x - 12, 16, Color(0.1, 0.06, 0.04, 0.85))
		draw_string(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, bar.size.x - 12, 16, Color("FFF8E6"))
