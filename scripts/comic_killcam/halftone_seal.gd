extends Control
class_name HalftoneSeal

## Giant stamped comic seal for the Issue rank grade.

const Ink := preload("res://scripts/comic_killcam/killcam_ink.gd")

var grade := "C"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(340, 340)
	set_process(false)


func set_grade(next: String) -> void:
	grade = next if next != "" else "C"
	queue_redraw()


func _draw() -> void:
	var view := size
	if view.x < 32.0 or view.y < 32.0:
		view = Vector2(340, 340)
	var center := view * 0.5
	var radius := minf(view.x, view.y) * 0.46
	var fill: Color = Ink.grade_fill(grade)

	draw_circle(center + Vector2(8, 10), radius + 10.0, Color(0.08, 0.04, 0.06, 0.35))
	draw_circle(center, radius + 10.0, Ink.INK)
	draw_circle(center, radius, fill)
	draw_arc(center, radius - 8.0, 0.0, TAU, 48, Ink.INK, 8.0, true)
	draw_arc(center, radius - 22.0, 0.0, TAU, 48, Ink.CREAM, 4.0, true)

	var clip := Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
	Ink.halftone(self, clip, Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.16), 11.0, 2.0)
	Ink.halftone(self, clip.grow(-18.0), Color(1, 1, 1, 0.12), 14.0, 1.6, 4.0)

	Ink.outlined_text(
		self,
		"ISSUE RANK",
		Vector2(center.x - 110.0, center.y - 52.0),
		20,
		Ink.INK,
		Ink.CREAM,
		5,
		HORIZONTAL_ALIGNMENT_CENTER,
		220.0
	)
	var grade_size := 108 if grade.length() <= 1 else 92
	var grade_w := radius * 1.5
	Ink.outlined_text(
		self,
		grade,
		Vector2(center.x - grade_w * 0.5, center.y + 36.0),
		grade_size,
		Ink.INK,
		Ink.CREAM,
		10,
		HORIZONTAL_ALIGNMENT_CENTER,
		grade_w
	)
	Ink.outlined_text(
		self,
		"STAMPED",
		Vector2(center.x - 90.0, center.y + 86.0),
		20,
		Ink.INK,
		fill.lightened(0.2),
		4,
		HORIZONTAL_ALIGNMENT_CENTER,
		180.0
	)
