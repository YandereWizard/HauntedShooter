extends RefCounted
class_name WaveSandboxInk

## Bold cartoon-comic chrome for the Custom Wave Builder.
## Thick ink outlines, cream paper, and playful Halloween fills.

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const PAPER_DEEP := Color("E8C98A")
const CREAM := Color("FFF4D6")
const CARD := Color("FFF8E6")
const CHERRY := Color("E23D3D")
const PUMPKIN := Color("F08A24")
const GOLD := Color("F5C542")
const TEAL := Color("2EC4B6")
const VIOLET := Color("7B4DFF")
const MOSS := Color("3FAE5A")
const MUTED := Color("6B4A28")
const NIGHT := Color("241433")
const NIGHT_DEEP := Color("140A1C")
const HILL := Color("3FAE5A")
const HILL_DARK := Color("2A7A40")
const LOCKED := Color("C9B48A")
const SCRIM := Color(0.08, 0.04, 0.10, 0.55)

const ENEMY_COLORS := {
	"shambler": Color("7BC96F"),
	"runner": Color("F5C542"),
	"pumpkin_brute": Color("F08A24"),
	"chapel_ghost": Color("7B4DFF"),
	"rindwalker": Color("E23D3D"),
	"choirless_bishop": Color("2EC4B6"),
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
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.shadow_size = 0
	style.shadow_offset = Vector2(6, 6)
	style.shadow_color = Color(0.10, 0.06, 0.04, 0.55)
	return style


static func card_style(fill: Color = CARD, selected: bool = false) -> StyleBoxFlat:
	var style := paper_style(fill, 6 if selected else 5, 14)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	if selected:
		style.border_color = CHERRY
		style.set_border_width_all(7)
	return style


static func badge_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(4)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


static func pill_style(fill: Color, on: bool = false) -> StyleBoxFlat:
	var style := badge_style(fill if on else CREAM)
	style.set_corner_radius_all(18)
	style.set_border_width_all(5 if on else 4)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


static func ink_button(text: String, on_pressed: Callable, fill: Color = GOLD, width: float = 160.0, height: float = 44.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, height)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 18 if height < 50.0 else 22)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_focus_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	var normal := badge_style(fill)
	var hover := badge_style(fill.lightened(0.12))
	var pressed := badge_style(fill.darkened(0.12))
	var disabled := badge_style(LOCKED)
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", pressed)
	node.add_theme_stylebox_override("disabled", disabled)
	node.add_theme_stylebox_override("focus", hover)
	if on_pressed.is_valid():
		node.pressed.connect(on_pressed)
	return node


static func line_edit(placeholder: String) -> LineEdit:
	var node := LineEdit.new()
	node.placeholder_text = placeholder
	node.custom_minimum_size = Vector2(220, 42)
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 18)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_placeholder_color", MUTED)
	node.add_theme_color_override("caret_color", CHERRY)
	node.add_theme_color_override("font_selected_color", INK)
	node.add_theme_color_override("selection_color", Color("F5C542", 0.55))
	var normal := StyleBoxFlat.new()
	normal.bg_color = CREAM
	normal.border_color = INK
	normal.set_border_width_all(4)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var focus := normal.duplicate()
	focus.border_color = CHERRY
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("focus", focus)
	node.add_theme_stylebox_override("read_only", normal)
	return node


static func badge(text: String, fill: Color, font_size: int = 14) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", badge_style(fill))
	var label := ink_label(text, font_size, INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return panel


static func enemy_color(enemy_id: String) -> Color:
	return ENEMY_COLORS.get(enemy_id, GOLD)
