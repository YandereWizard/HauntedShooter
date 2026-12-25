extends Node2D

## Lightning, ball lightning, sky bolts, and raised pals. Geometry comes from
## the simulation event or the snapshot. Flicker only swaps those baked frames.

var sim: GameSimulation
var _arcs: Array = []
var _skies: Array = []
var _pal_sprites: Dictionary = {}
var _zombie: Array = []
var _sole_y := 0.0

func setup(zombie_frames: Array) -> void:
	_zombie = zombie_frames
	z_as_relative = false
	# In front of the crowd and the aim lines, so a bolt is not hidden by the reticle.
	z_index = 2200
	_sole_y = 0.0
	if not _zombie.is_empty() and _zombie[0] is Texture2D:
		var image := (_zombie[0] as Texture2D).get_image()
		if image != null:
			_sole_y = _sole_texel(image)

func clear() -> void:
	_arcs.clear()
	_skies.clear()
	for id in _pal_sprites.keys():
		var node: Node = _pal_sprites[id]
		node.queue_free()
	_pal_sprites.clear()
	queue_redraw()

func arc(event: Dictionary) -> void:
	_arcs.append({
		"frames": event.get("frames", []),
		"thick": bool(event.get("thick", false)),
		"overload": bool(event.get("overload", false)),
		"t": 0.0,
		"life": float(event.get("fade", 0.12)),
		"look": event.get("look", {}),
	})

func sky(event: Dictionary) -> void:
	_skies.append({
		"pos": event.get("pos", Vector2.ZERO),
		"top": event.get("top", Vector2.ZERO),
		"t": 0.0,
		"life": float(event.get("fade", 0.28)),
	})

func _process(delta: float) -> void:
	delta *= Net.presentation_scale
	_advance(_arcs, delta)
	_advance(_skies, delta)
	_sync_pals()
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
	_draw_balls()
	_draw_charge()
	for bolt in _arcs:
		_draw_arc(bolt)
	for strike in _skies:
		_draw_sky(strike)

func _draw_arc(bolt: Dictionary) -> void:
	var frames: Array = bolt["frames"]
	if frames.is_empty():
		return
	var life := maxf(float(bolt["life"]), 0.001)
	var t := clampf(float(bolt["t"]) / life, 0.0, 1.0)
	var alpha := 1.0 - t
	var index := int(t * float(frames.size())) % frames.size()
	var links: Array = frames[index]
	var look: Dictionary = bolt.get("look", {})
	if ShotStyle.testing():
		_draw_arc_loud(links, bool(bolt["thick"]), bool(bolt["overload"]), alpha, t, look)
	else:
		_draw_arc_quiet(links, bool(bolt["thick"]), bool(bolt["overload"]), alpha, t, look)


func _draw_arc_loud(links: Array, thick: bool, overload: bool, alpha: float, t: float, look: Dictionary = {}) -> void:
	var width := 16.0 if thick else 7.0
	if overload:
		width = 20.0
	var glow := Color(0.25, 0.95, 0.55, 0.42 * alpha)
	var blue := Color(0.35, 0.65, 1.0, 0.38 * alpha)
	var core := Color(0.9, 1.0, 0.82, alpha)
	if overload:
		core = Color(1.0, 1.0, 0.95, alpha)
		glow = Color(0.75, 0.95, 1.0, 0.55 * alpha)
	if bool(look.get("active", false)):
		var tint: Color = look.get("trail", core)
		core = core.lerp(tint, 0.55)
		glow = glow.lerp(tint, 0.45)
		blue = blue.lerp(look.get("muzzle", blue), 0.4)
	for link in links:
		var pts := _points(link)
		if pts.size() < 2:
			continue
		draw_polyline(pts, blue, width + 10.0, true)
		draw_polyline(pts, glow, width + 5.0, true)
		draw_polyline(pts, core, width, true)
		if overload:
			var end: Vector2 = pts[pts.size() - 1]
			draw_circle(end, 28.0 + 18.0 * (1.0 - t), Color(1, 1, 1, 0.35 * alpha))


func _draw_arc_quiet(links: Array, thick: bool, overload: bool, alpha: float, t: float, look: Dictionary = {}) -> void:
	var width := 5.5 if thick else 3.0
	if overload:
		width = 7.0
	var glow := Color(0.25, 0.95, 0.55, 0.16 * alpha)
	var blue := Color(0.35, 0.65, 1.0, 0.14 * alpha)
	var core := Color(0.92, 1.0, 0.9, 0.88 * alpha)
	if overload:
		core = Color(1.0, 1.0, 0.96, 0.9 * alpha)
		glow = Color(0.75, 0.95, 1.0, 0.2 * alpha)
	if bool(look.get("active", false)):
		var tint: Color = look.get("trail", core)
		core = core.lerp(tint, 0.5)
		glow = glow.lerp(tint, 0.4)
		blue = blue.lerp(look.get("muzzle", blue), 0.35)
	for link in links:
		var pts := _points(link)
		if pts.size() < 2:
			continue
		draw_polyline(pts, blue, width + 2.2, true)
		draw_polyline(pts, glow, width + 1.1, true)
		draw_polyline(pts, core, width, true)
		if overload:
			var end: Vector2 = pts[pts.size() - 1]
			draw_circle(end, 8.0 + 5.0 * (1.0 - t), Color(1, 1, 1, 0.16 * alpha))

