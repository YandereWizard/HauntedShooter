extends Label

## Brief "Testing: On/Off" line. Wall-clock, so a pause menu does not freeze it.

var _left := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	visible = false
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -280.0
	offset_right = 280.0
	offset_top = 128.0
	offset_bottom = 176.0
	add_theme_font_size_override("font_size", 28)
	add_theme_color_override("font_color", Color("F6EBD4"))
	add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.05, 0.92))
	add_theme_constant_override("shadow_offset_x", 0)
	add_theme_constant_override("shadow_offset_y", 2)
	add_theme_constant_override("outline_size", 8)
	add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.05, 0.88))


func flash(on: bool) -> void:
	text = "Testing: On" if on else "Testing: Off"
	visible = true
	_left = 1.2
	modulate.a = 1.0
	move_to_front()


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	if _left <= 0.0:
		visible = false
		return
	modulate.a = 1.0 if _left > 0.32 else clampf(_left / 0.32, 0.0, 1.0)
