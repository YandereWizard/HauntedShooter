extends Button

## Corner control that opens the pause menu. Drawn here so it does not depend
## on a gear glyph in the font.

func _ready() -> void:
	text = ""
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(46, 46)
	var empty := StyleBoxEmpty.new()
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(style_name, empty)

func _draw() -> void:
	var center := size * 0.5
	var plate := Color("1A120E")
	var gold := Color("E7D3A1")
	if not disabled and is_hovered():
		gold = Color("FFF6D8")
	draw_circle(center, 20.0, plate)
	draw_arc(center, 20.0, 0.0, TAU, 24, gold, 2.0, true)
	draw_arc(center, 7.0, 0.0, TAU, 16, gold, 2.0, true)
	for i in 8:
		var angle := float(i) / 8.0 * TAU
		var dir := Vector2(cos(angle), sin(angle))
		draw_line(center + dir * 10.0, center + dir * 16.0, gold, 3.0, true)
