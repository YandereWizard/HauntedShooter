extends RefCounted
class_name WeaponFoundryInk

## Bold cartoon-comic chrome for the Between-Wave Weapon Foundry.
## Thick ink outlines, warm parchment panels, halftone dots, and punchy
## yellow / cyan / crimson accent badges.

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const PAPER_DEEP := Color("E8C98A")
const CREAM := Color("FFF4D6")
const CARD := Color("FFF8E6")
const CHERRY := Color("E23D3D")
const PUMPKIN := Color("F08A24")
const GOLD := Color("F5C542")
const CYAN := Color("2EC4E6")
const TEAL := Color("2EC4B6")
const VIOLET := Color("7B4DFF")
const MOSS := Color("3FAE5A")
const MUTED := Color("6B4A28")
const SCRIM := Color(0.10, 0.05, 0.14, 0.88)
const LOCKED := Color("C9B48A")
const NIGHT := Color("241433")
const PANEL_PURPLE := Color("3A2154")
const SILVER := Color("D9E4EE")
const SALT := Color("F4F0C8")


static func fill_rect(node: Control) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0


static func ink_label(text: String, size: int, color: Color = INK, outline: int = 0) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	if outline > 0:
		node.add_theme_constant_override("outline_size", outline)
		node.add_theme_color_override("font_outline_color", INK)
	else:
		node.add_theme_color_override("font_shadow_color", Color(0.10, 0.06, 0.04, 0.28))
		node.add_theme_constant_override("shadow_offset_x", 2)
		node.add_theme_constant_override("shadow_offset_y", 2)
	return node


static func shout_label(text: String, size: int, fill: Color = CREAM) -> Label:
	return ink_label(text, size, fill, 10)


static func wrap_label(text: String, size: int, color: Color = INK) -> Label:
	var node := ink_label(text, size, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


static func paper_style(fill: Color = PAPER, border: int = 8, radius: int = 18) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.shadow_size = 0
	style.shadow_offset = Vector2(7, 7)
	style.shadow_color = Color(0.10, 0.06, 0.04, 0.55)
	return style


static func card_style(fill: Color = CARD, selected: bool = false) -> StyleBoxFlat:
	var style := paper_style(fill, 7 if selected else 5, 12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	if selected:
		style.border_color = CHERRY
		style.set_border_width_all(7)
	return style


static func badge_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(4)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style


static func ink_button(text: String, on_pressed: Callable, fill: Color = GOLD, width: float = 180.0, height: float = 48.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, height)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 18)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_focus_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	node.add_theme_stylebox_override("normal", badge_style(fill))
	node.add_theme_stylebox_override("hover", badge_style(fill.lightened(0.12)))
	node.add_theme_stylebox_override("pressed", badge_style(fill.darkened(0.12)))
	node.add_theme_stylebox_override("disabled", badge_style(LOCKED))
	node.add_theme_stylebox_override("focus", badge_style(fill.lightened(0.12)))
	if on_pressed.is_valid():
		node.pressed.connect(on_pressed)
	return node


static func badge(text: String, fill: Color, font_size: int = 14) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", badge_style(fill))
	var label := ink_label(text, font_size, INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return panel


static func draw_halftone(canvas: CanvasItem, rect: Rect2, color: Color = Color(0.42, 0.22, 0.10, 0.12), step: float = 16.0, radius: float = 2.2) -> void:
	var y := rect.position.y + 8.0
	while y < rect.end.y - 6.0:
		var x := rect.position.x + 8.0 + fmod(y, step)
		while x < rect.end.x - 6.0:
			canvas.draw_circle(Vector2(x, y), radius, color)
			x += step
		y += step


static func draw_panel_frame(canvas: CanvasItem, size: Vector2, fill: Color = PAPER) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), fill, true)
	canvas.draw_rect(Rect2(Vector2.ZERO, size), INK, false, 6.0)
	draw_halftone(canvas, Rect2(Vector2.ZERO, size))
	var tick := 16.0
	canvas.draw_line(Vector2(10, 10), Vector2(10 + tick, 10), INK, 3.0, true)
	canvas.draw_line(Vector2(10, 10), Vector2(10, 10 + tick), INK, 3.0, true)
	canvas.draw_line(Vector2(size.x - 10, 10), Vector2(size.x - 10 - tick, 10), INK, 3.0, true)
	canvas.draw_line(Vector2(size.x - 10, 10), Vector2(size.x - 10, 10 + tick), INK, 3.0, true)
	canvas.draw_line(Vector2(10, size.y - 10), Vector2(10 + tick, size.y - 10), INK, 3.0, true)
	canvas.draw_line(Vector2(10, size.y - 10), Vector2(10, size.y - 10 - tick), INK, 3.0, true)
	canvas.draw_line(Vector2(size.x - 10, size.y - 10), Vector2(size.x - 10 - tick, size.y - 10), INK, 3.0, true)
	canvas.draw_line(Vector2(size.x - 10, size.y - 10), Vector2(size.x - 10, size.y - 10 - tick), INK, 3.0, true)
