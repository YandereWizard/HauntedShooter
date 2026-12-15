extends Node2D

## Short-lived juice. Not part of the simulation: a client can rebuild it from events.

var _flashes: Array = []
var _bits: Array = []
var _fades: Array = []

func clear() -> void:
	_flashes.clear()
	_bits.clear()
	_fades.clear()
	queue_redraw()

func muzzle(at: Vector2) -> void:
	_flashes.append({"pos": at, "t": 0.0, "life": 0.16})

func hit(at: Vector2) -> void:
	for i in 4:
		var angle := randf() * TAU
		var speed := randf_range(40.0, 140.0)
		_bits.append({
			"pos": at,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.12, 0.22),
			"color": Color("FFE7A0"),
			"r": randf_range(2.0, 4.0),
		})

func death(tex: Texture2D, at: Vector2, fitted_scale: float, height: float) -> void:
	_fades.append({
		"tex": tex,
		"pos": at,
		"scale": fitted_scale,
		"t": 0.0,
		"life": 0.38,
	})
	for i in 7:
		var angle := randf() * TAU
		var speed := randf_range(30.0, 160.0)
		_bits.append({
			"pos": at + Vector2(0.0, -height * 0.45),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"t": 0.0,
			"life": randf_range(0.2, 0.35),
			"color": Color("C8D0A8"),
			"r": randf_range(3.0, 6.0),
		})

func _process(delta: float) -> void:
	_advance(_flashes, delta)
	_advance(_bits, delta)
	_advance(_fades, delta)
	for bit in _bits:
		bit["pos"] += bit["vel"] * delta
		bit["vel"] = bit["vel"] * 0.92
	queue_redraw()

func _advance(items: Array, delta: float) -> void:
	var keep: Array = []
	for item in items:
		item["t"] = float(item["t"]) + delta
		if float(item["t"]) < float(item["life"]):
			keep.append(item)
	items.clear()
	for item in keep:
		items.append(item)

func _draw() -> void:
	for fade in _fades:
		var tex: Texture2D = fade["tex"]
		if tex == null:
			continue
		var life := float(fade["life"])
		var alpha := 1.0 - float(fade["t"]) / life
		var sc := float(fade["scale"]) * (1.0 + float(fade["t"]) * 0.6)
		var w := float(tex.get_width()) * sc
		var h := float(tex.get_height()) * sc
		var pos: Vector2 = fade["pos"]
		draw_texture_rect(tex, Rect2(pos.x - w * 0.5, pos.y - h, w, h), false, Color(1, 1, 1, alpha))
	for bit in _bits:
		var alpha := 1.0 - float(bit["t"]) / float(bit["life"])
		var color: Color = bit["color"]
		color.a = alpha
		draw_circle(bit["pos"], float(bit["r"]), color)
	for flash in _flashes:
		var alpha := 1.0 - float(flash["t"]) / float(flash["life"])
		_draw_burst(flash["pos"], 18.0 + float(flash["t"]) * 80.0, Color(1, 0.95, 0.7, alpha))

func _draw_burst(center: Vector2, radius: float, color: Color) -> void:
	var poly := PackedVector2Array()
	for i in 8:
		var angle := float(i) / 8.0 * TAU
		var length := radius if i % 2 == 0 else radius * 0.4
		poly.append(center + Vector2(cos(angle), sin(angle)) * length)
	draw_colored_polygon(poly, color)
	draw_circle(center, radius * 0.28, Color(1, 1, 0.85, color.a))
