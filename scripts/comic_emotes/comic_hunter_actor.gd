extends Node2D
class_name ComicHunterActor

## Cartoon hunter stand-in with thick ink, a bright coat, and a chunky comic gun.

const Ink := preload("res://scripts/comic_emotes/comic_emote_ink.gd")

var hunter_id: int = 0
var hunter_name: String = "Hunter"
var coat: Color = Ink.TEAL
var hat: Color = Ink.CHERRY
var facing: float = 1.0
var bob: float = 0.0
var morale_glow: bool = false

var _clock: float = 0.0


func setup(payload: Dictionary) -> void:
	hunter_id = int(payload.get("id", 0))
	hunter_name = str(payload.get("name", "Hunter"))
	coat = payload.get("coat", Ink.TEAL)
	hat = payload.get("hat", Ink.CHERRY)
	facing = float(payload.get("facing", 1.0))
	queue_redraw()


func bubble_anchor() -> Vector2:
	return global_position + Vector2(0.0, -198.0 + bob)


func set_morale_glow(active: bool) -> void:
	morale_glow = active
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	bob = sin(_clock * 3.1 + float(hunter_id)) * 3.0
	queue_redraw()


func _draw() -> void:
	var ink := Ink.INK
	draw_set_transform(Vector2(0, bob), 0.0, Vector2(facing, 1.0))
	if morale_glow:
		draw_circle(Vector2(0, -86), 96.0, Color(Ink.GOLD.r, Ink.GOLD.g, Ink.GOLD.b, 0.22))
	draw_colored_polygon(_ellipse(Vector2(0, 10), 54, 14), Color(0.08, 0.04, 0.10, 0.35))
	_ink_ellipse(Vector2(-16, -8), 16, 22, coat.darkened(0.18))
	_ink_ellipse(Vector2(16, -8), 16, 22, coat.darkened(0.18))
	_ink_rect(Rect2(-34, -92, 68, 78), coat, 12.0)
	_ink_rect(Rect2(-24, -78, 48, 16), Ink.CREAM, 6.0)
	_ink_ellipse(Vector2(0, -128), 32, 30, Color("F6D0A8"))
	_ink_ellipse(Vector2(0, -150), 40, 14, hat)
	_ink_rect(Rect2(-36, -154, 72, 12), hat.darkened(0.05), 8.0)
	draw_circle(Vector2(-10, -130), 5.0, ink)
	draw_circle(Vector2(12, -130), 5.0, ink)
	draw_circle(Vector2(-9, -131), 1.8, Ink.CREAM)
	draw_circle(Vector2(13, -131), 1.8, Ink.CREAM)
	draw_arc(Vector2(2, -118), 10.0, 0.15, PI - 0.15, 12, ink, 2.8, true)
	_ink_rect(Rect2(22, -78, 58, 16), Color("4A3428"), 8.0)
	_ink_rect(Rect2(70, -84, 22, 26), Ink.GOLD, 7.0)
	draw_circle(Vector2(96, -70), 6.0, ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tag := hunter_name.to_upper()
	var face := Ink.font()
	if face != null:
		var measured := face.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		var tag_pos := Vector2(-measured.x * 0.5, 36.0)
		draw_string(face, tag_pos + Vector2(2, 2), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
		draw_string(face, tag_pos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Ink.CREAM)


func _ink_ellipse(center: Vector2, rx: float, ry: float, fill: Color) -> void:
	draw_colored_polygon(_ellipse(center, rx + 5.0, ry + 5.0), Ink.INK)
	draw_colored_polygon(_ellipse(center, rx, ry), fill)


func _ink_rect(rect: Rect2, fill: Color, radius: float) -> void:
	draw_rect(rect.grow(5.0), Ink.INK)
	Ink.draw_ink_round_rect(self, rect, fill, radius, 4.0)


func _ellipse(center: Vector2, rx: float, ry: float, points: int = 18) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in points:
		var angle := TAU * float(i) / float(points)
		poly.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	return poly
