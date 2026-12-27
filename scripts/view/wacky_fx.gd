extends Node2D

## Wax orbs, vinyl discs, toast slugs, puddles, and DING pops.
## The simulation owns the positions. This node only draws them.

var sim: GameSimulation


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null or sim.wacky_state.is_empty():
		return
	var state := sim.wacky_state
	for row in state.get("puddles", []):
		_puddle(row)
	for row in state.get("orbs", []):
		_orb(row)
	for row in state.get("discs", []):
		_disc(row)
	for row in state.get("shards", []):
		_shard(row)
	for row in state.get("slugs", []):
		_slug(row)
	for row in state.get("gears", []):
		_gear(row)
	for row in state.get("puffs", []):
		_puff(row)
	for row in state.get("flashes", []):
		_flash(row)


func _puddle(row: Dictionary) -> void:
	var at := Vector2(float(row["x"]), float(row["y"]))
	var radius := float(row.get("r", 42.0))
	draw_circle(at, radius, Color(0.94, 0.90, 0.82, 0.62))
	draw_circle(at + Vector2(radius * 0.18, radius * 0.12), radius * 0.72, Color(0.98, 0.86, 0.48, 0.42))
	draw_arc(at, radius, 0.0, TAU, 22, Color("F5B951"), 4.0, true)
	draw_circle(at + Vector2(-radius * 0.22, -radius * 0.16), radius * 0.30, Color(1.0, 0.90, 0.52, 0.70))
	draw_circle(at + Vector2(radius * 0.28, radius * 0.34), radius * 0.16, Color("EFE6D2"))
	draw_circle(at + Vector2(-radius * 0.34, radius * 0.30), radius * 0.12, Color("EFE6D2"))


func _orb(row: Dictionary) -> void:
	var at := WackyGuns.arc_point(row)
	var frame := int(float(row.get("age", 0.0)) / 0.08) % 2
	var scale := 0.22 if not bool(row.get("ballroom", false)) else 0.28
	HoldBank.draw_fx(self, "chandelier", frame, at, float(row.get("age", 0.0)) * 8.0, scale, Color.WHITE, false)
	var tail := at + Vector2(0.0, 14.0)
	draw_circle(tail, 7.0, Color("EFE6D2"))
	draw_circle(tail + Vector2(0.0, 10.0), 4.0, Color("F27D52"))


func _disc(row: Dictionary) -> void:
	var at := Vector2(float(row["x"]), float(row["y"]))
	var spin := Time.get_ticks_msec() / 40.0
	var frame := 1 if bool(row.get("cyan", false)) else 0
	var vel := Vector2(float(row.get("vx", 0.0)), float(row.get("vy", 0.0)))
	if vel.length_squared() > 1.0:
		var back := -vel.normalized()
		draw_line(at + back * 10.0, at + back * 34.0, Color(0.36, 0.88, 0.90, 0.55), 4.0, true)
	HoldBank.draw_fx(self, "phonograph", frame, at, spin, 0.24, Color.WHITE, false)
	if bool(row.get("cyan", false)):
		draw_arc(at, 20.0, spin, spin + 2.2, 10, Color("5CE1E6"), 2.8, true)


func _shard(row: Dictionary) -> void:
	var at := Vector2(float(row["x"]), float(row["y"]))
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(0, -10), at + Vector2(8, 6), at + Vector2(-7, 5)
	]), Color("1D1B26"))
	draw_circle(at, 3.0, Color("5CE1E6"))


func _slug(row: Dictionary) -> void:
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	if not bool(row.get("stuck", false)):
		at = WackyGuns.arc_point(row)
	var frame := 1 if bool(row.get("stuck", false)) else 0
	HoldBank.draw_fx(self, "toaster", frame, at, float(row.get("age", 0.0)) * 6.0, 0.22, Color.WHITE, false)
	if bool(row.get("stuck", false)):
		draw_circle(at + Vector2(0.0, 16.0), 5.0, Color("F27D52"))


func _gear(row: Dictionary) -> void:
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	HoldBank.draw_fx(self, "cuckoo", 0, at, float(row.get("spin", 0.0)), 0.18, Color.WHITE, false)


func _puff(row: Dictionary) -> void:
	if bool(row.get("pending", false)):
		return
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	HoldBank.draw_fx(self, "vacuum", 1, at, 0.0, 0.22, Color.WHITE, false)


func _flash(row: Dictionary) -> void:
	var at := Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	var radius := float(row.get("r", 32.0))
	var kind := str(row.get("kind", ""))
	var life := float(row.get("life", 0.2))
	var alpha := clampf(life / 0.28, 0.0, 1.0)
	if kind == "ding":
		draw_circle(at, radius, Color(0.95, 0.49, 0.32, 0.28 * alpha))
		HoldBank.draw_fx(self, "toaster", 3, at, 0.0, 0.30, Color(1, 1, 1, alpha), false)
		draw_string(ThemeDB.fallback_font, at + Vector2(-22.0, -radius - 8.0), "DING!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.96, 0.73, 0.32, alpha))
	elif kind == "ballroom":
		HoldBank.draw_fx(self, "chandelier", 4, at, 0.0, 0.26, Color(1, 1, 1, alpha), false)
	elif kind == "lp":
		HoldBank.draw_fx(self, "phonograph", 4, at, 0.0, 0.22, Color(1, 1, 1, alpha), false)
	elif kind == "chime":
		draw_circle(at, radius, Color(0.96, 0.78, 0.28, 0.22 * alpha))
		HoldBank.draw_fx(self, "cuckoo", 3, at, 0.0, 0.28, Color(1, 1, 1, alpha), false)
		draw_string(ThemeDB.fallback_font, at + Vector2(-28.0, -radius - 8.0), "CUCKOO!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.96, 0.78, 0.32, alpha))
	elif kind == "vacuum":
		draw_circle(at, radius, Color(0.55, 0.86, 0.78, 0.18 * alpha))
		HoldBank.draw_fx(self, "vacuum", 2, at, 0.0, 0.30, Color(1, 1, 1, alpha), false)
	else:
		HoldBank.draw_fx(self, "chandelier", 3, at, 0.0, 0.2, Color(1, 1, 1, alpha), false)
