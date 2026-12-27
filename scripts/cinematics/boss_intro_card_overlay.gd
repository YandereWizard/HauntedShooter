extends Control
class_name BossIntroCardOverlay

## Snappy 1.5s comic-book splash when a boss (or featured threat) enters the yard.
## Non-blocking by default: the tree keeps running. Optional slow-mo is a hook
## the host can honor. Skippable, and reduced-motion drops the slash-in.

signal intro_started(boss_id: String)
signal intro_finished(boss_id: String, skipped: bool)
signal slow_mo_hook(time_scale: float)

const DURATION := 1.5
const SLASH_IN := 0.28
const HOLD_UNTIL := 1.18
const SLOW_MO_SCALE := 0.32

var reduced_motion := false
var dramatic_slow_mo := false
var skippable := true

var _card: Dictionary = {}
var _portrait: Texture2D
var _elapsed := 0.0
var _showing := false
var _skipped := false
var _slash := 0.0
var _pop := 0.0
var _fade := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(true)
	set_process_unhandled_input(true)
	_detect_reduced_motion()


func is_showing() -> bool:
	return _showing


func current_card() -> Dictionary:
	return _card.duplicate(true)


func slash_progress() -> float:
	return _slash


func elapsed() -> float:
	return _elapsed


func show_boss(boss_id: String, overrides: Dictionary = {}) -> void:
	_card = BossIntroCatalog.card_for(boss_id, overrides)
	_portrait = _load_portrait(str(_card.get("portrait", "")))
	_elapsed = 0.0
	_showing = true
	_skipped = false
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP if skippable else Control.MOUSE_FILTER_IGNORE
	_apply_pose()
	if dramatic_slow_mo:
		slow_mo_hook.emit(SLOW_MO_SCALE)
	intro_started.emit(str(_card.get("id", boss_id)))
	queue_redraw()


func skip() -> void:
	if not _showing or not skippable:
		return
	_skipped = true
	_finish()


func advance(delta: float) -> void:
	if not _showing:
		return
	_elapsed += maxf(delta, 0.0)
	_apply_pose()
	queue_redraw()
	if _elapsed >= DURATION:
		_finish()


func _process(delta: float) -> void:
	advance(delta)


func _gui_input(event: InputEvent) -> void:
	if not _showing or not skippable:
		return
	if event is InputEventMouseButton and event.pressed:
		skip()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not _showing or not skippable:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		skip()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_ESCAPE:
			skip()
			get_viewport().set_input_as_handled()


func _apply_pose() -> void:
	if reduced_motion:
		_slash = 1.0
		_pop = 1.0
		_fade = 1.0 if _elapsed < DURATION - 0.12 else clampf((DURATION - _elapsed) / 0.12, 0.0, 1.0)
		modulate.a = _fade
		return
	_slash = clampf(_elapsed / SLASH_IN, 0.0, 1.0)
	var pop_t := clampf((_elapsed - 0.10) / 0.22, 0.0, 1.0)
	_pop = _ease_out_back(pop_t)
	if _elapsed < HOLD_UNTIL:
		_fade = 1.0
	else:
		_fade = clampf((DURATION - _elapsed) / (DURATION - HOLD_UNTIL), 0.0, 1.0)
	modulate.a = _fade


func _finish() -> void:
	if not _showing:
		return
	_showing = false
	visible = false
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dramatic_slow_mo:
		slow_mo_hook.emit(1.0)
	intro_finished.emit(str(_card.get("id", "")), _skipped)


func _detect_reduced_motion() -> void:
	if OS.get_environment("HAUNTED_REDUCED_MOTION") == "1":
		reduced_motion = true
		return
	if ClassDB.class_exists("AccessibilityServer"):
		# Godot 4.5+ exposes reduce-motion when the host OS asks for it.
		if AccessibilityServer.has_method("is_reduce_motion_enabled"):
			reduced_motion = bool(AccessibilityServer.call("is_reduce_motion_enabled"))


