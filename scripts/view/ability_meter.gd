extends Control
class_name AbilityMeter

## Self-contained charge meter. The HUD mounts it in AbilityGap, under the
## left-edge ammo and level lines. It draws a thin track and outlined text,
## the same way the rest of that HUD does. There is no panel behind it.

var ratio := 0.0
var meter_ready := false
var show_key := false
var caption := "Ability"

var _caption_label: Label
var _key: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = Vector2(220, 36)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	resized.connect(queue_redraw)
	_caption_label = Label.new()
	_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption_label.offset_left = 0.0
	_caption_label.offset_top = -24.0
	_caption_label.offset_right = -4.0
	_caption_label.offset_bottom = 0.0
	_caption_label.add_theme_font_size_override("font_size", 16)
	_caption_label.add_theme_color_override("font_color", Color("F6EBD4"))
	_caption_label.add_theme_constant_override("outline_size", 5)
	_caption_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_caption_label)
	_key = Control.new()
	_key.name = "AbilityKey"
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_key.offset_left = -26.0
	_key.offset_top = 12.0
	_key.offset_right = -2.0
	_key.offset_bottom = 34.0
	_key.draw.connect(_draw_key)
	add_child(_key)


func _process(_delta: float) -> void:
	var ink := Color("F0D48A") if meter_ready else Color("F6EBD4")
	_caption_label.add_theme_color_override("font_color", ink)
	_caption_label.text = caption
	_caption_label.offset_right = -30.0 if show_key else -4.0
	_key.visible = show_key
	if meter_ready:
		_key.queue_redraw()
		queue_redraw()


func _draw() -> void:
	var track := Rect2(0, 1, size.x, 6)
	draw_rect(track, Color(0.22, 0.16, 0.12, 0.95))
	var fill_w := maxf((track.size.x - 2.0) * clampf(ratio, 0.0, 1.0), 0.0)
	var fill := Color("7EC8F0")
	if meter_ready:
		var pulse := 0.75 + 0.25 * sin(float(Time.get_ticks_msec()) * 0.008)
		fill = Color(1.0, 0.82, 0.35).lerp(Color("FFF6D0"), pulse)
	if fill_w > 0.5:
		draw_rect(Rect2(track.position + Vector2(1, 1), Vector2(fill_w, track.size.y - 2)), fill)
	draw_rect(track, Color(0.91, 0.83, 0.65, 0.95), false, 1.0)


func _draw_key() -> void:
	if not show_key:
		return
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var cap := Rect2(0, 0, _key.size.x, _key.size.y)
	_key.draw_rect(cap.grow(1.0), Color(0, 0, 0, 0.92))
	_key.draw_rect(cap, Color("F6EBD4"))
	_key.draw_rect(Rect2(cap.position.x, cap.end.y - 3.0, cap.size.x, 3.0), Color("C9B89A"))
	_key.draw_rect(cap, Color("2A1C16"), false, 2.0)
	var letter := "E"
	var letter_size := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var at := cap.position + Vector2((cap.size.x - letter_size.x) * 0.5, cap.size.y * 0.74)
	_key.draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("2A1C16"))
