extends Control

## Playable preview for boss intro splash cards and wave milestone banners.
##   godot --path . --resolution 1920x1080 res://scenes/cinematics/boss_intro_preview.tscn
## Capture stills:
##   HAUNTED_CINEMATIC_CAPTURE=1 godot --path . --resolution 1920x1080 res://scenes/cinematics/boss_intro_preview.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const OverlayScript := preload("res://scripts/cinematics/boss_intro_card_overlay.gd")
const BannerScript := preload("res://scripts/cinematics/wave_milestone_banner.gd")

var overlay: BossIntroCardOverlay
var banner: WaveMilestoneBanner
var _hint: Label
var _status: Label
var _reduced := false
var _slow_mo := false
var _yard_time := 0.0
var _capture := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_capture = OS.get_environment("HAUNTED_CINEMATIC_CAPTURE") == "1"
	_build()
	if _capture:
		await _run_capture()
	else:
		_status.text = "1 Bishop   2 Rindwalker   3 Colossus   4 Generic   5-8 Wave banners   R Reduced motion   M Slow-mo   Space Skip"


func _process(delta: float) -> void:
	_yard_time += delta
	queue_redraw()
	if overlay != null and overlay.dramatic_slow_mo and overlay.is_showing():
		_status.text = "Slow-mo hook  x%.2f   %s" % [BossIntroCardOverlay.SLOW_MO_SCALE, _card_line()]
	elif overlay != null and overlay.is_showing():
		_status.text = _card_line()
	elif banner != null and banner.is_showing():
		_status.text = str(banner.current_card().get("title", ""))


func _unhandled_input(event: InputEvent) -> void:
	if _capture:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1:
			_play_boss("choirless_bishop")
		KEY_2:
			_play_boss("rindwalker")
		KEY_3:
			_play_boss("grave_colossus")
		KEY_4:
			_play_boss("generic", {"title": "HAUNTED BOSS", "tagline": "Custom tagline: the porch light just died."})
		KEY_5:
			_play_wave(1, false)
		KEY_6:
			_play_wave(5, false)
		KEY_7:
			banner.show_milestone("blood_moon")
		KEY_8:
			_play_wave(30, false)
		KEY_R:
			_reduced = not _reduced
			overlay.reduced_motion = _reduced
			banner.reduced_motion = _reduced
			_hint.text = "Reduced motion: %s" % ("ON" if _reduced else "OFF")
		KEY_M:
			_slow_mo = not _slow_mo
			overlay.dramatic_slow_mo = _slow_mo
			_hint.text = "Slow-mo hook: %s" % ("ON" if _slow_mo else "OFF")
		KEY_SPACE:
			if overlay.is_showing():
				overlay.skip()
			elif banner.is_showing():
				banner.skip()


func _build() -> void:
	overlay = OverlayScript.new()
	overlay.name = "BossIntroCardOverlay"
	add_child(overlay)
	banner = BannerScript.new()
	banner.name = "WaveMilestoneBanner"
	add_child(banner)
	_hint = Label.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.position = Vector2(36, 1000)
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", Color("F8EBC8"))
	_hint.add_theme_color_override("font_outline_color", Color("120E18"))
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.text = "Reduced motion: OFF"
	add_child(_hint)
	_status = Label.new()
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.position = Vector2(36, 1032)
	_status.size = Vector2(1800, 36)
	_status.add_theme_font_size_override("font_size", 20)
	_status.add_theme_color_override("font_color", Color("F0C975"))
	_status.add_theme_color_override("font_outline_color", Color("120E18"))
	_status.add_theme_constant_override("outline_size", 6)
	add_child(_status)
	overlay.slow_mo_hook.connect(_on_slow_mo)


func _play_boss(boss_id: String, overrides: Dictionary = {}) -> void:
	if banner.is_showing():
		banner.skip()
	overlay.reduced_motion = _reduced
	overlay.dramatic_slow_mo = _slow_mo
	overlay.show_boss(boss_id, overrides)


func _play_wave(wave: int, blood_moon: bool) -> void:
	if overlay.is_showing():
		overlay.skip()
	banner.reduced_motion = _reduced
	banner.show_for_wave(wave, blood_moon, 30)


func _on_slow_mo(time_scale: float) -> void:
	_hint.text = "Slow-mo hook emitted  x%.2f" % time_scale


func _card_line() -> String:
	var card := overlay.current_card()
	return "%s  ·  %s" % [str(card.get("title", "")), str(card.get("tagline", ""))]