func _load_portrait(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _draw() -> void:
	if not _showing or _card.is_empty():
		return
	var view := size
	if view.x < 32.0 or view.y < 32.0:
		view = Vector2(1920, 1080)
	var fill: Color = _card.get("fill", CinematicInk.PLUM)
	var deep: Color = _card.get("fill_deep", CinematicInk.NIGHT)
	var accent: Color = _card.get("accent", CinematicInk.CYAN)
	var hot: Color = _card.get("accent_hot", CinematicInk.BRASS)
	var paper: Color = _card.get("paper", CinematicInk.PAPER)
	var slash_col: Color = _card.get("slash", CinematicInk.MAGENTA)

	draw_rect(Rect2(Vector2.ZERO, view), Color(0.05, 0.03, 0.08, 0.55 * _fade), true)
	CinematicInk.halftone(self, Rect2(Vector2.ZERO, view), Color(fill.r, fill.g, fill.b, 0.18), 18.0, 2.6)

	var slide := 0.0 if reduced_motion else (1.0 - _ease_out_cubic(_slash)) * view.x * 0.55
	var panel := Rect2(Vector2(70.0 - slide, 150.0), Vector2(view.x - 140.0, view.y - 300.0))
	CinematicInk.slash_panel(self, panel, fill, 110.0, 12.0)
	var inner := panel.grow(-28.0)
	draw_rect(inner, deep, true)
	CinematicInk.halftone(self, inner, Color(accent.r, accent.g, accent.b, 0.22), 16.0, 2.2, _elapsed * 18.0)

	if not reduced_motion:
		var slash_x := lerpf(-80.0, view.x + 80.0, _ease_out_cubic(_slash))
		draw_line(Vector2(slash_x, 80.0), Vector2(slash_x - 220.0, view.y - 80.0), CinematicInk.INK, 18.0, true)
		draw_line(Vector2(slash_x, 80.0), Vector2(slash_x - 220.0, view.y - 80.0), slash_col, 8.0, true)
		CinematicInk.speed_lines(self, Vector2(panel.position.x + 40.0, view.y * 0.5), Vector2.RIGHT, 9, 180.0, Color(hot.r, hot.g, hot.b, 0.55))

	var portrait_c := Vector2(panel.position.x + 340.0, panel.position.y + panel.size.y * 0.54)
	var burst_r := 168.0 * (0.72 + 0.28 * _pop)
	CinematicInk.starburst(self, portrait_c, burst_r + 36.0, burst_r + 8.0, 12, hot, _elapsed * 0.4)
	draw_circle(portrait_c, burst_r, CinematicInk.INK)
	draw_circle(portrait_c, burst_r - 10.0, paper)
	CinematicInk.halftone(self, Rect2(portrait_c - Vector2(burst_r, burst_r), Vector2(burst_r, burst_r) * 2.0), Color(fill.r, fill.g, fill.b, 0.16), 12.0, 1.8)
	_draw_portrait(portrait_c, burst_r - 22.0)

	var title := str(_card.get("title", "HAUNTED BOSS"))
	var tagline := str(_card.get("tagline", ""))
	var kicker := str(_card.get("kicker", "HAUNTED BOSS"))
	var threat := str(_card.get("threat", "BOSS"))
	var badge := str(_card.get("badge", "YARD THREAT"))
	var title_size := 64 if title.length() < 20 else 52
	var plate_w := minf(view.x * 0.52, maxf(CinematicInk.text_width(title, title_size) + 80.0, 620.0))
	var plate_c := Vector2(panel.position.x + panel.size.x * 0.66, panel.position.y + 168.0)
	var tilt := 0.0 if reduced_motion else deg_to_rad(-7.0)
	CinematicInk.tilted_plate(self, plate_c, Vector2(plate_w, 118.0) * (0.86 + 0.14 * _pop), paper, tilt, 10.0)
	CinematicInk.outlined_text(
		self,
		title,
		plate_c + Vector2(-plate_w * 0.5, 18.0),
		title_size,
		deep,
		CinematicInk.INK,
		10,
		HORIZONTAL_ALIGNMENT_CENTER,
		plate_w
	)

	var kicker_c := plate_c + Vector2(0.0, -92.0)
	CinematicInk.tilted_plate(self, kicker_c, Vector2(minf(plate_w * 0.62, 420.0), 46.0), hot, tilt * 0.6, 7.0)
	CinematicInk.outlined_text(
		self,
		kicker,
		kicker_c + Vector2(-180.0, 10.0),
		22,
		CinematicInk.INK,
		paper,
		4,
		HORIZONTAL_ALIGNMENT_CENTER,
		360.0
	)

	CinematicInk.outlined_text(
		self,
		tagline,
		Vector2(panel.position.x + panel.size.x * 0.42, panel.position.y + 310.0),
		32,
		paper,
		CinematicInk.INK,
		8,
		HORIZONTAL_ALIGNMENT_CENTER,
		panel.size.x * 0.50
	)

	var badge_c := Vector2(panel.position.x + panel.size.x * 0.66, panel.position.y + panel.size.y - 150.0)
	CinematicInk.starburst(self, badge_c + Vector2(-210.0, 0.0), 78.0, 52.0, 10, slash_col, 0.2)
	CinematicInk.outlined_text(
		self,
		threat,
		badge_c + Vector2(-268.0, 10.0),
		26,
		CinematicInk.CREAM,
		CinematicInk.INK,
		7,
		HORIZONTAL_ALIGNMENT_CENTER,
		116.0
	)
	CinematicInk.tilted_plate(self, badge_c + Vector2(70.0, 0.0), Vector2(280.0, 64.0), accent, deg_to_rad(4.0) if not reduced_motion else 0.0, 8.0)
	CinematicInk.outlined_text(
		self,
		badge,
		badge_c + Vector2(-70.0, 12.0),
		26,
		CinematicInk.INK,
		paper,
		5,
		HORIZONTAL_ALIGNMENT_CENTER,
		280.0
	)

	if skippable:
		CinematicInk.outlined_text(
			self,
			"CLICK OR SPACE TO SKIP",
			Vector2(0.0, view.y - 78.0),
			20,
			CinematicInk.CREAM,
			CinematicInk.INK,
			6,
			HORIZONTAL_ALIGNMENT_CENTER,
			view.x
		)


func _draw_portrait(center: Vector2, radius: float) -> void:
	if _portrait != null:
		var tex_size := _portrait.get_size()
		if tex_size.x > 1.0 and tex_size.y > 1.0:
			var scale := minf((radius * 1.85) / tex_size.x, (radius * 1.95) / tex_size.y)
			var draw_size := tex_size * scale
			draw_texture_rect(_portrait, Rect2(center - draw_size * 0.5 + Vector2(0.0, 8.0), draw_size), false)
			return
	draw_circle(center, radius * 0.55, CinematicInk.INK)
	CinematicInk.outlined_text(self, "!", center + Vector2(-20.0, 18.0), 64, CinematicInk.BRASS, CinematicInk.INK, 8, HORIZONTAL_ALIGNMENT_CENTER, 40.0)


func _ease_out_cubic(t: float) -> float:
	var u := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u


func _ease_out_back(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)
