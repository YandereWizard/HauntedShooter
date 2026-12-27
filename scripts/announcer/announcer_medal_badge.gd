extends Control
class_name AnnouncerMedalBadge

## Starburst medal badge with a tilted halftone ribbon and squash-and-stretch pop-in.

const Ink := preload("res://scripts/announcer/announcer_ink.gd")

var medal_id := ""
var title := ""
var fill := Ink.GOLD
var reduced_motion := false
var hold_s := 1.55
var _age := 0.0
var _alive := false
var _pop := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(340, 250)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	set_process(true)


func present(id: String, medal_title: String, color: Color, motion_off: bool = false) -> void:
	medal_id = id
	title = medal_title
	fill = color
	reduced_motion = motion_off
	_age = 0.0
	_alive = true
	visible = true
	modulate.a = 1.0
	_pop = 1.0 if reduced_motion else 0.0
	_apply_pose()
	queue_redraw()


func is_alive() -> bool:
	return _alive


func dismiss() -> void:
	_alive = false
	visible = false
	modulate.a = 1.0


func skip_to_hold() -> void:
	_age = 0.32
	_pop = 1.0
	_alive = true
	visible = true
	modulate.a = 1.0
	_apply_pose()
	queue_redraw()


func _process(delta: float) -> void:
	if not _alive:
		return
	_age += delta
	if reduced_motion:
		_pop = 1.0
	elif _age < 0.28:
		var t := clampf(_age / 0.28, 0.0, 1.0)
		_pop = _back_out(t)
	else:
		_pop = 1.0
	if _age >= hold_s:
		var fade := clampf((_age - hold_s) / 0.22, 0.0, 1.0)
		modulate.a = 1.0 - fade
		if fade >= 1.0:
			_alive = false
			visible = false
	_apply_pose()
	queue_redraw()


func _apply_pose() -> void:
	if reduced_motion:
		scale = Vector2.ONE
		rotation = -0.04
		return
	var squash := 1.0
	var stretch := 1.0
	if _age < 0.12:
		squash = lerpf(0.55, 1.22, _age / 0.12)
		stretch = lerpf(1.35, 0.82, _age / 0.12)
	elif _age < 0.28:
		var t := (_age - 0.12) / 0.16
		squash = lerpf(1.22, 1.0, t)
		stretch = lerpf(0.82, 1.0, t)
	scale = Vector2(squash, stretch) * maxf(_pop, 0.08)
	rotation = lerpf(-0.28, -0.06, clampf(_age / 0.28, 0.0, 1.0))


func _draw() -> void:
	if title == "":
		return
	var center := size * 0.5 + Vector2(0, -8)
	Ink.draw_starburst(self, center, 108.0, 62.0, fill, 14, _age * (0.0 if reduced_motion else 0.8))
	Ink.draw_starburst(self, center, 58.0, 34.0, fill.lightened(0.22), 10, -_age * 0.5)
	_draw_icon(center + Vector2(0, -6))
	Ink.draw_tilted_ribbon(self, Vector2(size.x * 0.5, size.y - 42.0), Vector2(292, 58), Ink.CREAM, -0.10)
	Ink.draw_outlined_text(self, Vector2(18, size.y - 28.0), title, 26, Ink.INK, size.x - 36.0)


func _draw_icon(center: Vector2) -> void:
	match medal_id:
		"double_tap":
			_bullet(center + Vector2(-16, 6), -0.4)
			_bullet(center + Vector2(16, -4), 0.35)
		"triple_spook":
			_ghost(center + Vector2(-22, 8), 0.78)
			_ghost(center + Vector2(0, -6), 1.0)
			_ghost(center + Vector2(22, 8), 0.78)
		"crypt_sweep":
			draw_rect(Rect2(center + Vector2(-22, -8), Vector2(44, 28)), Ink.INK, true)
			draw_rect(Rect2(center + Vector2(-16, -2), Vector2(32, 18)), Ink.PAPER, true)
			draw_circle(center + Vector2(0, 8), 5.0, Ink.INK)
			draw_line(center + Vector2(-26, 18), center + Vector2(26, -18), Ink.INK, 5.0, true)
		"bone_collector":
			draw_circle(center + Vector2(-16, 0), 10.0, Ink.INK)
			draw_circle(center + Vector2(16, 0), 10.0, Ink.INK)
			draw_rect(Rect2(center + Vector2(-16, -6), Vector2(32, 12)), Ink.INK, true)
			draw_circle(center + Vector2(-16, 0), 6.0, Ink.CREAM)
			draw_circle(center + Vector2(16, 0), 6.0, Ink.CREAM)
		"graveyard_shift":
			draw_circle(center, 20.0, Ink.INK)
			draw_circle(center + Vector2(6, -4), 16.0, Ink.MOON)
			draw_rect(Rect2(center + Vector2(-4, 8), Vector2(8, 16)), Ink.INK, true)
		"undead_legend":
			var crown := PackedVector2Array([
				center + Vector2(-24, 12),
				center + Vector2(-24, -4),
				center + Vector2(-12, 6),
				center + Vector2(0, -16),
				center + Vector2(12, 6),
				center + Vector2(24, -4),
				center + Vector2(24, 12),
			])
			draw_colored_polygon(crown, Ink.INK)
			draw_circle(center + Vector2(0, -16), 4.0, Ink.GOLD)
		"boss_buster":
			draw_circle(center + Vector2(0, -4), 20.0, Ink.INK)
			draw_circle(center + Vector2(-7, -6), 4.0, Ink.CREAM)
			draw_circle(center + Vector2(7, -6), 4.0, Ink.CREAM)
			draw_rect(Rect2(center + Vector2(-8, 6), Vector2(16, 8)), Ink.INK, true)
			draw_line(center + Vector2(-18, -18), center + Vector2(18, 16), Ink.CHERRY, 4.0, true)
		"close_shave":
			draw_circle(center, 18.0, Ink.CHERRY)
			draw_circle(center, 11.0, Ink.CREAM)
			draw_line(center + Vector2(-20, 16), center + Vector2(20, -16), Ink.INK, 5.0, true)
		_:
			draw_circle(center, 16.0, Ink.INK)


func _bullet(at: Vector2, tilt: float) -> void:
	draw_set_transform(at, tilt, Vector2.ONE)
	draw_rect(Rect2(Vector2(-6, -16), Vector2(12, 24)), Ink.INK, true)
	draw_circle(Vector2(0, -16), 6.0, Ink.INK)
	draw_rect(Rect2(Vector2(-3, -12), Vector2(6, 16)), Ink.GOLD, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ghost(at: Vector2, scale_n: float) -> void:
	draw_circle(at + Vector2(0, -6) * scale_n, 12.0 * scale_n, Ink.INK)
	draw_rect(Rect2(at + Vector2(-12, -6) * scale_n, Vector2(24, 18) * scale_n), Ink.INK, true)
	draw_circle(at + Vector2(-4, -8) * scale_n, 2.4 * scale_n, Ink.CREAM)
	draw_circle(at + Vector2(4, -8) * scale_n, 2.4 * scale_n, Ink.CREAM)


func _back_out(t: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3.0) + c1 * pow(t - 1.0, 2.0)
