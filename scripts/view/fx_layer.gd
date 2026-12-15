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

func muzzle(at: Vector2, direction: Vector2 = Vector2.DOWN) -> void:
	var dir := direction
	if dir.length_squared() < 0.0001:
		dir = Vector2.DOWN
	_flashes.append({"pos": at, "dir": dir.normalized(), "t": 0.0, "life": 0.07})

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
		_draw_muzzle(flash)

func _draw_muzzle(flash: Dictionary) -> void:
	# A short bright streak along the shot. A convex quad, so it stays a flash
	# instead of a broken polygon beside the barrel.
	var life := float(flash["life"])
	var t := clampf(float(flash["t"]) / life, 0.0, 1.0)
	var alpha := 1.0 - t
	var pos: Vector2 = flash["pos"]
	var dir: Vector2 = flash["dir"]
	var side := Vector2(-dir.y, dir.x)
	var length := lerpf(20.0, 8.0, t)
	var base := pos - dir * 1.5
	var tip := pos + dir * length
	var quad := PackedVector2Array([
		base + side * 3.4,
		tip + side * 1.1,
		tip - side * 1.1,
		base - side * 3.4,
	])
	draw_colored_polygon(quad, Color(1.0, 0.82, 0.28, alpha))
	draw_circle(pos, lerpf(5.5, 2.4, t), Color(1.0, 0.96, 0.75, alpha))
	draw_circle(pos, lerpf(2.6, 1.2, t), Color(1.0, 1.0, 1.0, alpha))
