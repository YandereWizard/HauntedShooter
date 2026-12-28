extends Control
class_name DailyChallengeCorkboard

## Procedural corkboard: chunky wood frame, cork grain, comic halftone.

const Ink := preload("res://scripts/daily_challenge/daily_challenge_ink.gd")

var _grain: Array[Vector3] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rebuild_grain()
	resized.connect(_rebuild_grain)


func _rebuild_grain() -> void:
	_grain.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261227
	for _i in 280:
		_grain.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(1.6, 4.2)))
	queue_redraw()


func _draw() -> void:
	if size.x < 32.0 or size.y < 32.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Ink.NIGHT_DEEP)
	_draw_halftone()
	var frame := Rect2(Vector2(10, 8), size - Vector2(20, 16))
	draw_rect(frame.grow(6.0), Ink.INK)
	draw_rect(frame, Ink.WOOD)
	_draw_wood_grain(frame)
	var inner := frame.grow(-22.0)
	draw_rect(inner.grow(7.0), Ink.INK)
	draw_rect(inner, Ink.CORK)
	_draw_cork_grain(inner)
	draw_rect(inner, Ink.INK, false, 7.0)
	draw_rect(frame, Ink.INK, false, 9.0)
	_draw_wood_nails(frame)


func _draw_halftone() -> void:
	var step := 26.0
	var y := 6.0
	while y < size.y:
		var x := 6.0
		while x < size.x:
			draw_circle(Vector2(x, y), 2.4, Color(Ink.VIOLET, 0.22))
			x += step
		y += step


func _draw_wood_grain(frame: Rect2) -> void:
	var y := frame.position.y + 6.0
	var toggle := false
	while y < frame.end.y - 4.0:
		var tone := Ink.WOOD_LIGHT if toggle else Ink.WOOD_DEEP
		draw_line(
			Vector2(frame.position.x + 4.0, y),
			Vector2(frame.end.x - 4.0, y + 3.0),
			Color(tone, 0.35),
			3.0,
			true
		)
		y += 9.0
		toggle = not toggle


func _draw_cork_grain(inner: Rect2) -> void:
	for speck in _grain:
		var point := inner.position + Vector2(speck.x * inner.size.x, speck.y * inner.size.y)
		var tone := Ink.CORK_DEEP if speck.z > 3.0 else Ink.CORK_LIGHT
		draw_circle(point, speck.z, Color(tone, 0.62))
	for i in 22:
		var y := inner.position.y + 10.0 + float(i) * (inner.size.y / 22.0)
		draw_line(
			Vector2(inner.position.x + 8.0, y),
			Vector2(inner.end.x - 8.0, y + 5.0),
			Color(Ink.CORK_DEEP, 0.20),
			2.0,
			true
		)


func _draw_wood_nails(frame: Rect2) -> void:
	var nails: Array[Vector2] = [
		frame.position + Vector2(16, 16),
		Vector2(frame.end.x - 16, frame.position.y + 16),
		Vector2(frame.position.x + 16, frame.end.y - 16),
		frame.end - Vector2(16, 16),
	]
	for nail in nails:
		draw_circle(nail, 8.0, Ink.INK)
		draw_circle(nail, 5.0, Ink.GOLD)
		draw_circle(nail + Vector2(-1.4, -1.4), 1.8, Ink.CREAM)
