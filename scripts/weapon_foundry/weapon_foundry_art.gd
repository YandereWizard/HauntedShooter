extends RefCounted
class_name WeaponFoundryArt

## Procedural comic weapons, mod attachments, and a rooftop defender.
## Weapon length is locked to the character height so a fitted gun never
## reads as a tiny toy in the preview.

const Catalog := preload("res://scripts/weapon_foundry/weapon_foundry_catalog.gd")
const Ink := preload("res://scripts/weapon_foundry/weapon_foundry_ink.gd")

const MIN_WEAPON_RATIO := 0.46
const CHARACTER_HEIGHT := 248.0


static func poly(canvas: CanvasItem, points: PackedVector2Array, fill: Color, outline: float = 3.2) -> void:
	if points.size() < 3:
		return
	canvas.draw_colored_polygon(points, fill)
	var loop := points.duplicate()
	loop.append(loop[0])
	canvas.draw_polyline(loop, Ink.INK, outline, true)


static func oval(canvas: CanvasItem, center: Vector2, rx: float, ry: float, fill: Color, outline: float = 3.2) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var ang := TAU * float(i) / 20.0
		pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
	poly(canvas, pts, fill, outline)


static func burst(canvas: CanvasItem, at: Vector2, radius: float, fill: Color, spikes: int = 10) -> void:
	var pts := PackedVector2Array()
	for i in spikes * 2:
		var ang := -PI * 0.5 + TAU * float(i) / float(spikes * 2)
		var reach := radius if i % 2 == 0 else radius * 0.52
		pts.append(at + Vector2(cos(ang), sin(ang)) * reach)
	poly(canvas, pts, fill, 4.0)


static func weapon_native_length(weapon_id: String) -> float:
	return float(Catalog.weapon_row(weapon_id).get("native_length", 92.0))


static func readable_weapon_scale(character_height: float, weapon_id: String) -> float:
	var native := maxf(weapon_native_length(weapon_id), 1.0)
	var char_scale := maxf(character_height, 1.0) / CHARACTER_HEIGHT
	var drawn := native * char_scale
	var min_length := maxf(character_height, 1.0) * MIN_WEAPON_RATIO
	if drawn >= min_length:
		return char_scale
	return min_length / native


static func preview_metrics(character_height: float, weapon_id: String) -> Dictionary:
	var scale := readable_weapon_scale(character_height, weapon_id)
	var length := weapon_native_length(weapon_id) * scale
	return {
		"character_height": character_height,
		"weapon_id": weapon_id,
		"scale": scale,
		"weapon_length": length,
		"ratio": length / maxf(character_height, 1.0),
		"readable": length + 0.01 >= character_height * MIN_WEAPON_RATIO,
	}


static func draw_preview(canvas: CanvasItem, size: Vector2, weapon_id: String, mods: Dictionary, time: float = 0.0, shout: String = "", hero: bool = false) -> void:
	Ink.draw_panel_frame(canvas, size, Ink.PAPER_DEEP)
	var character_height := minf(size.y * 0.62, CHARACTER_HEIGHT * (size.y / 420.0))
	if hero:
		character_height = minf(size.y * 0.72, 420.0)
	character_height = maxf(character_height, 168.0)
	var origin := Vector2(size.x * 0.38, size.y * 0.58 + sin(time * 2.2) * 4.0)
	_draw_speed_lines(canvas, size, origin)
	_draw_shadow(canvas, origin, character_height)
	_draw_defender(canvas, origin, character_height)
	var metrics := preview_metrics(character_height, weapon_id)
	var gun_scale := float(metrics["scale"])
	var grip := origin + Vector2(character_height * 0.28, character_height * 0.08)
	draw_weapon(canvas, weapon_id, grip, gun_scale, mods, time)
	if shout != "":
		_draw_shout(canvas, size, shout)
	var caption := Catalog.display_name(weapon_id)
	var font2 := ThemeDB.fallback_font
	canvas.draw_string(font2, Vector2(18, size.y - 16), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Ink.INK)


