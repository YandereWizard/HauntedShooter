extends Node2D

## Drifting fog. Each blob is a radial falloff, so the edge dissolves instead of
## ending in a hard ellipse.

var blobs: Array = []
var tint := Color(0.75, 0.8, 0.88, 1.0)
var _texture: Texture2D

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if _texture == null:
		_texture = _radial_texture()
	for blob in blobs:
		var rx := float(blob["rx"])
		var ry := float(blob["ry"])
		if rx <= 1.0 or ry <= 1.0:
			continue
		# The old flat fill used this alpha across the whole ellipse. A falloff
		# needs a stronger center or the mist disappears.
		var peak := clampf(float(blob["alpha"]) * 2.5, 0.0, 0.32)
		var color := Color(tint.r, tint.g, tint.b, peak)
		var rect := Rect2(float(blob["x"]) - rx, float(blob["y"]) - ry, rx * 2.0, ry * 2.0)
		draw_texture_rect(_texture, rect, false, color)

func _radial_texture() -> Texture2D:
	var n := 96
	var image := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var mid := (float(n) - 1.0) * 0.5
	for y in n:
		for x in n:
			var p := Vector2(float(x) - mid, float(y) - mid) / mid
			var dist := clampf(p.length(), 0.0, 1.0)
			var fall := 1.0 - dist
			fall = fall * fall * (3.0 - 2.0 * fall)
			fall = fall * fall
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, fall))
	return ImageTexture.create_from_image(image)
