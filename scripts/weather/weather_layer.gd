extends Node2D
class_name ComicWeatherLayer

## Shared tick/budget hooks for one cartoon-comic atmosphere layer.

var clock: float = 0.0
var budget: float = 1.0
var flash_reduction: bool = false
var rng := RandomNumberGenerator.new()
var _built_budget: float = -1.0


func setup(seed_value: int) -> void:
	rng.seed = seed_value
	rebuild()


func configure(next_budget: float, reduce_flash: bool) -> void:
	flash_reduction = reduce_flash
	var clamped := clampf(next_budget, 0.0, 1.0)
	if absf(clamped - budget) > 0.001 or absf(clamped - _built_budget) > 0.001:
		budget = clamped
		rebuild()
	else:
		budget = clamped


func tick(delta: float) -> void:
	clock += delta
	queue_redraw()


func particle_count() -> int:
	return 0


func rebuild() -> void:
	_built_budget = budget


func scaled_count(high: int) -> int:
	if budget <= 0.001:
		return 0
	return maxi(1, int(round(float(high) * budget)))


func ink_poly(points: PackedVector2Array, fill: Color, ink: Color, width: float = 2.4) -> void:
	if points.size() < 3:
		return
	draw_colored_polygon(points, fill)
	var loop := points.duplicate()
	loop.append(points[0])
	draw_polyline(loop, ink, width, true)
