extends RefCounted
class_name ComicEmoteInk

## Bold cartoon-comic chrome for the radial taunt wheel and speech bubbles.
## Thick ink outlines, cream paper, halftone dots, and punchy shout type.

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
const PINK := Color("FF5FA2")
const SKY := Color("4DB7FF")
const MUTED := Color("6B4A28")
const NIGHT := Color("241433")
const NIGHT_DEEP := Color("140C22")
const MOON := Color("FFE08A")
const SCRIM := Color(0.08, 0.04, 0.12, 0.22)
const ROOF := Color("5A3A28")
const ROOF_LIT := Color("7A5234")

const SLOT_FILLS: Array[Color] = [
	CHERRY, TEAL, GOLD, PUMPKIN, SKY, VIOLET, MOSS, PINK,
]


static func font() -> Font:
	return ThemeDB.fallback_font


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
	node.clip_text = false
	node.clip_contents = false
	node.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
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
	var node := ink_label(text, size, fill, 8)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return node


static func paper_style(fill: Color = PAPER, border: int = 8, radius: int = 18) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.shadow_size = 0
	style.shadow_offset = Vector2(7, 7)
	style.shadow_color = Color(0.10, 0.06, 0.04, 0.55)
	return style


static func badge_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(4)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


static func ink_button(text: String, on_pressed: Callable, fill: Color = GOLD, width: float = 220.0, height: float = 52.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, height)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.clip_text = false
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


static func text_size(text: String, font_size: int) -> Vector2:
	var face := font()
	if face == null:
		return Vector2(float(text.length()) * float(font_size) * 0.62, float(font_size) * 1.2)
	return face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)


static func draw_halftone(canvas: CanvasItem, rect: Rect2, color: Color, step: float = 11.0, radius: float = 1.7) -> void:
	var y := rect.position.y + 6.0
	var row := 0
	while y < rect.end.y - 4.0:
		var x := rect.position.x + 6.0 + (step * 0.5 if row % 2 == 1 else 0.0)
		while x < rect.end.x - 4.0:
			canvas.draw_circle(Vector2(x, y), radius, color)
			x += step
		y += step
		row += 1


static func draw_ink_round_rect(canvas: CanvasItem, rect: Rect2, fill: Color, radius: float = 16.0, border: float = 6.0) -> void:
	var outer := _round_poly(rect, radius)
	canvas.draw_colored_polygon(outer, INK)
	var inset := rect.grow(-border)
	var inner_radius := maxf(4.0, radius - border * 0.45)
	canvas.draw_colored_polygon(_round_poly(inset, inner_radius), fill)


static func _round_poly(rect: Rect2, radius: float, steps: int = 5) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var pts := PackedVector2Array()
	var corners: Array[Vector2] = [
		rect.position + Vector2(r, r),
		Vector2(rect.end.x - r, rect.position.y + r),
		rect.end - Vector2(r, r),
		Vector2(rect.position.x + r, rect.end.y - r),
	]
	var starts: Array[float] = [PI, -PI * 0.5, 0.0, PI * 0.5]
	for i in 4:
		for s in steps + 1:
			var ang := starts[i] + (PI * 0.5) * float(s) / float(steps)
			pts.append(corners[i] + Vector2(cos(ang), sin(ang)) * r)
	return pts
