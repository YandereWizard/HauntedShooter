extends RefCounted
class_name ComicCodexInk

## Bold cartoon-comic chrome for the intro strip and lore field guide.
## Thick ink gutters, cream newsprint, halftone dots, and punchy stamps.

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
const NIGHT := Color("1B1430")
const SKY := Color("2A2158")
const HILL := Color("2F4A3A")
const SCRIM := Color(0.08, 0.04, 0.10, 0.82)
const LOCKED := Color("C9B48A")
const GUTTER := Color("120E18")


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
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	style.shadow_size = 0
	style.shadow_offset = Vector2(8, 8)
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


static func callout_style(fill: Color) -> StyleBoxFlat:
	var style := paper_style(fill, 6, 12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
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
	node.add_theme_stylebox_override("disabled", badge_style(LOCKED))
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


static func outlined_text(
	canvas: CanvasItem,
	text: String,
	pos: Vector2,
	size: int,
	fill: Color,
	outline_px: int = 8,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	width: float = -1.0
) -> void:
	var face := font()
	if outline_px > 0:
		canvas.draw_string_outline(face, pos, text, align, width, size, outline_px, INK)
	canvas.draw_string(face, pos, text, align, width, size, fill)


static func halftone(
	canvas: CanvasItem,
	rect: Rect2,
	dot: Color,
	spacing: float = 12.0,
	radius: float = 2.2,
	phase: float = 0.0
) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0 or spacing < 4.0:
		return
	var y := rect.position.y + spacing * 0.5
	var row := 0
	while y < rect.end.y:
		var x := rect.position.x + spacing * 0.5 + (spacing * 0.5 if row % 2 == 1 else 0.0) + phase
		while x < rect.end.x:
			if rect.has_point(Vector2(x, y)):
				canvas.draw_circle(Vector2(x, y), radius, dot)
			x += spacing
		y += spacing
		row += 1


static func ink_panel(canvas: CanvasItem, rect: Rect2, fill: Color, border: float = 8.0) -> void:
	canvas.draw_rect(rect.grow(border), INK, true)
	canvas.draw_rect(rect, fill, true)
	canvas.draw_rect(rect, INK, false, maxf(border * 0.45, 3.0))


static func caption_box(canvas: CanvasItem, rect: Rect2, text: String, fill: Color = GOLD) -> void:
	ink_panel(canvas, rect, fill, 5.0)
	_draw_wrapped(canvas, text, rect.grow(-8.0), 15, INK)


static func speech_bubble(canvas: CanvasItem, rect: Rect2, text: String, tail: Vector2) -> void:
	var bubble := rect
	canvas.draw_rect(bubble.grow(5.0), INK, true)
	canvas.draw_rect(bubble, CREAM, true)
	var tip := PackedVector2Array([
		Vector2(bubble.position.x + 28.0, bubble.end.y - 2.0),
		Vector2(bubble.position.x + 52.0, bubble.end.y - 2.0),
		tail,
	])
	canvas.draw_colored_polygon(tip, INK)
	var inner := PackedVector2Array([
		Vector2(bubble.position.x + 32.0, bubble.end.y - 4.0),
		Vector2(bubble.position.x + 48.0, bubble.end.y - 4.0),
		tail + Vector2(0.0, -6.0),
	])
	canvas.draw_colored_polygon(inner, CREAM)
	_draw_wrapped(canvas, text, bubble.grow(-8.0), 15, INK)


static func _draw_wrapped(canvas: CanvasItem, text: String, rect: Rect2, size: int, fill: Color) -> void:
	var face := font()
	var width := maxf(rect.size.x, 24.0)
	canvas.draw_multiline_string(face, rect.position + Vector2(0.0, float(size)), text, HORIZONTAL_ALIGNMENT_LEFT, width, size, 3, fill)


static func sfx_burst(canvas: CanvasItem, center: Vector2, text: String, fill: Color = CHERRY, spin: float = -0.18) -> void:
	starburst(canvas, center, 54.0, 34.0, 11, fill, spin)
	outlined_text(canvas, text, center + Vector2(-46.0, 8.0), 20, CREAM, 6, HORIZONTAL_ALIGNMENT_CENTER, 92.0)


static func starburst(
	canvas: CanvasItem,
	center: Vector2,
	outer_r: float,
	inner_r: float,
	points: int,
	fill: Color,
	spin: float = 0.0
) -> void:
	var poly := PackedVector2Array()
	var count := maxi(points, 5)
	for i in count * 2:
		var angle := spin + TAU * float(i) / float(count * 2) - PI * 0.5
		var radius := outer_r if i % 2 == 0 else inner_r
		poly.append(center + Vector2(cos(angle), sin(angle)) * radius)
	var ink := PackedVector2Array()
	for p in poly:
		ink.append(center + (p - center) * 1.10)
	canvas.draw_colored_polygon(ink, INK)
	canvas.draw_colored_polygon(poly, fill)
	_ink_loop(canvas, poly, 3.5)


static func _ink_loop(canvas: CanvasItem, poly: PackedVector2Array, width: float) -> void:
	if poly.size() < 2:
		return
	for i in poly.size():
		canvas.draw_line(poly[i], poly[(i + 1) % poly.size()], INK, width, true)
