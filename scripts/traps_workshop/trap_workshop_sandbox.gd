extends Control
class_name TrapWorkshopSandbox

## Live cartoon mini-yard. Test Trigger plays the selected trap against a dummy.

const Catalog := preload("res://scripts/traps_workshop/trap_workshop_catalog.gd")
const Art := preload("res://scripts/traps_workshop/trap_workshop_art.gd")
const Trigger := preload("res://scripts/traps_workshop/trap_workshop_trigger.gd")
const Ink := preload("res://scripts/traps_workshop/trap_workshop_ink.gd")

signal triggered(result: Dictionary)

var trap_id := Catalog.SPRING_COFFIN
var tier := 1
var dummy: Dictionary = Trigger.make_dummy()
var last_result: Dictionary = {}
var firing := false
var fire_t := 0.0
var idle_t := 0.0
var dummy_home := Vector2.ZERO
var dummy_draw := Vector2.ZERO
var trap_at := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(true)
	reset_dummy()


func configure(selected_id: String, selected_tier: int) -> void:
	trap_id = selected_id
	tier = selected_tier
	queue_redraw()


func reset_dummy() -> void:
	dummy = Trigger.make_dummy()
	firing = false
	fire_t = 0.0
	last_result = {}
	queue_redraw()


func test_trigger() -> Dictionary:
	var extras: Array = [
		{"id": "side_a", "tags": ["zombie"]},
		{"id": "side_b", "tags": ["ghost"]},
		{"id": "side_c", "tags": ["vampire"]},
		{"id": "side_d", "tags": ["zombie"]},
	]
	last_result = Trigger.fire(trap_id, tier, dummy, extras)
	if bool(last_result.get("ok", false)):
		dummy = last_result.get("dummy", dummy)
		firing = true
		fire_t = 0.0
		triggered.emit(last_result)
	queue_redraw()
	return last_result


func _process(delta: float) -> void:
	idle_t += delta
	if firing:
		fire_t += delta / 0.85
		if fire_t >= 1.0:
			firing = false
			fire_t = 1.0
			if float(dummy.get("hp", 0.0)) <= 0.0:
				dummy = Trigger.make_dummy()
	_layout_points()
	queue_redraw()


func _layout_points() -> void:
	trap_at = Vector2(size.x * 0.28, size.y * 0.68)
	dummy_home = Vector2(size.x * 0.70, size.y * 0.70)
	dummy_draw = dummy_home
	if firing:
		var push := float(last_result.get("pushed", 0.0))
		dummy_draw.x += push * 0.35 * sin(clampf(fire_t, 0.0, 1.0) * PI)
		if bool(last_result.get("launched", false)):
			dummy_draw.y -= 78.0 * sin(clampf(fire_t, 0.0, 1.0) * PI)


func _draw() -> void:
	_layout_points()
	draw_rect(Rect2(Vector2.ZERO, size), Ink.NAVY_DEEP, true)
	_draw_yard()
	_draw_blueprint_grid()
	var stats := Catalog.tier_row(trap_id, tier)
	Art.draw_trap_live(self, trap_id, trap_at, 1.35, idle_t if not firing else fire_t, firing)
	var hp_ratio := float(dummy.get("hp", 1.0)) / maxf(float(dummy.get("max_hp", 120.0)), 1.0)
	var airborne := dummy_home.y - dummy_draw.y
	var flash := 0.55 * (1.0 - fire_t) if firing else 0.0
	Art.draw_dummy(self, dummy_draw, 1.25, hp_ratio, airborne, flash)
	if firing:
		Art.draw_vfx(self, trap_id, trap_at, dummy_draw, fire_t, stats)
		var burst := str(last_result.get("burst", "POW!"))
		var shout_at := dummy_draw + Vector2(-52, -108)
		draw_string(ThemeDB.fallback_font, shout_at + Vector2(3, 3), burst, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Ink.INK)
		draw_string(ThemeDB.fallback_font, shout_at, burst, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Ink.GOLD)
	draw_rect(Rect2(Vector2.ZERO, size), Ink.INK, false, 6.0)
	draw_string(ThemeDB.fallback_font, Vector2(16, 28), "MINI-YARD SANDBOX", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Ink.CREAM_TEXT)
	draw_string(ThemeDB.fallback_font, Vector2(16, size.y - 16), "Dummy HP %d / %d" % [int(round(float(dummy.get("hp", 0.0)))), int(round(float(dummy.get("max_hp", 120.0))))], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Ink.CREAM_TEXT)


func _draw_yard() -> void:
	draw_rect(Rect2(Vector2(0, size.y * 0.58), Vector2(size.x, size.y * 0.42)), Color("3E6B2A"), true)
	draw_rect(Rect2(Vector2(0, size.y * 0.58), Vector2(size.x, 10)), Color("2A4A1C"), true)
	for i in 8:
		var x := 18.0 + float(i) * (size.x / 8.0)
		draw_circle(Vector2(x, size.y * 0.62 + float(i % 3) * 8.0), 3.0, Color("F5C542"))
	# tiny haunted fence
	for i in 7:
		var fx := 24.0 + float(i) * 28.0
		draw_rect(Rect2(Vector2(fx, size.y * 0.50), Vector2(8, 36)), Color("C9B48A"), true)
		draw_rect(Rect2(Vector2(fx, size.y * 0.50), Vector2(8, 36)), Ink.INK, false, 2.0)
	draw_rect(Rect2(Vector2(20, size.y * 0.54), Vector2(190, 8)), Color("8A6230"), true)
	draw_rect(Rect2(Vector2(20, size.y * 0.54), Vector2(190, 8)), Ink.INK, false, 2.0)


func _draw_blueprint_grid() -> void:
	var step := 28.0
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Ink.GRID, 1.0, true)
		x += step
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Ink.GRID, 1.0, true)
		y += step
