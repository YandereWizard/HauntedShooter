extends Control
class_name DailyChallengePin

## Pushpin drawn on a flyer corner.

const Ink := preload("res://scripts/daily_challenge/daily_challenge_ink.gd")

@export var pin_color := Color("E23D3D")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(22, 22)


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center + Vector2(2, 3), 9.0, Color(0.10, 0.06, 0.04, 0.35))
	draw_circle(center, 9.0, Ink.INK)
	draw_circle(center, 6.5, pin_color)
	draw_circle(center + Vector2(-2.0, -2.0), 2.2, Ink.CREAM)
