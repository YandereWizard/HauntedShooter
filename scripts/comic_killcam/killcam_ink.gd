extends RefCounted
class_name KillcamInk

## Bold cartoon-comic chrome for the boss freeze-frame and Issue stats card.
## Thick ink, cream paper, diagonal speedlines, and a halftone vignette.

const Cinematic := preload("res://scripts/cinematics/cinematic_ink.gd")

const INK := Color("120E18")
const PAPER := Color("F8EBC8")
const CREAM := Color("FFF6DE")
const BRASS := Color("F0C975")
const HOT := Color("FF5A3C")
const MAGENTA := Color("E23B7A")
const CYAN := Color("5CE1E6")
const LIME := Color("8BE04A")
const PUMPKIN := Color("F08A22")
const PLUM := Color("5A2A8C")
const NIGHT := Color("1B1430")
const TEAL := Color("2EC4B6")
const MUTED := Color("6B4A28")
const SCRIM := Color(0.08, 0.04, 0.10, 0.78)

const GRADE_FILL := {
	"S+": BRASS,
	"S": Color("FFE27A"),
	"A": TEAL,
	"B": PUMPKIN,
	"C": HOT,
}


static func font() -> Font:
	return Cinematic.font()


static func outlined_text(
	canvas: CanvasItem,
	text: String,
	pos: Vector2,
	size: int,
	fill: Color,
	outline: Color = INK,
	outline_px: int = 8,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	width: float = -1.0
) -> void:
	Cinematic.outlined_text(canvas, text, pos, size, fill, outline, outline_px, align, width)


static func text_width(text: String, size: int) -> float:
	return Cinematic.text_width(text, size)


static func halftone(
	canvas: CanvasItem,
	rect: Rect2,
	dot: Color,
	spacing: float = 14.0,
	radius: float = 2.4,
	phase: float = 0.0
) -> void:
	Cinematic.halftone(canvas, rect, dot, spacing, radius, phase)


static func starburst(
	canvas: CanvasItem,
	center: Vector2,
	outer_r: float,
	inner_r: float,
	points: int,
	fill: Color,
	spin: float = 0.0
) -> void:
	Cinematic.starburst(canvas, center, outer_r, inner_r, points, fill, spin)


static func ink_label(text: String, size: int, color: Color = INK, outline: int = 0) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.clip_text = false
	node.autowrap_mode = TextServer.AUTOWRAP_OFF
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
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	style.shadow_size = 0
	style.shadow_offset = Vector2(10, 10)
	style.shadow_color = Color(0.10, 0.06, 0.04, 0.55)
	return style


static func badge_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(4)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


static func ink_button(text: String, on_pressed: Callable, fill: Color = BRASS, width: float = 240.0, height: float = 64.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, height)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.clip_text = false
	node.add_theme_font_size_override("font_size", 26)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_focus_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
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


static func fill_rect(node: Control) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0


static func diagonal_speedlines(
	canvas: CanvasItem,
	view: Vector2,
	color: Color,
	count: int = 28,
	phase: float = 0.0
) -> void:
	if view.x < 32.0 or view.y < 32.0:
		return
	var dir := Vector2(1.0, -0.58).normalized()
	var side := Vector2(-dir.y, dir.x)
	var origin := view * 0.5
	var span := view.length()
	for i in count:
		var t := (float(i) / float(maxi(count - 1, 1))) - 0.5
		var wobble := sin(phase * 5.0 + float(i) * 0.55) * 8.0
		var mid := origin + side * (t * span * 0.78) + dir * wobble
		var thick := 4.0 + float(i % 4) * 1.4
		canvas.draw_line(mid - dir * span, mid + dir * span, color, thick, true)


static func halftone_vignette(canvas: CanvasItem, view: Vector2, ink: Color, strength: float = 1.0) -> void:
	if view.x < 32.0 or view.y < 32.0:
		return
	var spacing := 16.0
	var y := spacing * 0.5
	var row := 0
	var cx := view.x * 0.5
	var cy := view.y * 0.5
	var max_d := Vector2(cx, cy).length()
	while y < view.y:
		var x := spacing * 0.5 + (spacing * 0.5 if row % 2 == 1 else 0.0)
		while x < view.x:
			var dist := Vector2(x - cx, y - cy).length() / maxf(max_d, 1.0)
			var edge := clampf((dist - 0.38) / 0.62, 0.0, 1.0)
			if edge > 0.04:
				var radius := 1.2 + edge * 4.4 * strength
				var alpha := ink.a * edge * strength
				canvas.draw_circle(Vector2(x, y), radius, Color(ink.r, ink.g, ink.b, alpha))
			x += spacing
		y += spacing
		row += 1


static func grade_fill(grade: String) -> Color:
	return GRADE_FILL.get(grade, CREAM)
