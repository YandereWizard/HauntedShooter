extends Node2D

## Above window boards and the gate, so a tracer leaving a boarded sash stays visible.
##
## [method _look] is the loud tracer for each [code]shot.kind[/code]. Testing off
## asks [ShotStyle] to shorten that look, so a new gun only adds a branch here.
const LAYER_Z := 3000

var sim: GameSimulation
var _spread_drawn: Dictionary = {}
## owner id -> {muzzle, aim} in simulation space. A goth-rig gun sets this so
## the drawn round leaves her barrel and still meets the simulated impact.
var _muzzle_visual: Dictionary = {}
## owner id -> true when that defender's IK rig covers every catalog gun.
var _muzzle_full: Dictionary = {}


func set_muzzle_visual(owner_id: int, muzzle: Vector2, aim: Vector2, full_arsenal: bool = false) -> void:
	_muzzle_visual[owner_id] = {"muzzle": muzzle, "aim": aim}
	_muzzle_full[owner_id] = full_arsenal


func clear_muzzle_visual(owner_id: int) -> void:
	_muzzle_visual.erase(owner_id)
	_muzzle_full.erase(owner_id)


## Where to draw this round. Shots from a goth-rig gun start at her muzzle
## and reach the same point the simulation does, including the cone's miss.
## A gun without an attachment keeps the simulated point.
func visual_point(shot) -> Vector2:
	var raw := Vector2(shot.x, shot.y)
	var row = _muzzle_visual.get(int(shot.owner_id), null)
	if row == null:
		return raw
	var full := bool(_muzzle_full.get(int(shot.owner_id), false))
	if not full and not GothRig.supports(str(shot.weapon_id)):
		return raw
	var origin := Vector2(shot.origin_x, shot.origin_y)
	var muzzle: Vector2 = row["muzzle"]
	var aim: Vector2 = row["aim"]
	var traveled := raw - origin
	var span := origin.distance_to(aim)
	if span < 8.0:
		return muzzle + traveled
	var dir := Vector2(shot.vx, shot.vy)
	if dir.length_squared() < 1.0:
		dir = aim - origin
	if dir.length_squared() < 1.0:
		return muzzle + traveled
	var impact := origin + dir.normalized() * span
	var along := clampf(traveled.length() / span, 0.0, 1.0)
	return muzzle.lerp(impact, along)

func _init() -> void:
	z_index = LAYER_Z

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if sim == null:
		return
	_spread_drawn.clear()
	for note in sim.bishop_notes:
		_draw_bishop_note(note)
	for shot in sim.projectiles:
		var look := _look(shot)
		var build := BuildLook.profile_for_shot(sim, shot)
		if bool(shot.spectral):
			_draw_spectral_tracer(shot, look)
			continue
		if _draw_hold_shot(shot):
			# Hold guns draw a bullet sprite. A Keystone or Masterwork still
			# needs the path trail so the evolved shot reads on the hill.
			if bool(build.get("active", false)):
				_draw_build_trail(shot, look, build)
			continue
		if ShotStyle.testing():
			_draw_testing(shot, look, build)
		elif _solid_quiet(str(shot.kind)):
			# The shared fade leaves a single round as a speck. These stay a
			# short coat-tinted streak so a stake or a silver round still reads.
			_draw_quiet_solid(shot, look, build)
		else:
			ShotStyle.draw_quiet(self, shot, look, sim, visual_point(shot), build)


