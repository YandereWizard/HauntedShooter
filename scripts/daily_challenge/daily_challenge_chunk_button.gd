extends Button
class_name DailyChallengeChunkButton

## Chunky comic action button with hover squash and a hard ink shadow.

const Ink := preload("res://scripts/daily_challenge/daily_challenge_ink.gd")

var fill := Color("F08A24")


func setup(label: String, on_pressed: Callable, color: Color, width: float, height: float) -> void:
	text = label
	fill = color
	custom_minimum_size = Vector2(width, height)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = Vector2(width, height) * 0.5
	add_theme_font_size_override("font_size", 22)
	add_theme_color_override("font_color", Ink.INK)
	add_theme_color_override("font_hover_color", Ink.INK)
	add_theme_color_override("font_pressed_color", Ink.INK)
	add_theme_color_override("font_focus_color", Ink.INK)
	var normal := Ink.badge_style(fill)
	normal.set_border_width_all(4)
	normal.shadow_offset = Vector2(5, 5)
	normal.shadow_color = Color(0.10, 0.06, 0.04, 0.7)
	normal.shadow_size = 0
	var hover := Ink.badge_style(fill.lightened(0.14))
	hover.set_border_width_all(5)
	var down := Ink.badge_style(fill.darkened(0.12))
	down.set_border_width_all(4)
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", down)
	add_theme_stylebox_override("focus", hover)
	if on_pressed.is_valid():
		self.pressed.connect(on_pressed)
	mouse_entered.connect(_squash_hover)
	mouse_exited.connect(_squash_rest)
	button_down.connect(_squash_press)
	button_up.connect(_squash_hover)


func _squash_hover() -> void:
	scale = Vector2(1.06, 0.94)


func _squash_press() -> void:
	scale = Vector2(0.94, 1.08)


func _squash_rest() -> void:
	scale = Vector2.ONE