static func draw_weapon(canvas: CanvasItem, weapon_id: String, grip: Vector2, scale: float, mods: Dictionary, time: float = 0.0) -> void:
	var hold := str(Catalog.weapon_row(weapon_id).get("hold", "pistol"))
	var muzzle := grip
	match hold:
		"rifle":
			muzzle = _draw_rifle(canvas, grip, scale)
		"smg":
			muzzle = _draw_smg(canvas, grip, scale)
		"shotgun":
			muzzle = _draw_shotgun(canvas, grip, scale)
		"revolver":
			muzzle = _draw_revolver(canvas, grip, scale)
		"tesla":
			muzzle = _draw_tesla(canvas, grip, scale, time)
		"crossbow":
			muzzle = _draw_crossbow(canvas, grip, scale)
		"censer":
			muzzle = _draw_censer(canvas, grip, scale, time)
		_:
			muzzle = _draw_pistol(canvas, grip, scale)
	_draw_mods(canvas, grip, muzzle, scale, mods, time)


static func _draw_speed_lines(canvas: CanvasItem, size: Vector2, origin: Vector2) -> void:
	var ink := Color(Ink.INK, 0.16)
	for i in 8:
		var y := origin.y - 110.0 + float(i) * 26.0
		canvas.draw_line(Vector2(16.0, y), Vector2(size.x * 0.22, y + 8.0), ink, 3.0, true)


static func _draw_shadow(canvas: CanvasItem, origin: Vector2, height: float) -> void:
	oval(canvas, origin + Vector2(10, height * 0.46), height * 0.28, height * 0.07, Color(0.10, 0.06, 0.04, 0.28), 0.0)


static func _draw_defender(canvas: CanvasItem, origin: Vector2, height: float) -> void:
	var s := height / CHARACTER_HEIGHT
	var boot := Color("3A2418")
	var coat := Color("3A2154")
	var trim := Color("F5C542")
	var skin := Color("F0C39A")
	var hair := Color("5A3A22")
	poly(canvas, _rect(origin + Vector2(-30, 58) * s, Vector2(22, 54) * s), boot, 3.2 * s)
	poly(canvas, _rect(origin + Vector2(10, 58) * s, Vector2(22, 54) * s), boot, 3.2 * s)
	poly(canvas, _rect(origin + Vector2(-34, 104) * s, Vector2(30, 16) * s), boot.darkened(0.1), 3.0 * s)
	poly(canvas, _rect(origin + Vector2(8, 104) * s, Vector2(30, 16) * s), boot.darkened(0.1), 3.0 * s)
	poly(canvas, PackedVector2Array([
		origin + Vector2(-50, -10) * s,
		origin + Vector2(48, -12) * s,
		origin + Vector2(60, 70) * s,
		origin + Vector2(-62, 72) * s,
	]), coat, 3.4 * s)
	canvas.draw_line(origin + Vector2(-58, 62) * s, origin + Vector2(56, 60) * s, trim, 7.0 * s, true)
	poly(canvas, PackedVector2Array([
		origin + Vector2(-10, -6) * s,
		origin + Vector2(12, -6) * s,
		origin + Vector2(16, 56) * s,
		origin + Vector2(-14, 56) * s,
	]), Color("F08A24"), 3.0 * s)
	oval(canvas, origin + Vector2(0, -6) * s, 8.0 * s, 8.0 * s, trim, 2.6 * s)
	_limb(canvas, origin + Vector2(-56, 8) * s, origin + Vector2(-78, 50) * s, 12.0 * s, coat.darkened(0.08))
	_limb(canvas, origin + Vector2(52, 4) * s, origin + Vector2(86, 28) * s, 12.0 * s, coat.darkened(0.08))
	oval(canvas, origin + Vector2(-80, 54) * s, 11.0 * s, 11.0 * s, skin, 2.8 * s)
	oval(canvas, origin + Vector2(90, 30) * s, 11.0 * s, 11.0 * s, skin, 2.8 * s)
	oval(canvas, origin + Vector2(0, -54) * s, 36.0 * s, 36.0 * s, skin, 3.4 * s)
	poly(canvas, PackedVector2Array([
		origin + Vector2(-30, -78) * s,
		origin + Vector2(30, -78) * s,
		origin + Vector2(26, -58) * s,
		origin + Vector2(-26, -58) * s,
	]), hair, 3.0 * s)
	canvas.draw_line(origin + Vector2(-14, -36) * s, origin + Vector2(-3, -34) * s, hair, 3.2 * s, true)
	canvas.draw_line(origin + Vector2(14, -36) * s, origin + Vector2(3, -34) * s, hair, 3.2 * s, true)
	oval(canvas, origin + Vector2(-13, -50) * s, 7.0 * s, 8.0 * s, Color.WHITE, 2.4 * s)
	oval(canvas, origin + Vector2(13, -50) * s, 7.0 * s, 8.0 * s, Color.WHITE, 2.4 * s)
	canvas.draw_circle(origin + Vector2(-12, -49) * s, 2.8 * s, Ink.INK)
	canvas.draw_circle(origin + Vector2(14, -49) * s, 2.8 * s, Ink.INK)
	canvas.draw_arc(origin + Vector2(0, -38) * s, 12.0 * s, 0.2, PI - 0.2, 12, Ink.INK, 3.2 * s, true)
	canvas.draw_circle(origin + Vector2(-22, -42) * s, 4.0 * s, Color(0.95, 0.45, 0.42, 0.45))
	canvas.draw_circle(origin + Vector2(22, -42) * s, 4.0 * s, Color(0.95, 0.45, 0.42, 0.45))
	# Wide brim hat so the defender reads as a comic rooftop hero.
	oval(canvas, origin + Vector2(0, -78) * s, 54.0 * s, 12.0 * s, Color("C89B54"), 3.2 * s)
	poly(canvas, _rect(origin + Vector2(-24, -108) * s, Vector2(48, 32) * s), Color("8E5A2A"), 3.2 * s)
	canvas.draw_line(origin + Vector2(-24, -84) * s, origin + Vector2(24, -84) * s, Ink.CHERRY, 5.0 * s, true)