## Loud streak for one round. Testing on draws this as-is. Testing off shortens it.
## Pellet, bat, and buck stay short dashes so a volley does not smear.
func _look(shot) -> Dictionary:
	var length := 22.0
	var width := 4.0
	var color := Color("FFF6D0")
	var tip := Color("FFFBEA")
	var trail := 0.0
	if shot.kind == "rifle":
		length = 34.0
		width = 5.5
		color = Color("FFB060")
		tip = Color("FFE0A0")
	elif shot.kind == "smg":
		length = 36.0
		width = 3.0
		color = Color("F4F7FF")
		tip = Color("FFFFFF")
		trail = 112.0
	elif shot.kind == "pellet":
		length = 16.0
		width = 3.5
		color = Color("E8C070")
		tip = Color("FFF0C0")
	elif shot.kind == "bat":
		length = 18.0
		width = 5.0
		color = Color("3A2A44")
		tip = Color("C8B0D8")
	elif shot.kind == "silver":
		length = 28.0
		width = 3.5
		color = Color("E8EEF4")
		tip = Color("FFFFFF")
	elif shot.kind == "moon":
		length = 48.0
		width = 6.0
		color = Color("D8E4FF")
		tip = Color("FFF8E0")
	elif shot.kind == "stake":
		length = 96.0
		width = 7.0
		color = Color("C4A574")
		tip = Color("6A4020")
	if shot.spectral:
		length += 58.0
		width += 5.5
		color = Color("5CE1E6")
		tip = Color("E8D8FF")
	return {
		"length": length,
		"width": width,
		"color": color,
		"tip": tip,
		"trail": trail,
		"spectral": bool(shot.spectral),
	}


func _draw_bishop_note(note) -> void:
	var pos := Vector2(float(note.get("x", 0.0)), float(note.get("y", 0.0)))
	var vel := Vector2(float(note.get("vx", 0.0)), float(note.get("vy", 1.0)))
	var dir := vel.normalized() if vel.length_squared() > 1.0 else Vector2.UP
	draw_circle(pos, 11.0, Color(0.78, 0.61, 0.33, 0.92))
	draw_circle(pos, 6.4, Color(0.96, 0.86, 0.52, 0.96))
	draw_circle(pos + Vector2(-2.0, -2.0), 2.4, Color(1.0, 0.96, 0.82, 0.95))
	draw_line(pos - dir * 18.0, pos, Color(0.96, 0.73, 0.32, 0.55), 3.2, true)
	# Brass note stem so the orb reads as a shootable chord, not a bullet.
	draw_line(pos + Vector2(7.0, -2.0), pos + Vector2(7.0, -16.0), Color(0.90, 0.78, 0.42, 0.9), 2.0, true)
	draw_circle(pos + Vector2(11.0, -16.0), 3.0, Color(0.96, 0.84, 0.48, 0.92))


func _draw_spectral_tracer(shot, look: Dictionary) -> void:
	var pos := visual_point(shot)
	var vel := Vector2(shot.vx, shot.vy)
	var dir := Vector2.DOWN
	if vel.length_squared() > 1.0:
		dir = vel.normalized()
	var length := maxf(float(look.get("length", 22.0)) + 58.0, 78.0)
	var tail := pos - dir * length
	draw_line(tail, pos, Color(0.62, 0.38, 0.95, 0.34), 11.0, true)
	draw_line(tail, pos, Color(0.32, 0.94, 0.98, 0.72), 5.4, true)
	draw_line(pos - dir * (length * 0.45), pos, Color(0.86, 0.98, 1.0, 0.95), 2.4, true)
	draw_circle(pos, 4.6, Color(0.9, 0.8, 1.0, 0.98))
	draw_circle(pos, 2.2, Color(1, 1, 1, 0.95))


