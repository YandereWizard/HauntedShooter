extends Control
class_name BossFreezeFrame

## Punchy 1.2s comic-book slow-mo freeze-frame after a wave boss falls.
## Diagonal ink speedlines, a halftone vignette, and a bold impact burst.
## Timing uses wall-clock seconds so a slow-mo scale cannot stretch the beat.

signal freeze_started(caption: String)
signal freeze_finished(caption: String)
signal slow_mo_hook(time_scale: float)

const Ink := preload("res://scripts/comic_killcam/killcam_ink.gd")

const DURATION := 1.2
const SLOW_MO_SCALE := 0.18
const POP_IN := 0.18
const HOLD_UNTIL := 0.92
const CAPTION_KO := "K.O.!! ISSUE COMPLETE!"
const CAPTION_BANISHED := "BANISHED!"

var apply_time_scale := true
var reduced_motion := false
var manual_clock := false

var _caption := CAPTION_KO
var _boss_id := ""
var _elapsed := 0.0
var _showing := false
var _pop := 0.0
var _fade := 1.0
var _prior_scale := 1.0
var _started_msec := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ink.fill_rect(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(true)
	_detect_reduced_motion()


func is_showing() -> bool:
	return _showing


func elapsed() -> float:
	return _elapsed


func caption() -> String:
	return _caption


func boss_id() -> String:
	return _boss_id


static func caption_for(boss_id: String) -> String:
	if boss_id == "choirless_bishop":
		return CAPTION_BANISHED
	return CAPTION_KO


func play(boss_id: String = "grave_colossus", caption_override: String = "") -> void:
	_boss_id = boss_id
	_caption = caption_override if caption_override != "" else caption_for(boss_id)
	_elapsed = 0.0
	_showing = true
	_started_msec = Time.get_ticks_msec()
	visible = true
	_apply_pose()
	if apply_time_scale:
		_prior_scale = Engine.time_scale
		Engine.time_scale = SLOW_MO_SCALE
		slow_mo_hook.emit(SLOW_MO_SCALE)
	freeze_started.emit(_caption)
	queue_redraw()


func play_for_boss(boss_id: String) -> void:
	play(boss_id)


func advance(delta: float) -> void:
	if not _showing:
		return
	_elapsed += maxf(delta, 0.0)
	_apply_pose()
	queue_redraw()
	if _elapsed >= DURATION:
		teardown()


func teardown() -> void:
	if not _showing:
		_restore_time_scale()
		visible = false
		return
	_showing = false
	visible = false
	modulate.a = 1.0
	_restore_time_scale()
	freeze_finished.emit(_caption)


func _process(_delta: float) -> void:
	if not _showing or manual_clock:
		return
	var wall := float(Time.get_ticks_msec() - _started_msec) / 1000.0
	_elapsed = wall
	_apply_pose()
	queue_redraw()
	if _elapsed >= DURATION:
		teardown()


func _apply_pose() -> void:
	if reduced_motion:
		_pop = 1.0
		_fade = 1.0 if _elapsed < DURATION - 0.10 else clampf((DURATION - _elapsed) / 0.10, 0.0, 1.0)
		modulate.a = _fade
		return
	var pop_t := clampf(_elapsed / POP_IN, 0.0, 1.0)
	_pop = _ease_out_back(pop_t)
	if _elapsed < HOLD_UNTIL:
		_fade = 1.0
	else:
		_fade = clampf((DURATION - _elapsed) / (DURATION - HOLD_UNTIL), 0.0, 1.0)
	modulate.a = _fade


func _restore_time_scale() -> void:
	if not apply_time_scale:
		return
	Engine.time_scale = _prior_scale if _prior_scale > 0.0 else 1.0
	slow_mo_hook.emit(Engine.time_scale)


func _detect_reduced_motion() -> void:
	if OS.get_environment("HAUNTED_REDUCED_MOTION") == "1":
		reduced_motion = true
		return
	if ClassDB.class_exists("AccessibilityServer"):
		if AccessibilityServer.has_method("is_reduce_motion_enabled"):
			reduced_motion = bool(AccessibilityServer.call("is_reduce_motion_enabled"))


func _draw() -> void:
	if not _showing:
		return
	var view := size
	if view.x < 32.0 or view.y < 32.0:
		view = Vector2(1920, 1080)

	draw_rect(Rect2(Vector2.ZERO, view), Color(0.07, 0.04, 0.10, 0.48 * _fade), true)
	Ink.halftone(self, Rect2(Vector2.ZERO, view), Color(1.0, 0.86, 0.42, 0.10 * _fade), 20.0, 2.2, _elapsed * 14.0)
	if not reduced_motion:
		Ink.diagonal_speedlines(self, view, Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.82 * _fade), 26, _elapsed)
		Ink.diagonal_speedlines(self, view, Color(1.0, 0.94, 0.72, 0.55 * _fade), 14, _elapsed + 0.35)
	Ink.halftone_vignette(self, view, Color(Ink.INK.r, Ink.INK.g, Ink.INK.b, 0.92), _fade)

	var center := view * 0.5
	var burst_outer := 280.0 * (0.78 + 0.22 * _pop)
	var burst_inner := 196.0 * (0.78 + 0.22 * _pop)
	Ink.starburst(self, center, burst_outer + 28.0, burst_inner + 18.0, 14, Ink.HOT, _elapsed * 0.55)
	Ink.starburst(self, center, burst_outer, burst_inner, 14, Ink.BRASS, -_elapsed * 0.35)
	draw_circle(center, burst_inner - 10.0, Ink.INK)
	draw_circle(center, burst_inner - 22.0, Ink.CREAM)
	Ink.halftone(self, Rect2(center - Vector2(burst_inner, burst_inner), Vector2(burst_inner, burst_inner) * 2.0), Color(Ink.HOT.r, Ink.HOT.g, Ink.HOT.b, 0.18), 12.0, 1.8)

	var shout_w := burst_inner * 1.55
	if _caption == CAPTION_KO:
		Ink.outlined_text(
			self,
			"K.O.!!",
			Vector2(center.x - shout_w * 0.5, center.y - 8.0),
			52,
			Ink.HOT,
			Ink.INK,
			12,
			HORIZONTAL_ALIGNMENT_CENTER,
			shout_w
		)
		Ink.outlined_text(
			self,
			"ISSUE COMPLETE!",
			Vector2(center.x - shout_w * 0.5, center.y + 48.0),
			28,
			Ink.HOT,
			Ink.INK,
			8,
			HORIZONTAL_ALIGNMENT_CENTER,
			shout_w
		)
	else:
		Ink.outlined_text(
			self,
			_caption,
			Vector2(center.x - shout_w * 0.5, center.y + 18.0),
			48,
			Ink.HOT,
			Ink.INK,
			12,
			HORIZONTAL_ALIGNMENT_CENTER,
			shout_w
		)
	var kicker := "WAVE BOSS DOWN"
	if _boss_id == "choirless_bishop":
		kicker = "THE CHOIR FALLS SILENT"
	elif _boss_id == "grave_colossus":
		kicker = "GRAVE COLOSSUS FELLED"
	Ink.outlined_text(
		self,
		kicker,
		Vector2(0.0, center.y + burst_outer + 56.0),
		28,
		Ink.CREAM,
		Ink.INK,
		8,
		HORIZONTAL_ALIGNMENT_CENTER,
		view.x
	)


func _ease_out_back(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)