func _draw() -> void:
	var view := size
	if view.x < 32.0:
		view = Vector2(1920, 1080)
	draw_rect(Rect2(Vector2.ZERO, view), Color("2A1848"), true)
	draw_rect(Rect2(Vector2(0, 0), Vector2(view.x, 420)), Color("3A2460"), true)
	CinematicInk.halftone(self, Rect2(Vector2.ZERO, view), Color(1, 0.85, 0.45, 0.08), 22.0, 2.0)
	var moon := Vector2(view.x - 260.0, 180.0 + sin(_yard_time * 0.6) * 6.0)
	draw_circle(moon, 78.0, Color("120E18"))
	draw_circle(moon, 70.0, Color("F0C975"))
	draw_circle(moon + Vector2(-18, -10), 16.0, Color("E8C56A"))
	draw_circle(moon + Vector2(22, 14), 10.0, Color("E0B85A"))
	var hill := PackedVector2Array([
		Vector2(0, 620),
		Vector2(view.x * 0.28, 540),
		Vector2(view.x * 0.62, 600),
		Vector2(view.x, 520),
		Vector2(view.x, view.y),
		Vector2(0, view.y),
	])
	draw_colored_polygon(hill, Color("3E8A3A"))
	draw_polyline(hill, Color("120E18"), 8.0, true)
	_draw_house(Vector2(view.x * 0.5, 560.0))
	_draw_tomb(Vector2(220, 820))
	_draw_tomb(Vector2(1680, 860))
	CinematicInk.outlined_text(self, "HAUNTEDSHOOTER  ·  BOSS INTRO PREVIEW", Vector2(0, 48), 28, Color("F8EBC8"), Color("120E18"), 8, HORIZONTAL_ALIGNMENT_CENTER, view.x)


func _draw_house(origin: Vector2) -> void:
	var body := Rect2(origin + Vector2(-150, -40), Vector2(300, 180))
	draw_rect(body.grow(8), Color("120E18"), true)
	draw_rect(body, Color("C9A06A"), true)
	var roof := PackedVector2Array([
		origin + Vector2(-176, -36),
		origin + Vector2(0, -150),
		origin + Vector2(176, -36),
	])
	draw_colored_polygon(roof, Color("8E241C"))
	draw_polyline(roof + PackedVector2Array([roof[0]]), Color("120E18"), 8.0, true)
	for i in 3:
		var win := Rect2(origin + Vector2(-110 + i * 80, 10), Vector2(44, 52))
		draw_rect(win.grow(4), Color("120E18"), true)
		draw_rect(win, Color("F0C975"), true)
	var door := Rect2(origin + Vector2(-28, 70), Vector2(56, 70))
	draw_rect(door.grow(4), Color("120E18"), true)
	draw_rect(door, Color("5A2A8C"), true)


func _draw_tomb(origin: Vector2) -> void:
	var stone := Rect2(origin, Vector2(54, 78))
	draw_rect(stone.grow(5), Color("120E18"), true)
	draw_rect(stone, Color("C8C0B0"), true)
	draw_circle(origin + Vector2(27, 0), 27.0, Color("120E18"))
	draw_circle(origin + Vector2(27, 0), 22.0, Color("C8C0B0"))


func _run_capture() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _settle()
	overlay.reduced_motion = false
	overlay.show_boss("choirless_bishop")
	overlay.advance(0.62)
	await _shot("boss_intro_choirless_bishop")
	overlay.skip()
	overlay.show_boss("rindwalker")
	overlay.advance(0.62)
	await _shot("boss_intro_rindwalker")
	overlay.skip()
	overlay.show_boss("grave_colossus")
	overlay.advance(0.62)
	await _shot("boss_intro_generic_colossus")
	overlay.skip()
	banner.show_for_wave(1)
	banner.advance(0.50)
	await _shot("wave_banner_wave1")
	banner.skip()
	banner.show_for_wave(5)
	banner.advance(0.50)
	await _shot("wave_banner_wave5")
	banner.skip()
	banner.show_milestone("blood_moon")
	banner.advance(0.50)
	await _shot("wave_banner_blood_moon")
	banner.skip()
	banner.show_for_wave(30)
	banner.advance(0.50)
	await _shot("wave_banner_final")
	print("BOSS_INTRO_CAPTURE_DONE")
	get_tree().quit(0)


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _shot(name: String) -> void:
	await _settle()
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("viewport image missing for %s" % name)
		return
	var path := "%s/%s.png" % [ARTIFACTS, name]
	image.save_png(path)
	print("SHOT ", path)
