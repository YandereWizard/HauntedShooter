extends RefCounted
class_name ShotStyle

## View-only switch for the loud debug look.
##
## [method testing] is the flag bullet, tracer, cone, muzzle, spark, and Tesla
## drawing reads. Gameplay, hit detection, and the simulation do not.
## [code]Net.set_testing[/code] is what saves it. The default is off.
##
## A new gun adds its loud tracer in [code]ProjectileLayer._look[/code]. Testing
## off shortens that streak, fades the tail, and tints it with the shooter's
## coat. It does not need a second quiet branch. A pellet kind
## ([code]pellet[/code], [code]bat[/code], [code]buck[/code], or any loud streak
## of 18px or less) stays a short dash so a multi-pellet volley still reads.

static var enabled := false

static func testing() -> bool:
	return enabled


## Same four coats as the defender sprites, in slot order.
const COAT_COLORS: Array[Color] = [
	Color("F08A24"),
	Color("1A4FA8"),
	Color("1B7A3A"),
	Color("6E2E9A"),
]

static func coat_for(sim: GameSimulation, owner_id: int) -> Color:
	if sim == null:
		return Color("F6EBD4")
	var player := sim.player_by_id(owner_id)
	if player == null:
		var survivor := sim.survivor_by_owner(owner_id)
		if survivor != null:
			player = sim.player_by_id(survivor.buyer_id)
	if player == null:
		return Color("F6EBD4")
	return COAT_COLORS[posmod(player.coat, COAT_COLORS.size())]


## Quiet numbers for one loud look. [param look] is the dictionary from
## [code]ProjectileLayer._look[/code].
static func quiet_metrics(look: Dictionary, kind: String, spectral: bool, owner_id: int, sim: GameSimulation, build: Dictionary = {}) -> Dictionary:
	var loud_length := float(look.get("length", 22.0))
	var loud_width := float(look.get("width", 4.0))
	var pellet := _pellet_kind(kind, loud_length)
	# Short next to the loud fan, long enough that the shot still has a direction.
	var length := clampf(loud_length * 0.85, 20.0, 32.0)
	var width := clampf(loud_width * 0.48, 1.7, 2.25)
	if pellet:
		length = clampf(loud_length * 0.8, 12.0, 16.0)
		width = clampf(loud_width * 0.4, 1.2, 1.55)
	if spectral:
		length = minf(length + 18.0, 52.0)
		width = minf(width + 1.4, 3.6)
	var coat := coat_for(sim, owner_id)
	var color: Color = look.get("color", Color("FFF6D0"))
	color = color.lerp(coat, 0.28)
	color = color.lerp(Color(1.0, 0.97, 0.9), 0.12)
	color.a = 0.84 if spectral else 0.8
	var tip := Color(1.0, 0.99, 0.96).lerp(coat, 0.16)
	tip.a = 0.98
	if spectral:
		color = Color(0.36, 0.9, 0.94, 0.9)
		tip = Color(0.86, 0.76, 1.0, 0.98)
	if bool(build.get("active", false)):
		var trail: Color = build.get("trail", color)
		var intensity := float(build.get("intensity", 0.6))
		color = color.lerp(trail, 0.48 + 0.22 * intensity)
		color.a = 0.9 if spectral else 0.86
		tip = tip.lerp(build.get("spark", trail), 0.55)
		tip.a = 0.98
		length = minf(length + 4.0 + 6.0 * intensity, 42.0)
		width = minf(width + 0.25 + 0.2 * intensity, 2.7)
	return {
		"length": length,
		"width": width,
		"color": color,
		"tip": tip,
		"head": clampf(width * 1.15, 2.15, 3.2),
	}


static func draw_quiet(canvas: CanvasItem, shot, look: Dictionary, sim: GameSimulation, at: Variant = null, build: Dictionary = {}) -> void:
	var metrics := quiet_metrics(look, str(shot.kind), bool(shot.spectral), int(shot.owner_id), sim, build)
	var pos: Vector2 = at if at is Vector2 else Vector2(shot.x, shot.y)
	var vel := Vector2(shot.vx, shot.vy)
	var dir := Vector2.DOWN
	if vel.length_squared() > 1.0:
		dir = vel.normalized()
	var length := float(metrics["length"])
	var width := float(metrics["width"])
	var tail := pos - dir * length
	var body: Color = metrics["color"]
	var mid := tail.lerp(pos, 0.38)
	var neck := tail.lerp(pos, 0.7)
	var fade := body
	fade.a = body.a * 0.12
	var mid_color := body
	mid_color.a = body.a * 0.55
	if bool(build.get("active", false)):
		var accent: Color = build.get("trail", body)
		accent.a = 0.38 + 0.22 * float(build.get("intensity", 0.6))
		var accent_tail := pos - dir * (length + 8.0 + 8.0 * float(build.get("intensity", 0.6)))
		canvas.draw_line(accent_tail, pos, accent, width + 1.4, true)
	canvas.draw_line(tail, mid, fade, width, true)
	canvas.draw_line(mid, neck, mid_color, width, true)
	canvas.draw_line(neck, pos, body, width, true)
	canvas.draw_circle(pos, float(metrics["head"]), metrics["tip"])


static func _pellet_kind(kind: String, loud_length: float) -> bool:
	if kind == "pellet" or kind == "bat" or kind == "buck":
		return true
	return loud_length > 0.0 and loud_length <= 18.0
