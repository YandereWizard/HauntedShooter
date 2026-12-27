extends RefCounted
class_name HauntedWeatherInk

## Bold cartoon-comic chrome for mid-wave haunted weather.
## Thick ink, cream paper, halftone dots, and punchy shout type.

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const CREAM := Color("FFF4D6")
const GOLD := Color("F5C542")
const CHERRY := Color("E23D3D")
const CRIMSON := Color("C81E3A")
const BLOOD := Color("8B1028")
const TEAL := Color("2EC4B6")
const FOG := Color("1F8A82")
const ACID := Color("B6F04A")
const ACID_DEEP := Color("6FBF1A")
const BOLT := Color("FFF3A0")
const VIOLET := Color("7B4DFF")
const NIGHT := Color("1B1430")
const MUTED := Color("6B4A28")


static func font() -> Font:
	return ThemeDB.fallback_font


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
	var face := font()
	if outline_px > 0:
		canvas.draw_string_outline(face, pos, text, align, width, size, outline_px, outline)
	canvas.draw_string(face, pos, text, align, width, size, fill)


static func text_width(text: String, size: int) -> float:
	return font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func halftone(
	canvas: CanvasItem,
	rect: Rect2,
	dot: Color,
	spacing: float = 14.0,
	radius: float = 2.4,
	phase: float = 0.0
) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0 or spacing < 4.0:
		return
	var y := rect.position.y + spacing * 0.5
	var row := 0
	while y < rect.end.y:
		var x := rect.position.x + spacing * 0.5 + (spacing * 0.5 if row % 2 == 1 else 0.0) + fmod(phase, spacing)
		while x < rect.end.x:
			if rect.has_point(Vector2(x, y)):
				canvas.draw_circle(Vector2(x, y), radius, dot)
			x += spacing
		y += spacing
		row += 1


static func ink_rect(canvas: CanvasItem, rect: Rect2, fill: Color, border: float = 7.0) -> void:
	canvas.draw_rect(rect.grow(border), INK, true)
	canvas.draw_rect(rect, fill, true)


static func burst_poly(center: Vector2, radius: float, spikes: int = 14, inner: float = 0.72, spin: float = 0.0) -> PackedVector2Array:
	var poly := PackedVector2Array()
	var count := maxi(spikes, 6) * 2
	for i in count:
		var angle := spin + TAU * float(i) / float(count)
		var reach := radius if i % 2 == 0 else radius * inner
		poly.append(center + Vector2(cos(angle), sin(angle)) * reach)
	return poly


static func speech_burst(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	fill: Color,
	spin: float = 0.0
) -> void:
	var outer := burst_poly(center, radius + 10.0, 16, 0.74, spin)
	var inner := burst_poly(center, radius, 16, 0.74, spin)
	canvas.draw_colored_polygon(outer, INK)
	canvas.draw_colored_polygon(inner, fill)


static func pill(canvas: CanvasItem, rect: Rect2, fill: Color) -> void:
	var radius := rect.size.y * 0.5
	canvas.draw_rect(Rect2(rect.position + Vector2(radius, 0.0), Vector2(rect.size.x - radius * 2.0, rect.size.y)).grow(5.0), INK, true)
	canvas.draw_circle(Vector2(rect.position.x + radius, rect.position.y + radius), radius + 5.0, INK)
	canvas.draw_circle(Vector2(rect.end.x - radius, rect.position.y + radius), radius + 5.0, INK)
	canvas.draw_rect(Rect2(rect.position + Vector2(radius, 0.0), Vector2(rect.size.x - radius * 2.0, rect.size.y)), fill, true)
	canvas.draw_circle(Vector2(rect.position.x + radius, rect.position.y + radius), radius, fill)
	canvas.draw_circle(Vector2(rect.end.x - radius, rect.position.y + radius), radius, fill)


static func ribbon_poly(rect: Rect2, notch: float = 28.0) -> PackedVector2Array:
	var n := minf(notch, rect.size.x * 0.18)
	return PackedVector2Array([
		rect.position + Vector2(n, 0.0),
		rect.position + Vector2(rect.size.x - n, 0.0),
		rect.position + Vector2(rect.size.x, rect.size.y * 0.5),
		rect.position + Vector2(rect.size.x - n, rect.size.y),
		rect.position + Vector2(n, rect.size.y),
		rect.position + Vector2(0.0, rect.size.y * 0.5),
	])


static func comic_ribbon(canvas: CanvasItem, rect: Rect2, fill: Color, border: float = 8.0) -> void:
	var outer := ribbon_poly(rect.grow(border), 28.0 + border)
	var inner := ribbon_poly(rect, 28.0)
	canvas.draw_colored_polygon(outer, INK)
	canvas.draw_colored_polygon(inner, fill)


static func comic_eye(canvas: CanvasItem, at: Vector2, scale: float, glow: Color, blink: float = 1.0) -> void:
	var open := clampf(blink, 0.18, 1.0)
	canvas.draw_circle(at, 16.0 * scale, Color(glow.r, glow.g, glow.b, 0.28))
	canvas.draw_circle(at + Vector2(-11.0, 0.0) * scale, 8.5 * scale, INK)
	canvas.draw_circle(at + Vector2(11.0, 0.0) * scale, 8.5 * scale, INK)
	canvas.draw_circle(at + Vector2(-11.0, 0.0) * scale, 6.4 * scale, CREAM)
	canvas.draw_circle(at + Vector2(11.0, 0.0) * scale, 6.4 * scale, CREAM)
	var pupil_h := 5.2 * scale * open
	canvas.draw_circle(at + Vector2(-10.0, 0.6) * scale, pupil_h, glow)
	canvas.draw_circle(at + Vector2(12.0, 0.6) * scale, pupil_h, glow)
	canvas.draw_circle(at + Vector2(-8.6, -1.4) * scale, 1.6 * scale, CREAM)
	canvas.draw_circle(at + Vector2(13.4, -1.4) * scale, 1.6 * scale, CREAM)
