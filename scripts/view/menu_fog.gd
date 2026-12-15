extends Node2D

## Drifting ellipses. The backdrop moves [member blobs]; this node only paints them
## in front of the mansion.

var blobs: Array = []
var tint := Color(0.75, 0.8, 0.88, 1.0)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	for blob in blobs:
		var color := Color(tint.r, tint.g, tint.b, float(blob["alpha"]))
		DrawUtil.ellipse(self, Vector2(blob["x"], blob["y"]), float(blob["rx"]), float(blob["ry"]), color, 18)
