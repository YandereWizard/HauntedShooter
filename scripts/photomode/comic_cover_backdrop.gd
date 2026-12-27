extends Control
class_name ComicCoverBackdrop

## Studio backdrop: moonlit haunted silhouettes behind the live cover.

const Ink := preload("res://scripts/photomode/comic_cover_ink.gd")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	for i in 24:
		var t := float(i) / 23.0
		draw_rect(Rect2(0, size.y * t, size.x, size.y / 23.0 + 1.0), Color("2A1840").lerp(Color("F08A24"), t * 0.55))
	draw_circle(Vector2(748, 58), 46.0, Ink.MOON)
	draw_circle(Vector2(734, 50), 6.0, Color("2A1840"))
	draw_circle(Vector2(760, 50), 6.0, Color("2A1840"))
	draw_circle(Vector2(748, 66), 8.0, Ink.PUMPKIN)
	_hill()
	_house(Vector2(size.x * 0.12, size.y * 0.58), 1.15)
	_house(Vector2(size.x * 0.78, size.y * 0.62), 0.85)
	_tree(Vector2(size.x * 0.06, size.y * 0.78), 1.2)
	_tree(Vector2(size.x * 0.94, size.y * 0.80), 1.0)
	_pumpkin(Vector2(size.x * 0.18, size.y * 0.88), 28.0)
	_pumpkin(Vector2(size.x * 0.86, size.y * 0.90), 22.0)
	_ghost(Vector2(size.x * 0.22, size.y * 0.28))
	_bat(Vector2(size.x * 0.30, size.y * 0.16))
	_bat(Vector2(size.x * 0.38, size.y * 0.12))
	_bat(Vector2(size.x * 0.70, size.y * 0.14))
	# Halftone wash so the studio reads as printed comic paper.
	for y in range(0, int(size.y), 18):
		var ox := 0 if int(y / 18) % 2 == 0 else 9
		for x in range(ox, int(size.x), 18):
			draw_circle(Vector2(x, y), 2.0, Color(0.10, 0.05, 0.08, 0.10))


func _hill() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, size.y * 0.72),
		Vector2(size.x * 0.22, size.y * 0.64),
		Vector2(size.x * 0.48, size.y * 0.74),
		Vector2(size.x * 0.74, size.y * 0.62),
		Vector2(size.x, size.y * 0.70),
		Vector2(size.x, size.y),
		Vector2(0, size.y),
	]), Color("245C32"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, size.y * 0.86),
		Vector2(size.x * 0.30, size.y * 0.80),
		Vector2(size.x * 0.62, size.y * 0.88),
		Vector2(size.x, size.y * 0.82),
		Vector2(size.x, size.y),
		Vector2(0, size.y),
	]), Color("1A4326"))


func _house(at: Vector2, scale: float) -> void:
	var w := 180.0 * scale
	var h := 150.0 * scale
	draw_rect(Rect2(at.x, at.y, w, h), Ink.INK)
	draw_colored_polygon(PackedVector2Array([
		Vector2(at.x - 16.0 * scale, at.y + 8.0 * scale),
		Vector2(at.x + w * 0.5, at.y - 70.0 * scale),
		Vector2(at.x + w + 16.0 * scale, at.y + 8.0 * scale),
	]), Ink.INK)
	draw_rect(Rect2(at.x + 28.0 * scale, at.y + 28.0 * scale, 28.0 * scale, 34.0 * scale), Ink.GOLD)
	draw_rect(Rect2(at.x + w - 56.0 * scale, at.y + 28.0 * scale, 28.0 * scale, 34.0 * scale), Ink.GOLD)
	draw_rect(Rect2(at.x + w * 0.5 - 16.0 * scale, at.y + h - 58.0 * scale, 32.0 * scale, 58.0 * scale), Color("3A2414"))
	draw_rect(Rect2(at.x + w - 42.0 * scale, at.y - 48.0 * scale, 18.0 * scale, 48.0 * scale), Ink.INK)


func _tree(at: Vector2, scale: float) -> void:
	draw_rect(Rect2(at.x - 8.0 * scale, at.y - 70.0 * scale, 16.0 * scale, 70.0 * scale), Color("2A1A10"))
	draw_circle(at + Vector2(0, -90.0 * scale), 36.0 * scale, Color("163820"))
	draw_circle(at + Vector2(-22.0 * scale, -70.0 * scale), 26.0 * scale, Color("1C4A28"))
	draw_circle(at + Vector2(24.0 * scale, -72.0 * scale), 24.0 * scale, Color("1C4A28"))


func _pumpkin(at: Vector2, radius: float) -> void:
	draw_circle(at, radius, Ink.PUMPKIN)
	draw_circle(at + Vector2(-radius * 0.35, 0), radius * 0.72, Ink.PUMPKIN.darkened(0.08))
	draw_circle(at + Vector2(radius * 0.35, 0), radius * 0.72, Ink.PUMPKIN.darkened(0.08))
	draw_rect(Rect2(at.x - 4.0, at.y - radius - 10.0, 8.0, 14.0), Color("2F6B3A"))
	draw_circle(at + Vector2(-8, -4), 4.0, Ink.INK)
	draw_circle(at + Vector2(8, -4), 4.0, Ink.INK)
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-10, 8), at + Vector2(0, 14), at + Vector2(10, 8),
	]), Ink.INK)


func _ghost(at: Vector2) -> void:
	draw_circle(at, 28.0, Color(0.91, 0.96, 1.0, 0.85))
	draw_rect(Rect2(at.x - 28, at.y, 56, 32), Color(0.91, 0.96, 1.0, 0.85))
	draw_circle(at + Vector2(-10, -2), 5.0, Ink.INK)
	draw_circle(at + Vector2(10, -2), 5.0, Ink.INK)


func _bat(at: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-26, 4), at + Vector2(-8, -8), at, at + Vector2(8, -8), at + Vector2(26, 4),
		at + Vector2(8, 2), at + Vector2(0, 10), at + Vector2(-8, 2),
	]), Ink.INK)
