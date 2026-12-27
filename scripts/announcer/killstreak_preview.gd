extends Control

## Interactive host for the killstreak announcer. Does not touch the title
## screen, HUD, or project autoloads.
##   1-8 medals, Space rapid kill, X take hit, R reduced motion, G gallery.

const Ink := preload("res://scripts/announcer/announcer_ink.gd")
const TrackerScript := preload("res://scripts/announcer/killstreak_tracker.gd")
const OverlayScene := preload("res://scenes/announcer/killstreak_overlay.tscn")

const ARTIFACTS := "/opt/cursor/artifacts"

var tracker: KillstreakTracker
var overlay: KillstreakOverlay
var hp_ratio := 1.0
var _status: Label
var _help: Label
var _hp_label: Label
var _motion_label: Label
var _backdrop: Control
var _capture := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tracker = TrackerScript.new()
	_build()
	overlay.bind_tracker(tracker)
	_refresh_status()
	_capture = "--capture-qa" in OS.get_cmdline_user_args()
	if _capture:
		call_deferred("_run_capture")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	match key.keycode:
		KEY_1, KEY_KP_1:
			_force_medal("double_tap")
		KEY_2, KEY_KP_2:
			_force_medal("triple_spook")
		KEY_3, KEY_KP_3:
			_force_medal("crypt_sweep")
		KEY_4, KEY_KP_4:
			_force_medal("bone_collector")
		KEY_5, KEY_KP_5:
			_force_medal("graveyard_shift")
		KEY_6, KEY_KP_6:
			_force_medal("undead_legend")
		KEY_7, KEY_KP_7:
			_force_medal("boss_buster")
		KEY_8, KEY_KP_8:
			_force_medal("close_shave")
		KEY_SPACE:
			_rapid_kill()
		KEY_X:
			_take_hit()
		KEY_R:
			_toggle_motion()
		KEY_G:
			_toggle_gallery()
		KEY_H:
			hp_ratio = 0.12 if hp_ratio >= 0.20 else 1.0
			_refresh_status()
		KEY_B:
			tracker.record_kill(true, hp_ratio)
			_refresh_status()
		_:
			return
	get_viewport().set_input_as_handled()


func trigger_medal_hotkey(index: int) -> void:
	var ids := TrackerScript.medal_ids()
	if index < 1 or index > ids.size():
		return
	_force_medal(ids[index - 1])


func rapid_kill() -> void:
	_rapid_kill()


func take_hit() -> void:
	_take_hit()


func toggle_reduced_motion() -> void:
	_toggle_motion()


func _build() -> void:
	_backdrop = Control.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.draw.connect(_draw_backdrop)
	add_child(_backdrop)

	overlay = OverlayScene.instantiate()
	overlay.name = "KillstreakOverlay"
	add_child(overlay)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 6, 16))
	panel.position = Vector2(28, 28)
	panel.custom_minimum_size = Vector2(340, 168)
	add_child(panel)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	box.add_child(Ink.shout_label("KILLSTREAK PREVIEW", 26, Ink.INK))
	_status = Ink.ink_label("", 18, Ink.INK)
	box.add_child(_status)
	_hp_label = Ink.ink_label("", 18, Ink.CHERRY)
	box.add_child(_hp_label)
	_motion_label = Ink.ink_label("Motion: punchy", 16, Ink.MUTED)
	box.add_child(_motion_label)

	_help = Ink.ink_label("1-8 medals   Space kill   X hit   R reduced motion   G gallery   H low HP   B boss", 16, Ink.CREAM, 6)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_help)

	var buttons := HBoxContainer.new()
	buttons.position = Vector2(28, 214)
	buttons.add_theme_constant_override("separation", 10)
	add_child(buttons)
	buttons.add_child(Ink.ink_button("KILL", _rapid_kill, Ink.PUMPKIN, 120, 42))
	buttons.add_child(Ink.ink_button("HIT", _take_hit, Ink.CHERRY, 120, 42))
	buttons.add_child(Ink.ink_button("MOTION", _toggle_motion, Ink.TEAL, 140, 42))
	buttons.add_child(Ink.ink_button("GALLERY", _toggle_gallery, Ink.GOLD, 150, 42))

	resized.connect(_layout_help)
	_layout_help()


func _layout_help() -> void:
	if _help != null:
		_help.position = Vector2(24, size.y - 42)
		_help.size = Vector2(size.x - 48, 28)
	if _backdrop != null:
		_backdrop.queue_redraw()


func _process(_delta: float) -> void:
	_refresh_status()


func _rapid_kill() -> void:
	overlay.hide_gallery()
	tracker.record_kill(false, hp_ratio)
	_refresh_status()


func _take_hit() -> void:
	hp_ratio = maxf(hp_ratio - 0.18, 0.08)
	tracker.record_hit()
	_refresh_status()


func _force_medal(medal_id: String) -> void:
	overlay.hide_gallery()
	tracker.force_medal(medal_id)
	_refresh_status()