static func _draw_pistol(canvas: CanvasItem, grip: Vector2, scale: float) -> Vector2:
	var muzzle := grip + Vector2(78, -10) * scale
	poly(canvas, PackedVector2Array([
		grip + Vector2(-8, -10) * scale,
		muzzle + Vector2(10, -8) * scale,
		muzzle + Vector2(10, 8) * scale,
		grip + Vector2(12, 10) * scale,
		grip + Vector2(6, 28) * scale,
		grip + Vector2(-12, 26) * scale,
	]), Color("3A2418"), 3.2 * scale)
	poly(canvas, _rect(grip + Vector2(8, -8) * scale, Vector2(58, 12) * scale), Color("C89B54"), 2.6 * scale)
	canvas.draw_circle(muzzle, 5.0 * scale, Color("F5C542"))
	return muzzle + Vector2(10, 0) * scale


static func _draw_rifle(canvas: CanvasItem, grip: Vector2, scale: float) -> Vector2:
	var muzzle := grip + Vector2(132, -8) * scale
	poly(canvas, PackedVector2Array([
		grip + Vector2(-22, -8) * scale,
		grip + Vector2(-8, -12) * scale,
		muzzle + Vector2(8, -7) * scale,
		muzzle + Vector2(8, 7) * scale,
		grip + Vector2(18, 10) * scale,
		grip + Vector2(8, 26) * scale,
		grip + Vector2(-10, 24) * scale,
		grip + Vector2(-28, 8) * scale,
	]), Color("5A3A22"), 3.2 * scale)
	poly(canvas, _rect(grip + Vector2(10, -7) * scale, Vector2(112, 10) * scale), Color("8A9098"), 2.6 * scale)
	canvas.draw_circle(muzzle, 5.0 * scale, Color("D9E4EE"))
	return muzzle + Vector2(8, 0) * scale


static func _draw_smg(canvas: CanvasItem, grip: Vector2, scale: float) -> Vector2:
	var muzzle := grip + Vector2(102, -6) * scale
	poly(canvas, PackedVector2Array([
		grip + Vector2(-16, -14) * scale,
		muzzle + Vector2(8, -10) * scale,
		muzzle + Vector2(8, 10) * scale,
		grip + Vector2(16, 12) * scale,
		grip + Vector2(8, 30) * scale,
		grip + Vector2(-14, 28) * scale,
	]), Color("2C3340"), 3.2 * scale)
	poly(canvas, _rect(grip + Vector2(4, 12) * scale, Vector2(16, 28) * scale), Color("1A120C"), 2.6 * scale)
	canvas.draw_circle(muzzle, 5.0 * scale, Color("F08A24"))
	return muzzle + Vector2(8, 0) * scale


