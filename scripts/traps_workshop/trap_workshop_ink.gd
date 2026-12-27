extends RefCounted
class_name TrapWorkshopInk

## Self-contained cartoon-comic chrome for the yard trap workshop.
## Thick ink, parchment cards, and navy blueprint panels.

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const PAPER_DEEP := Color("E8C98A")
const CREAM := Color("FFF4D6")
const CARD := Color("FFF8E6")
const NAVY := Color("1B2A4A")
const NAVY_DEEP := Color("10182C")
const BLUEPRINT := Color("243656")
const GRID := Color(0.55, 0.78, 0.95, 0.18)
const CHERRY := Color("E23D3D")
const PUMPKIN := Color("F08A24")
const GOLD := Color("F5C542")
const TEAL := Color("2EC4B6")
const VIOLET := Color("7B4DFF")
const MOSS := Color("3FAE5A")
const MUTED := Color("6B4A28")
const CREAM_TEXT := Color("FFF4D6")
const SCRAP := Color("C9B48A")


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
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_size = 0
	style.shadow_offset = Vector2(7, 7)
	style.shadow_color = Color(0.10, 0.06, 0.04, 0.55)
	return style


static func card_style(fill: Color = CARD, selected: bool = false) -> StyleBoxFlat:
	var style := paper_style(fill, 6 if selected else 5, 14)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	if selected:
		style.border_color = CHERRY
		style.set_border_width_all(7)
	return style


static func navy_style() -> StyleBoxFlat:
	var style := paper_style(BLUEPRINT, 7, 16)
	style.border_color = INK
	style.shadow_color = Color(0.04, 0.06, 0.12, 0.7)
	return style


static func badge_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(4)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


static func ink_button(text: String, on_pressed: Callable, fill: Color = GOLD, width: float = 180.0, height: float = 52.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, height)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 22)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_focus_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	node.add_theme_stylebox_override("normal", badge_style(fill))
	node.add_theme_stylebox_override("hover", badge_style(fill.lightened(0.12)))
	node.add_theme_stylebox_override("pressed", badge_style(fill.darkened(0.12)))
	node.add_theme_stylebox_override("disabled", badge_style(Color("C9B48A")))
	node.add_theme_stylebox_override("focus", badge_style(fill.lightened(0.12)))
	if on_pressed.is_valid():
		node.pressed.connect(on_pressed)
	return node


static func badge(text: String, fill: Color, font_size: int = 16) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", badge_style(fill))
	var label := ink_label(text, font_size, INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return panel


static func stars_text(tier: int) -> String:
	var filled := clampi(tier, 0, 3)
	var out := ""
	for i in 3:
		out += "★" if i < filled else "☆"
	return out
