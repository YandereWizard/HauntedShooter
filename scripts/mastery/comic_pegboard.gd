extends Control
class_name ComicPegboard

## Cork trophy wall with a thick ink frame, peg holes, and paper grain.

const INK := Color("1A120C")
const CORK := Color("C9843A")
const CORK_DEEP := Color("A86A2C")
const WOOD := Color("6B3A1F")
const WOOD_LIT := Color("8C5230")
const PIN := Color("E23D3D")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), WOOD)
	draw_rect(Rect2(Vector2(10, 10), size - Vector2(20, 20)), WOOD_LIT)
	var board := Rect2(Vector2(28, 28), size - Vector2(56, 56))
	draw_rect(board, CORK)
	_grain(board)
	_pegs(board)
	draw_rect(board, INK, false, 8.0)
	draw_rect(Rect2(Vector2.ZERO, size), INK, false, 10.0)
	_corner_pins()


func _grain(board: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for _i in 420:
		var p := Vector2(
			rng.randf_range(board.position.x + 8.0, board.end.x - 8.0),
			rng.randf_range(board.position.y + 8.0, board.end.y - 8.0)
		)
		var shade := CORK_DEEP if rng.randf() > 0.45 else Color("E0A45A")
		shade.a = rng.randf_range(0.12, 0.32)
		draw_circle(p, rng.randf_range(1.2, 3.4), shade)


func _pegs(board: Rect2) -> void:
	var step := 72.0
	var y := board.position.y + 36.0
	while y < board.end.y - 24.0:
		var x := board.position.x + 36.0
		while x < board.end.x - 24.0:
			draw_circle(Vector2(x, y), 5.0, Color("5A3014"))
			draw_circle(Vector2(x, y), 2.4, Color("3A1E0C"))
			x += step
		y += step


func _corner_pins() -> void:
	var spots: Array[Vector2] = [
		Vector2(46, 46),
		Vector2(size.x - 46, 46),
		Vector2(46, size.y - 46),
		Vector2(size.x - 46, size.y - 46),
	]
	for spot in spots:
		draw_circle(spot + Vector2(3, 4), 11.0, Color(0.08, 0.04, 0.02, 0.45))
		draw_circle(spot, 10.0, INK)
		draw_circle(spot, 7.0, PIN)
		draw_circle(spot + Vector2(-2, -2), 2.4, Color("FFD0C8"))
