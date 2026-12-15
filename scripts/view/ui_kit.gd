extends RefCounted
class_name UiKit

## Shared haunted-mansion controls. Decorative nodes stay mouse-transparent so
## a full-screen backdrop cannot eat clicks meant for the buttons.

static func label(text: String, size: int, color: Color = Color("F6EBD4")) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	node.add_theme_constant_override("shadow_offset_x", 2)
	node.add_theme_constant_override("shadow_offset_y", 2)
	return node

static func button(text: String, on_pressed: Callable, width: float = 440.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, 64)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 30)
	node.add_theme_color_override("font_color", Color("F6EBD4"))
	node.add_theme_color_override("font_hover_color", Color("FFF8E8"))
	node.add_theme_color_override("font_pressed_color", Color("E7D3A1"))
	node.add_theme_color_override("font_focus_color", Color("FFF8E8"))
	node.add_theme_color_override("font_disabled_color", Color("8A7A68"))
	var normal := _button_style(Color("3A2418"), Color("E7D3A1"))
	var hover := _button_style(Color("5A3824"), Color("F0D48A"))
	var pressed := _button_style(Color("2A1A12"), Color("C4A574"))
	var disabled := _button_style(Color("2A221C"), Color("6B5A48"))
	var focus := _button_style(Color("5A3824"), Color("F0A030"))
	focus.set_border_width_all(4)
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", pressed)
	node.add_theme_stylebox_override("disabled", disabled)
	node.add_theme_stylebox_override("focus", focus)
	node.pressed.connect(on_pressed)
	return node

static func line_edit(placeholder: String) -> LineEdit:
	var node := LineEdit.new()
	node.placeholder_text = placeholder
	node.custom_minimum_size = Vector2(440, 56)
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 26)
	node.add_theme_color_override("font_color", Color("2A1C16"))
	node.add_theme_color_override("font_placeholder_color", Color("8A6A48"))
	node.add_theme_color_override("caret_color", Color("2A1C16"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("F6E7C8")
	style.border_color = Color("C4A574")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	node.add_theme_stylebox_override("normal", style)
	node.add_theme_stylebox_override("focus", style)
	return node

static func panel() -> PanelContainer:
	var node := PanelContainer.new()
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.05, 0.07, 0.88)
	style.border_color = Color("E7D3A1")
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 36
	style.content_margin_right = 36
	style.content_margin_top = 28
	style.content_margin_bottom = 28
	node.add_theme_stylebox_override("panel", style)
	return node

static func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
