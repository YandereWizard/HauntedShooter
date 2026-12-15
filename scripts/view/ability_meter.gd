extends Control
class_name AbilityMeter

## Self-contained charge meter. It fills whatever slot it is parented to.
## The HUD mounts it in the control named AbilityGap, which sits with the ammo
## readout. A later HUD that leaves that same gap can drop this node in
## without the meter knowing about the rest of the bar.

var ratio := 0.0
var meter_ready := false
var show_key := false
var caption := "Ability"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# The slot owns the width. This only keeps a readable bar if the parent
	# has not been given a size yet.
	custom_minimum_size = Vector2(220, 28)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _process(_delta: float) -> void:
	if meter_ready:
		queue_redraw()


func _draw() -> void:
	var bar := Rect2(0, 2, size.x, maxf(size.y - 4.0, 18.0))
	draw_rect(bar, Color(0.08, 0.06, 0.1, 0.92))
	var fill_w := maxf((bar.size.x - 6.0) * clampf(ratio, 0.0, 1.0), 0.0)
	var fill := Color("7EC8F0")
	var rim := Color("8A7352")
	if meter_ready:
		var pulse := 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) * 0.008)
		fill = Color(1.0, 0.82, 0.35)
		rim = Color(1.0, 0.86, 0.45).lerp(Color("FFF6D0"), pulse)
		draw_rect(bar.grow(2.0), Color(1.0, 0.75, 0.25, 0.28 + 0.2 * pulse))
	if fill_w > 0.5:
		draw_rect(Rect2(bar.position + Vector2(3, 3), Vector2(fill_w, bar.size.y - 6)), fill)
	draw_rect(bar, rim, false, 2.0)
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var reserve := 34.0 if show_key else 8.0
	var text := caption
	var baseline := bar.position.y + bar.size.y * 0.74
	var text_width := bar.size.x - reserve - 10.0
	if meter_ready:
		# Dark ink on the gold fill. Cream-on-yellow was unreadable.
		draw_string(font, Vector2(10, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, text_width, 15, Color("2A1C16"))
	else:
		draw_string(font, Vector2(11, baseline + 1), text, HORIZONTAL_ALIGNMENT_LEFT, text_width, 15, Color(0.08, 0.05, 0.04, 0.8))
		draw_string(font, Vector2(10, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, text_width, 15, Color("FFF8E6"))
	if show_key:
		_keycap(Rect2(bar.end.x - 30.0, bar.position.y + 3.0, 22.0, bar.size.y - 6.0), font)


func _keycap(cap: Rect2, font: Font) -> void:
	draw_rect(cap.grow(1.0), Color("2A1C16"))
	draw_rect(cap, Color("F6EBD4"))
	draw_rect(Rect2(cap.position.x, cap.end.y - 3.0, cap.size.x, 3.0), Color("C9B89A"))
	draw_rect(cap, Color("2A1C16"), false, 2.0)
	var letter := "E"
	var letter_size := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var at := cap.position + Vector2((cap.size.x - letter_size.x) * 0.5, cap.size.y * 0.74)
	draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("2A1C16"))