static func _draw_shotgun(canvas: CanvasItem, grip: Vector2, scale: float) -> Vector2:
	var muzzle := grip + Vector2(108, -8) * scale
	poly(canvas, PackedVector2Array([
		grip + Vector2(-24, -6) * scale,
		muzzle + Vector2(10, -12) * scale,
		muzzle + Vector2(10, 12) * scale,
		grip + Vector2(14, 12) * scale,
		grip + Vector2(4, 26) * scale,
		grip + Vector2(-18, 22) * scale,
	]), Color("6B3A22"), 3.2 * scale)
	canvas.draw_line(grip + Vector2(16, -8) * scale, muzzle + Vector2(8, -8) * scale, Color("C89B54"), 5.0 * scale, true)
	canvas.draw_line(grip + Vector2(16, 2) * scale, muzzle + Vector2(8, 2) * scale, Color("C89B54"), 5.0 * scale, true)
	return muzzle + Vector2(10, 0) * scale


static func _draw_revolver(canvas: CanvasItem, grip: Vector2, scale: float) -> Vector2:
	var muzzle := grip + Vector2(86, -8) * scale
	poly(canvas, PackedVector2Array([
		grip + Vector2(-8, -10) * scale,
		muzzle + Vector2(10, -7) * scale,
		muzzle + Vector2(10, 7) * scale,
		grip + Vector2(14, 10) * scale,
		grip + Vector2(6, 28) * scale,
		grip + Vector2(-12, 26) * scale,
	]), Color("3A2418"), 3.2 * scale)
	oval(canvas, grip + Vector2(28, 0) * scale, 16.0 * scale, 16.0 * scale, Color("C89B54"), 3.0 * scale)
	canvas.draw_circle(muzzle, 5.0 * scale, Color("F5C542"))
	return muzzle + Vector2(10, 0) * scale


static func _draw_tesla(canvas: CanvasItem, grip: Vector2, scale: float, time: float) -> Vector2:
	var muzzle := grip + Vector2(112, -10) * scale
	poly(canvas, PackedVector2Array([
		grip + Vector2(-10, -8) * scale,
		grip + Vector2(70, -16) * scale,
		grip + Vector2(78, 16) * scale,
		grip + Vector2(8, 14) * scale,
		grip + Vector2(4, 28) * scale,
		grip + Vector2(-12, 26) * scale,
	]), Color("3A2154"), 3.2 * scale)
	for i in 4:
		var x := 28.0 + float(i) * 16.0
		oval(canvas, grip + Vector2(x, -2) * scale, 10.0 * scale, 14.0 * scale, Color("7B4DFF"), 2.6 * scale)
	var spark := 8.0 + sin(time * 10.0) * 4.0
	canvas.draw_circle(muzzle, spark * scale, Color("2EC4E6"))
	return muzzle + Vector2(12, 0) * scale


static func _draw_crossbow(canvas: CanvasItem, grip: Vector2, scale: float) -> Vector2:
	var muzzle := grip + Vector2(118, -6) * scale
	poly(canvas, _rect(grip + Vector2(-8, -6) * scale, Vector2(120, 12) * scale), Color("6B3A22"), 3.0 * scale)
	poly(canvas, PackedVector2Array([
		grip + Vector2(78, -34) * scale,
		grip + Vector2(92, -6) * scale,
		grip + Vector2(78, 22) * scale,
		grip + Vector2(70, -6) * scale,
	]), Color("C89B54"), 3.0 * scale)
	canvas.draw_line(grip + Vector2(78, -32) * scale, grip + Vector2(78, 20) * scale, Ink.INK, 2.4 * scale, true)
	return muzzle + Vector2(8, 0) * scale


static func _draw_censer(canvas: CanvasItem, grip: Vector2, scale: float, time: float) -> Vector2:
	var swing := sin(time * 3.4) * 10.0
	var pot := grip + Vector2(70 + swing, 18) * scale
	canvas.draw_line(grip, pot + Vector2(0, -18) * scale, Ink.INK, 3.0 * scale, true)
	oval(canvas, pot, 22.0 * scale, 18.0 * scale, Color("C89B54"), 3.2 * scale)
	canvas.draw_circle(pot + Vector2(0, -8) * scale, 6.0 * scale, Color("F08A24"))
	poly(canvas, _rect(grip + Vector2(-10, -8) * scale, Vector2(22, 28) * scale), Color("3A2418"), 3.0 * scale)
	return pot + Vector2(24, 0) * scale


