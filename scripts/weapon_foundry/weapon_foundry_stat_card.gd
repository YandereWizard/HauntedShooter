extends Control
class_name WeaponFoundryStatCard

## Pop-art before/after comic stat bars with a halftone plate.

const Ink := preload("res://scripts/weapon_foundry/weapon_foundry_ink.gd")
const Math := preload("res://scripts/weapon_foundry/weapon_foundry_math.gd")

var rows: Array = []
var pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(360, 420)


func _process(delta: float) -> void:
	if pulse > 0.0:
		pulse = maxf(pulse - delta * 1.8, 0.0)
		queue_redraw()


func show_compare(before: Dictionary, after: Dictionary) -> void:
	rows = Math.compare(before, after)
	queue_redraw()


func bump() -> void:
	pulse = 1.0
	queue_redraw()


func _draw() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return
	Ink.draw_panel_frame(self, size, Ink.CREAM)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(18, 28), "STAT BENCH", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Ink.CHERRY)
	var top := 40.0
	var row_h := (size.y - 52.0) / maxf(float(rows.size()), 1.0)
	for i in rows.size():
		var row: Dictionary = rows[i]
		_draw_row(row, Rect2(14, top + float(i) * row_h, size.x - 28, row_h - 4.0), font)


func _draw_row(row: Dictionary, rect: Rect2, font: Font) -> void:
	var cap := maxf(float(row.get("cap", 1.0)), 0.001)
	var before := float(row.get("before", 0.0))
	var after := float(row.get("after", 0.0))
	var better := str(row.get("better", "high"))
	var before_fill := clampf(before / cap, 0.0, 1.0)
	var after_fill := clampf(after / cap, 0.0, 1.0)
	if better == "low":
		before_fill = clampf(1.0 - (before / cap) * 0.7, 0.12, 1.0)
		after_fill = clampf(1.0 - (after / cap) * 0.7, 0.12, 1.0)
	var delta := float(row.get("delta", 0.0))
	var improved := delta > 0.001 if better == "high" else delta < -0.001
	var fmt := str(row.get("fmt", "num"))
	var values := "%s  >  %s" % [Math.format_stat(before, fmt), Math.format_stat(after, fmt)]
	draw_string(font, rect.position + Vector2(0, 13), str(row.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ink.INK)
	var value_width := 118.0
	draw_string(font, Vector2(rect.end.x - value_width, rect.position.y + 13), values, HORIZONTAL_ALIGNMENT_RIGHT, value_width, 12, Ink.INK)
	var bar := Rect2(rect.position + Vector2(0, 18), Vector2(rect.size.x - (72.0 if improved else 0.0), 14))
	draw_rect(bar, Color("E8C98A"), true)
	Ink.draw_halftone(self, bar, Color(0.42, 0.22, 0.10, 0.16), 8.0, 1.1)
	draw_rect(bar, Ink.INK, false, 2.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * before_fill, bar.size.y)), Color("C9B48A"), true)
	var after_color := Ink.CYAN
	if improved:
		after_color = Ink.GOLD
	elif absf(delta) > 0.001:
		after_color = Ink.CHERRY
	draw_rect(Rect2(bar.position + Vector2(0, 3), Vector2(bar.size.x * after_fill, bar.size.y - 3)), after_color, true)
	if improved:
		var badge := Rect2(rect.end.x - 66, rect.position.y + 17, 62, 16)
		var fill := Ink.GOLD if better == "high" else Ink.CYAN
		if pulse > 0.0:
			fill = fill.lightened(0.18 * pulse)
		draw_rect(badge, fill, true)
		draw_rect(badge, Ink.INK, false, 2.0)
		var delta_text := Math.format_stat(absf(delta), fmt)
		delta_text = ("-%s" % delta_text) if better == "low" else ("+%s" % delta_text)
		draw_string(font, badge.position + Vector2(4, 12), delta_text, HORIZONTAL_ALIGNMENT_LEFT, 54, 11, Ink.INK)