func _toggle_motion() -> void:
	overlay.set_reduced_motion(not overlay.reduced_motion)
	_motion_label.text = "Motion: reduced" if overlay.reduced_motion else "Motion: punchy"
	_refresh_status()


func _toggle_gallery() -> void:
	if overlay.is_gallery_visible():
		overlay.hide_gallery()
	else:
		overlay.show_gallery()


func _refresh_status() -> void:
	if _status == null or tracker == null:
		return
	_status.text = "Combo %d   Streak %d   %.1fx" % [tracker.combo_count, tracker.streak_count, tracker.get_multiplier()]
	_hp_label.text = "HP %d%%" % int(round(hp_ratio * 100.0))
	if _backdrop != null:
		_backdrop.queue_redraw()


func _draw_backdrop() -> void:
	var canvas := _backdrop
	var rect := Rect2(Vector2.ZERO, size)
	canvas.draw_rect(rect, Color("3A2A62"), true)
	canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, size.y * 0.58)), Color("4B3480"), true)
	canvas.draw_circle(Vector2(size.x * 0.78, 128.0), 92.0, Ink.INK)
	canvas.draw_circle(Vector2(size.x * 0.78, 128.0), 84.0, Ink.MOON)
	canvas.draw_circle(Vector2(size.x * 0.81, 116.0), 62.0, Color("FFE9A8"))
	Ink.draw_halftone(canvas, Rect2(Vector2(0, 0), Vector2(size.x, size.y * 0.58)), Color(Ink.CREAM, 0.10), 16.0, 2.0)
	canvas.draw_rect(Rect2(Vector2(0, size.y * 0.62), Vector2(size.x, size.y * 0.38)), Color("3E6A38"), true)
	canvas.draw_rect(Rect2(Vector2(0, size.y * 0.62), Vector2(size.x, 10)), Ink.INK, true)
	_tomb(canvas, Vector2(size.x * 0.16, size.y * 0.70), 78, 100)
	_tomb(canvas, Vector2(size.x * 0.29, size.y * 0.74), 58, 76)
	_tomb(canvas, Vector2(size.x * 0.58, size.y * 0.72), 70, 90)
	_tomb(canvas, Vector2(size.x * 0.84, size.y * 0.76), 52, 68)
	_pumpkin(canvas, Vector2(size.x * 0.46, size.y * 0.80), 28.0)
	_pumpkin(canvas, Vector2(size.x * 0.72, size.y * 0.84), 22.0)
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Ink.INK, false, 10.0)


func _pumpkin(canvas: CanvasItem, at: Vector2, radius: float) -> void:
	canvas.draw_circle(at, radius + 4.0, Ink.INK)
	canvas.draw_circle(at, radius, Ink.PUMPKIN)
	canvas.draw_circle(at + Vector2(-radius * 0.28, -radius * 0.12), radius * 0.18, Ink.INK)
	canvas.draw_circle(at + Vector2(radius * 0.28, -radius * 0.12), radius * 0.18, Ink.INK)
	canvas.draw_rect(Rect2(at + Vector2(-4, -radius - 10), Vector2(8, 12)), Ink.MOSS, true)


func _tomb(canvas: CanvasItem, at: Vector2, w: float, h: float) -> void:
	var body := Rect2(at, Vector2(w, h))
	canvas.draw_rect(body.grow(4.0), Ink.INK, true)
	canvas.draw_rect(body, Color("8A8174"), true)
	canvas.draw_circle(at + Vector2(w * 0.5, 0.0), w * 0.5, Ink.INK)
	canvas.draw_circle(at + Vector2(w * 0.5, 0.0), w * 0.5 - 4.0, Color("8A8174"))
	canvas.draw_rect(Rect2(at + Vector2(w * 0.28, h * 0.28), Vector2(w * 0.44, 8)), Ink.INK, true)


func _run_capture() -> void:
	get_window().size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	await _settle(8)
	overlay.hide_gallery()
	overlay.clear_queue()
	for _i in 5:
		tracker.record_kill()
	overlay.clear_queue()
	overlay.present_medal("crypt_sweep")
	overlay._badge.skip_to_hold()
	await _settle(4)
	overlay._badge.skip_to_hold()
	tracker.combo_time_left = tracker.combo_window
	overlay._on_combo(tracker.combo_count, tracker.get_multiplier(), tracker.combo_time_ratio())
	await _save("killstreak_medal_popup_qa")
	overlay.show_gallery()
	await _settle(8)
	await _save("killstreak_medal_gallery_qa")
	print("KILLSTREAK CAPTURE DONE")
	get_tree().quit(0)


func _settle(frames: int) -> void:
	for _i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("viewport image missing for %s" % name)
		return
	if image.get_width() != 1280 or image.get_height() != 720:
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var path := ARTIFACTS.path_join("%s.png" % name)
	image.save_png(path)
	print("saved ", path, " ", image.get_width(), "x", image.get_height())
