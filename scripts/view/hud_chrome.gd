extends RefCounted
class_name HudChrome

## Cartoon-comic plates and meters for the in-match HUD. Thick ink, warm amber,
## and crimson stay readable on the moonlit hill without covering the roof.

const INK := Color(0.07, 0.04, 0.03, 0.96)
const PLATE := Color(0.16, 0.09, 0.07, 0.82)
const PLATE_EDGE := Color("F0C14A")
const AMBER := Color("F0C14A")
const CREAM := Color("F6EBD4")
const CRIMSON := Color("D6453D")
const HOUSE_OK := Color("3EBE4A")
const HOUSE_MID := Color("E0A03A")
const XP_FILL := Color("5EEDD6")
const XP_TRACK := Color(0.18, 0.14, 0.12, 0.92)


static func plate_style(hot: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PLATE
	style.border_color = Color("FF6A4A") if hot else PLATE_EDGE
	style.set_border_width_all(4)
	style.set_corner_radius_all(14)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	style.shadow_size = 8
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_offset = Vector2(0, 3)
	return style


static func pill_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style


static func paint_bar(bar: ProgressBar, fill: Color, hot: bool = false) -> void:
	if bar == null:
		return
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.12, 0.08, 0.07, 0.92)
	back.border_color = Color("FF6A4A") if hot else INK
	back.set_border_width_all(3)
	back.set_corner_radius_all(8)
	var front := StyleBoxFlat.new()
	front.bg_color = fill
	front.border_color = Color(1, 1, 1, 0.18)
	front.set_border_width_all(1)
	front.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", front)


static func streak_title(streak: int) -> String:
	if streak >= 16:
		return "Unstoppable!"
	if streak >= 12:
		return "Exorcist"
	if streak >= 8:
		return "Rampage"
	if streak >= 5:
		return "Spree"
	if streak >= 3:
		return "Triple Kill"
	if streak >= 2:
		return "Double Kill"
	return ""


static func moon_cycle_ratio(wave_index: int, wave_killed: int, wave_size: int, combat: bool) -> float:
	var in_cycle := posmod(wave_index, 5)
	var kill := 0.0
	if combat:
		kill = clampf(float(wave_killed) / float(maxi(wave_size, 1)), 0.0, 1.0)
	return clampf((float(in_cycle) + kill) / 5.0, 0.0, 1.0)


class MoonStrip extends Control:
	var wave_ratio := 0.0
	var moon_ratio := 0.0
	var hot := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(196, 18)
		resized.connect(queue_redraw)

	func _draw() -> void:
		if size.x < 8.0 or size.y < 6.0:
			return
		var ink := HudChrome.INK
		var track := Rect2(Vector2(1, 3), Vector2(size.x - 2.0, size.y - 6.0))
		draw_rect(track.grow(2.0), ink)
		draw_rect(track, Color(0.14, 0.09, 0.07, 0.94))
		var fill_w := maxf((track.size.x - 4.0) * clampf(wave_ratio, 0.0, 1.0), 0.0)
		if fill_w > 0.5:
			var fill := HudChrome.AMBER.lerp(Color("FF6A4A"), 0.35 if hot else 0.0)
			draw_rect(Rect2(track.position + Vector2(2, 2), Vector2(fill_w, track.size.y - 4.0)), fill)
		var pips := 5
		var span := track.size.x - 16.0
		for i in pips:
			var lit := moon_ratio + 0.001 >= float(i + 1) / float(pips)
			var cx := track.position.x + 10.0 + span * (float(i) / float(pips - 1))
			var cy := track.position.y + track.size.y * 0.5
			draw_circle(Vector2(cx, cy), 5.2, ink)
			draw_circle(Vector2(cx, cy), 3.6, Color("F6E7C8") if lit else Color(0.28, 0.22, 0.18, 0.95))
			if lit:
				draw_circle(Vector2(cx - 1.0, cy - 1.0), 1.4, Color("FFF6D0"))
