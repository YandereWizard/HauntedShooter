extends "res://scripts/weather/weather_layer.gd"

## Bobbing warm lantern-yellow fireflies for early and calm waves.

const Palette := preload("res://scripts/weather/comic_weather_palette.gd")

var bugs: Array = []


func rebuild() -> void:
	super.rebuild()
	bugs.clear()
	var n := scaled_count(28)
	for i in n:
		bugs.append({
			"x": rng.randf_range(80.0, 1840.0),
			"y": rng.randf_range(280.0, 980.0),
			"drift": rng.randf_range(10.0, 28.0),
			"bob": rng.randf_range(8.0, 18.0),
			"speed": rng.randf_range(0.7, 1.6),
			"phase": rng.randf() * TAU,
			"size": rng.randf_range(5.0, 8.0) if i % 5 != 0 else rng.randf_range(9.0, 12.0),
		})


func tick(delta: float) -> void:
	super.tick(delta)


func particle_count() -> int:
	return bugs.size()


func _draw() -> void:
	if budget <= 0.001:
		return
	for bug in bugs:
		_draw_bug(bug)


func _draw_bug(bug: Dictionary) -> void:
	var phase := float(bug["phase"]) + clock * float(bug["speed"])
	var at := Vector2(
		float(bug["x"]) + sin(phase * 0.7) * float(bug["drift"]),
		float(bug["y"]) + cos(phase * 0.95) * float(bug["bob"])
	)
	var glow := 0.35 + 0.65 * (0.5 + 0.5 * sin(phase * 2.4))
	var size := float(bug["size"])
	draw_circle(at, size * 3.8 + glow * 6.0, Color(Palette.FIREFLY.r, Palette.FIREFLY.g, Palette.FIREFLY.b, 0.22 * glow * budget))
	draw_circle(at, size * 2.4, Color(Palette.MOON_GLOW.r, Palette.MOON_GLOW.g, Palette.MOON_GLOW.b, 0.28 * glow * budget))
	var body := PackedVector2Array([
		at + Vector2(0.0, -size),
		at + Vector2(size * 0.7, 0.0),
		at + Vector2(0.0, size),
		at + Vector2(-size * 0.7, 0.0),
	])
	ink_poly(body, Color(Palette.FIREFLY.r, Palette.FIREFLY.g, Palette.FIREFLY.b, 0.95 * budget), Color(Palette.INK.r, Palette.INK.g, Palette.INK.b, 0.75 * budget), 1.5)
	draw_circle(at, size * 0.38, Color(Palette.FIREFLY_CORE.r, Palette.FIREFLY_CORE.g, Palette.FIREFLY_CORE.b, 0.7 + 0.3 * glow))