static func _draw_mods(canvas: CanvasItem, grip: Vector2, muzzle: Vector2, scale: float, mods: Dictionary, time: float) -> void:
	var bayonet := Catalog.clamp_rank(int(mods.get(Catalog.SLOT_BAYONET, 0)))
	var salt := Catalog.clamp_rank(int(mods.get(Catalog.SLOT_SALT, 0)))
	var scope := Catalog.clamp_rank(int(mods.get(Catalog.SLOT_SCOPE, 0)))
	var drum := Catalog.clamp_rank(int(mods.get(Catalog.SLOT_DRUM, 0)))
	if bayonet > 0:
		var blade := 18.0 + float(bayonet) * 8.0
		poly(canvas, PackedVector2Array([
			muzzle + Vector2(0, 6) * scale,
			muzzle + Vector2(blade, 2) * scale,
			muzzle + Vector2(blade + 8.0, 8) * scale,
			muzzle + Vector2(0, 14) * scale,
		]), Color("E8F0F6"), 2.8 * scale)
		canvas.draw_line(muzzle + Vector2(2, 10) * scale, muzzle + Vector2(blade, 7) * scale, Color("8AA0B4"), 2.0 * scale, true)
	if salt > 0:
		for i in salt + 1:
			var shell := grip + Vector2(18.0 + float(i) * 12.0, 16) * scale
			poly(canvas, _rect(shell, Vector2(8, 14) * scale), Color("F4F0C8"), 2.2 * scale)
			canvas.draw_rect(Rect2(shell + Vector2(0, 8) * scale, Vector2(8, 6) * scale), Color("F5C542"), true)
		if salt >= 2:
			burst(canvas, grip + Vector2(36, -28) * scale, (10.0 + float(salt) * 2.0) * scale, Color("FFF4D6"), 8)
	if scope > 0:
		var tube := grip + Vector2(34, -22 - float(scope) * 2.0) * scale
		poly(canvas, _rect(tube, Vector2(28.0 + float(scope) * 6.0, 12) * scale), Color("2C3340"), 2.6 * scale)
		oval(canvas, tube + Vector2(28.0 + float(scope) * 6.0, 6) * scale, 8.0 * scale, 8.0 * scale, Color("2EC4E6"), 2.4 * scale)
		canvas.draw_circle(tube + Vector2(28.0 + float(scope) * 6.0, 6) * scale, 3.4 * scale, Color("E8FBFF"))
	if drum > 0:
		var radius := 12.0 + float(drum) * 4.0
		oval(canvas, grip + Vector2(22, 28) * scale, radius * scale, radius * scale, Color("E23D3D"), 3.0 * scale)
		canvas.draw_circle(grip + Vector2(22, 28) * scale, 4.0 * scale, Color("F5C542"))
		if drum >= 3:
			canvas.draw_arc(grip + Vector2(22, 28) * scale, (radius + 4.0) * scale, 0.0, TAU, 16, Ink.GOLD, 2.4 * scale, true)
	if salt >= 3:
		var flicker := 0.6 + 0.4 * sin(time * 8.0)
		canvas.draw_circle(muzzle + Vector2(6, -10) * scale, 7.0 * scale * flicker, Color(1.0, 0.92, 0.45, 0.85))


static func _rect(origin: Vector2, size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		origin,
		origin + Vector2(size.x, 0),
		origin + size,
		origin + Vector2(0, size.y),
	])


static func _draw_shout(canvas: CanvasItem, size: Vector2, shout: String) -> void:
	var bubble := Rect2(Vector2(size.x - 214.0, 16.0), Vector2(196.0, 58.0))
	burst(canvas, bubble.position + Vector2(28, 28), 26.0, Ink.GOLD, 9)
	canvas.draw_rect(bubble, Ink.CREAM, true)
	canvas.draw_rect(bubble, Ink.INK, false, 5.0)
	var font := ThemeDB.fallback_font
	canvas.draw_string(font, bubble.position + Vector2(16, 38), shout, HORIZONTAL_ALIGNMENT_LEFT, 164, 26, Ink.CHERRY)


static func _limb(canvas: CanvasItem, a: Vector2, b: Vector2, radius: float, fill: Color) -> void:
	canvas.draw_line(a, b, Ink.INK, radius * 2.0 + 5.0, true)
	canvas.draw_circle(a, radius + 2.4, Ink.INK)
	canvas.draw_circle(b, radius + 2.4, Ink.INK)
	canvas.draw_line(a, b, fill, radius * 2.0, true)
	canvas.draw_circle(a, radius, fill)
	canvas.draw_circle(b, radius, fill)
