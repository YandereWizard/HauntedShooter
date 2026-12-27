extends RefCounted
class_name AnnouncerInk

## Bold cartoon-comic chrome for killstreak medals and the combo meter.
## Thick ink outlines, cream paper, tilted ribbons, and Halloween accents.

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
const NIGHT := Color("1B2430")
const NIGHT_DEEP := Color("121820")
const MOON := Color("FFE08A")
const SCRIM := Color(0.08, 0.04, 0.10, 0.55)

const MEDAL_COLORS := {
	"double_tap": GOLD,
	"triple_spook": TEAL,
	"crypt_sweep": PUMPKIN,
	"bone_collector": CREAM,
	"graveyard_shift": VIOLET,
	"undead_legend": PINK,
	"boss_buster": CHERRY,
	"close_shave": SKY,
}


static func medal_color(medal_id: String) -> Color:
	return MEDAL_COLORS.get(medal_id, GOLD)


static func font() -> Font:
	return ThemeDB.fallback_font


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


static func ink_button(text: String, on_pressed: Callable, fill: Color = GOLD, width: float = 168.0, height: float = 44.0) -> Button:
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
	var normal := badge_style(fill)
	var hover := badge_style(fill.lightened(0.12))
	var pressed := badge_style(fill.darkened(0.12))
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", pressed)
	node.add_theme_stylebox_override("focus", hover)
	if on_pressed.is_valid():
		node.pressed.connect(on_pressed)
	return node


static func star_points(center: Vector2, outer: float, inner: float, spikes: int, spin: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var count := maxi(spikes, 3) * 2
	for i in count:
		var radius := outer if i % 2 == 0 else inner
		var angle := spin - PI * 0.5 + TAU * float(i) / float(count)
		pts.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return pts


static func draw_starburst(canvas: CanvasItem, center: Vector2, outer: float, inner: float, fill: Color, spikes: int = 12, spin: float = 0.0) -> void:
	var outline := star_points(center, outer + 7.0, inner + 5.0, spikes, spin)
	canvas.draw_colored_polygon(outline, INK)
	canvas.draw_colored_polygon(star_points(center, outer, inner, spikes, spin), fill)
	canvas.draw_colored_polygon(star_points(center, inner * 0.72, inner * 0.38, spikes, spin + 0.18), fill.lightened(0.18))


static func draw_halftone(canvas: CanvasItem, rect: Rect2, color: Color, step: float = 9.0, radius: float = 1.7) -> void:
	var y := rect.position.y + step * 0.5
	var row := 0
	while y < rect.end.y:
		var x := rect.position.x + step * 0.5 + (step * 0.5 if row % 2 == 1 else 0.0)
		while x < rect.end.x:
			canvas.draw_circle(Vector2(x, y), radius, color)
			x += step
		y += step
		row += 1


static func draw_tilted_ribbon(canvas: CanvasItem, center: Vector2, size: Vector2, fill: Color, tilt: float = -0.12) -> void:
	var xf := Transform2D(tilt, center)
	var half := size * 0.5
	var corners := PackedVector2Array([
		xf * Vector2(-half.x, -half.y),
		xf * Vector2(half.x, -half.y),
		xf * Vector2(half.x, half.y),
		xf * Vector2(-half.x, half.y),
	])
	var shadow := PackedVector2Array()
	for point in corners:
		shadow.append(point + Vector2(6, 7))
	canvas.draw_colored_polygon(shadow, Color(0.10, 0.06, 0.04, 0.45))
	var outline := PackedVector2Array()
	for point in corners:
		outline.append(center + (point - center) * 1.06)
	canvas.draw_colored_polygon(outline, INK)
	canvas.draw_colored_polygon(corners, fill)
	var local := Rect2(-half + Vector2(8, 6), size - Vector2(16, 12))
	canvas.draw_set_transform(center, tilt, Vector2.ONE)
	draw_halftone(canvas, local, Color(INK, 0.16), 8.0, 1.5)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_outlined_text(canvas: CanvasItem, pos: Vector2, text: String, size: int, fill: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var face := font()
	canvas.draw_string_outline(face, pos, text, align, width, size, 8, INK)
	canvas.draw_string(face, pos, text, align, width, size, fill)
