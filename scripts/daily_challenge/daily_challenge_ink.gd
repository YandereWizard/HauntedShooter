extends RefCounted
class_name DailyChallengeInk

## Bold cartoon-comic chrome for the Daily Challenge corkboard.
## Thick ink outlines, parchment flyers, cork, wax seals, and punchy accents.

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const PAPER_DEEP := Color("E8C98A")
const CREAM := Color("FFF4D6")
const CARD := Color("FFF8E6")
const CORK := Color("C9843A")
const CORK_DEEP := Color("A86A2A")
const CORK_LIGHT := Color("E0A85A")
const WOOD := Color("6B3A1F")
const WOOD_DEEP := Color("3E2112")
const WOOD_LIGHT := Color("8C5230")
const CHERRY := Color("E23D3D")
const PUMPKIN := Color("F08A24")
const GOLD := Color("F5C542")
const TEAL := Color("2EC4B6")
const VIOLET := Color("7B4DFF")
const MOSS := Color("3FAE5A")
const MUTED := Color("6B4A28")
const WAX := Color("C4283A")
const WAX_DEEP := Color("8A1828")
const NIGHT := Color("2A1848")
const NIGHT_DEEP := Color("160E28")
const PIN_RED := Color("E23D3D")
const PIN_GOLD := Color("F5C542")
const PIN_VIOLET := Color("7B4DFF")

const MEDAL_COLORS := {
	"GOLD": GOLD,
	"SILVER": Color("D9D3C5"),
	"BRONZE": Color("D08A3A"),
	"NONE": PAPER_DEEP,
}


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
	style.set_border_width_all(maxi(border, 3))
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.shadow_size = 0
	style.shadow_offset = Vector2(5, 5)
	style.shadow_color = Color(0.10, 0.06, 0.04, 0.62)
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
	node.add_theme_font_size_override("font_size", 20)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_focus_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	node.add_theme_stylebox_override("normal", badge_style(fill))
	node.add_theme_stylebox_override("hover", badge_style(fill.lightened(0.12)))
	node.add_theme_stylebox_override("pressed", badge_style(fill.darkened(0.12)))
	node.add_theme_stylebox_override("disabled", badge_style(PAPER_DEEP))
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