func _draw_hold_shot(shot) -> bool:
	var weapon_id := str(shot.weapon_id)
	if not HoldBank.shows_bullet(weapon_id):
		return false
	var kind := str(shot.kind)
	# Bats and the moonbeam keep their own streaks. A bullet sprite is the wrong shape.
	if kind == "bat" or kind == "moon":
		return false
	var row := HoldBank.weapon(weapon_id)
	var fx := HoldBank.fx_id(weapon_id)
	var spec := HoldBank.fx_spec(fx)
	var frames: Array = spec.get("projectile_frames", [])
	if frames.is_empty() or HoldBank.fx_texture(fx) == null:
		return false
	# A spread shares one cluster sprite. The other pellets stay invisible.
	if HoldBank.impact_mode(weapon_id) == "one":
		var owner := int(shot.owner_id)
		var key := "%s:%s" % [weapon_id, owner]
		if _spread_drawn.has(key):
			return true
		_spread_drawn[key] = true
	var vel := Vector2(shot.vx, shot.vy)
	var rot := vel.angle() if vel.length_squared() > 1.0 else 0.0
	var tint := Color.WHITE
	if bool(shot.spectral):
		tint = tint.lerp(Color(0.62, 0.92, 1.0), 0.45)
	var build := BuildLook.profile_for_shot(sim, shot)
	if bool(build.get("active", false)):
		tint = tint.lerp(build.get("trail", tint), 0.45 + 0.2 * float(build.get("intensity", 0.6)))
	var frame := int(frames[int(shot.age * 12.0) % frames.size()])
	HoldBank.draw_fx(self, fx, frame, visual_point(shot), rot, HoldBank.projectile_scale(row), tint, true)
	return true


func _draw_build_trail(shot, look: Dictionary, build: Dictionary) -> void:
	if ShotStyle.testing():
		_draw_testing(shot, look, build)
	elif _solid_quiet(str(shot.kind)):
		_draw_quiet_solid(shot, look, build)
	else:
		ShotStyle.draw_quiet(self, shot, look, sim, visual_point(shot), build)


func _draw_testing(shot, look: Dictionary, build: Dictionary = {}) -> void:
	var pos := visual_point(shot)
	var vel := Vector2(shot.vx, shot.vy)
	var tail := pos
	var length := float(look["length"])
	var width := float(look["width"])
	var color: Color = look["color"]
	var tip: Color = look["tip"]
	if bool(build.get("active", false)):
		color = color.lerp(build.get("trail", color), 0.62)
		tip = tip.lerp(build.get("spark", tip), 0.55)
		length += 8.0 * float(build.get("intensity", 0.6))
	if vel.length_squared() > 1.0:
		tail = pos - vel.normalized() * length
		# A longer faint streak so a far SMG burst reads as a fan, not a dot.
		var trail := float(look["trail"])
		if trail > 1.0:
			var from := pos - vel.normalized() * trail
			draw_line(from, pos, Color(0.78, 0.9, 1.0, 0.42), 2.4, true)
		if bool(build.get("active", false)):
			var accent: Color = build.get("trail", color)
			accent.a = 0.5
			draw_line(pos - vel.normalized() * (length + 18.0), pos, accent, width + 2.0, true)
	if bool(look["spectral"]):
		draw_line(tail, pos, Color(0.35, 0.92, 0.95, 0.5), width + 6.0, true)
		draw_line(tail, pos, Color(0.62, 0.42, 0.95, 0.28), width + 10.0, true)
	draw_line(tail, pos, color, width, true)
	draw_circle(pos, width, tip)


func _solid_quiet(kind: String) -> bool:
	return kind == "stake" or kind == "silver" or kind == "moon"


## Same coat tint and length cap as the other quiet streaks, without the tail fade.
func _draw_quiet_solid(shot, look: Dictionary, build: Dictionary = {}) -> void:
	var metrics := ShotStyle.quiet_metrics(look, str(shot.kind), bool(shot.spectral), int(shot.owner_id), sim, build)
	var pos := visual_point(shot)
	var vel := Vector2(shot.vx, shot.vy)
	var dir := Vector2.DOWN
	if vel.length_squared() > 1.0:
		dir = vel.normalized()
	var length := float(metrics["length"])
	var tail := pos - dir * length
	var body: Color = metrics["color"]
	body.a = 0.92
	if bool(build.get("active", false)):
		var accent: Color = build.get("trail", body)
		accent.a = 0.42
		draw_line(pos - dir * (length + 10.0), pos, accent, float(metrics["width"]) + 1.6, true)
	draw_line(tail, pos, body, float(metrics["width"]) + 0.8, true)
	draw_circle(pos, float(metrics["head"]) + 0.6, metrics["tip"])