func _draw_sky(strike: Dictionary) -> void:
	var life := maxf(float(strike["life"]), 0.001)
	var t := clampf(float(strike["t"]) / life, 0.0, 1.0)
	var alpha := 1.0 - t
	var top: Vector2 = strike["top"]
	var pos: Vector2 = strike["pos"]
	var pts := PackedVector2Array([top, top.lerp(pos, 0.35) + Vector2(18, 0), top.lerp(pos, 0.7) + Vector2(-14, 0), pos])
	draw_polyline(pts, Color(0.45, 0.75, 1.0, 0.45 * alpha), 22.0, true)
	draw_polyline(pts, Color(0.85, 1.0, 0.75, 0.7 * alpha), 12.0, true)
	draw_polyline(pts, Color(1, 1, 1, alpha), 4.0, true)
	draw_circle(pos, 60.0, Color(0.8, 0.95, 1.0, 0.18 * alpha))
	draw_rect(Rect2(0, 0, 1920, 1080), Color(1, 1, 1, 0.16 * alpha), true)

func _draw_balls() -> void:
	if sim == null:
		return
	for ball in TeslaGun.balls(sim):
		var at := Vector2(float(ball["x"]), float(ball["y"]))
		var life := clampf(float(ball["life"]) / TeslaGun.BALL_LIFE, 0.0, 1.0)
		draw_circle(at, 26.0, Color(0.25, 0.85, 1.0, 0.28 * life))
		draw_circle(at, 14.0, Color(0.75, 1.0, 0.7, 0.85 * life))
		draw_circle(at, 6.0, Color(1, 1, 1, 0.95 * life))
		draw_arc(at, 20.0, 0.2, 2.4, 8, Color(0.9, 1.0, 0.6, 0.8 * life), 2.0, true)

func _draw_charge() -> void:
	if sim == null:
		return
	for player in sim.players:
		var ratio := TeslaGun.charge_ratio(sim, player.id)
		if ratio <= 0.02 or player.weapon_id != TeslaGun.WEAPON_ID:
			continue
		_draw_charge_at(sim.muzzle_position(player), ratio)


func _draw_charge_at(muzzle: Vector2, ratio: float) -> void:
	if ShotStyle.testing():
		draw_circle(muzzle, 10.0 + 16.0 * ratio, Color(0.4, 1.0, 0.55, 0.22 + 0.35 * ratio))
		draw_circle(muzzle, 5.0 + 6.0 * ratio, Color(0.85, 1.0, 0.95, 0.8))
		var crackle := 4 + int(ratio * 4.0)
		for i in crackle:
			var ang := float(i) / float(crackle) * TAU + ratio * 3.0
			var tip := muzzle + Vector2(cos(ang), sin(ang)) * (18.0 + float(i % 3) * 6.0 * ratio)
			draw_line(muzzle, tip, Color(0.7, 1.0, 0.85, 0.75), 2.0, true)
		return
	draw_circle(muzzle, (10.0 + 16.0 * ratio) * 0.42, Color(0.4, 1.0, 0.55, (0.22 + 0.35 * ratio) * 0.4))
	draw_circle(muzzle, (5.0 + 6.0 * ratio) * 0.5, Color(0.85, 1.0, 0.95, 0.45))
	var sparks := 3 + int(ratio * 2.0)
	for i in sparks:
		var ang := float(i) / float(sparks) * TAU + ratio * 3.0
		var tip := muzzle + Vector2(cos(ang), sin(ang)) * (10.0 + float(i % 3) * 3.0 * ratio)
		draw_line(muzzle, tip, Color(0.7, 1.0, 0.85, 0.35), 1.1, true)

func _sync_pals() -> void:
	if sim == null:
		return
	var alive := {}
	for pal in TeslaGun.pals(sim):
		var id := int(pal["id"])
		alive[id] = true
		var node: Sprite2D = _pal_sprites.get(id)
		if node == null:
			node = Sprite2D.new()
			node.centered = true
			node.z_as_relative = false
			if not _zombie.is_empty():
				node.texture = _zombie[0]
			add_child(node)
			_pal_sprites[id] = node
		var feet_y := float(pal["y"])
		node.z_index = int(feet_y)
		node.position = Vector2(float(pal["x"]), feet_y)
		node.modulate = Color(0.55, 1.45, 0.72)
		if node.texture != null and sim.config != null:
			var height := 108.0 * sim.config.depth_scale(feet_y)
			var tex_h := float(node.texture.get_height())
			var fitted := height / tex_h
			# Negative x turns the back-view walker to face down the hill.
			node.scale = Vector2(-fitted, fitted)
			var sole := _sole_y if _sole_y > 1.0 else tex_h * 0.92
			node.offset = Vector2(0.0, tex_h * 0.5 - sole)
	var stale: Array = []
	for id in _pal_sprites.keys():
		if not alive.has(id):
			stale.append(id)
	for id in stale:
		var gone: Sprite2D = _pal_sprites[id]
		gone.queue_free()
		_pal_sprites.erase(id)

func _sole_texel(image: Image) -> float:
	var w := image.get_width()
	var h := image.get_height()
	for y in range(h - 1, -1, -1):
		var run := 0
		var best := 0
		for x in range(w):
			if image.get_pixel(x, y).a > 0.35:
				run += 1
				best = maxi(best, run)
			else:
				run = 0
		if best >= 8:
			return float(y)
	return float(h - 1)


func _points(link: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for point in link:
		if point is Vector2:
			pts.append(point)
	return pts
