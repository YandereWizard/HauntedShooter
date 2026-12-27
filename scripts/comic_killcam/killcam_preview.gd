extends Control

## Playable preview for the boss freeze-frame and Issue stats card.
##   godot --path . --resolution 1920x1080 res://scenes/comic_killcam/killcam_preview.tscn
## Capture stills:
##   HAUNTED_KILLCAM_CAPTURE=1 godot --path . --resolution 1920x1080 res://scenes/comic_killcam/killcam_preview.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const Ink := preload("res://scripts/comic_killcam/killcam_ink.gd")
const FreezeScript := preload("res://scripts/comic_killcam/boss_freeze_frame.gd")
const CardScript := preload("res://scripts/comic_killcam/issue_stats_card.gd")
const LedgerScript := preload("res://scripts/comic_killcam/issue_ledger.gd")
const DirectorScript := preload("res://scripts/comic_killcam/killcam_director.gd")

var freeze: BossFreezeFrame
var card: IssueStatsCard
var director: KillcamDirector
var ledger: IssueLedger
var _hint: Label
var _status: Label
var _yard_time := 0.0
var _capture := false
var _db: ContentDB


func _ready() -> void:
	Ink.fill_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_capture = OS.get_environment("HAUNTED_KILLCAM_CAPTURE") == "1"
	_db = ContentDB.load_default()
	ledger = LedgerScript.new()
	_build()
	if _capture:
		await _run_capture()
	else:
		_status.text = "1 Colossus K.O.   2 Bishop BANISHED   3 S+ Issue card   4 C Issue card   Space skip freeze"


func _process(delta: float) -> void:
	_yard_time += delta
	queue_redraw()
	if freeze != null and freeze.is_showing():
		_status.text = "%s   %.2fs" % [freeze.caption(), freeze.elapsed()]
	elif card != null and card.visible:
		_status.text = "Issue Rank %s" % card.grade_text()


func _unhandled_input(event: InputEvent) -> void:
	if _capture:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1:
			_play_freeze("grave_colossus")
		KEY_2:
			_play_freeze("choirless_bishop")
		KEY_3:
			_show_card(true)
		KEY_4:
			_show_card(false)
		KEY_SPACE:
			if freeze.is_showing():
				freeze.teardown()


func _build() -> void:
	director = DirectorScript.new()
	director.name = "KillcamDirector"
	director.auto_show_issue = false
	add_child(director)
	freeze = FreezeScript.new()
	freeze.name = "BossFreezeFrame"
	add_child(freeze)
	card = CardScript.new()
	card.name = "IssueStatsCard"
	add_child(card)
	_hint = Ink.ink_label("Comic Killcam Preview", 22, Ink.CREAM, 6)
	_hint.position = Vector2(36, 1000)
	_hint.visible = not _capture
	add_child(_hint)
	_status = Ink.ink_label("", 20, Ink.BRASS, 6)
	_status.position = Vector2(36, 1032)
	_status.size = Vector2(1800, 36)
	_status.visible = not _capture
	add_child(_status)
	freeze.freeze_finished.connect(func(_caption: String) -> void:
		_hint.text = "Freeze-frame torn down. Hill resumes."
	)
	card.play_again_pressed.connect(func() -> void:
		card.close()
		_hint.text = "Play Again"
	)
	card.main_menu_pressed.connect(func() -> void:
		card.close()
		_hint.text = "Main Menu"
	)


func _play_freeze(boss_id: String) -> void:
	if card.visible:
		card.close()
	freeze.manual_clock = false
	freeze.play_for_boss(boss_id)


func _show_card(s_plus: bool) -> void:
	if freeze.is_showing():
		freeze.teardown()
	var summary: Dictionary
	if s_plus:
		summary = ledger.seed_s_plus(_db)
	else:
		ledger.begin_run()
		ledger.record_shot("smg", 40)
		ledger.record_hit("smg", 14)
		ledger.record_damage(220.0, "smg")
		for _i in 11:
			ledger.record_kill("smg")
		ledger.record_souls(18)
		ledger.record_wave(6)
		summary = ledger.finish_run(false, _db)
	card.show_issue(summary, _db)


func _draw() -> void:
	var view := size
	if view.x < 32.0:
		view = Vector2(1920, 1080)
	draw_rect(Rect2(Vector2.ZERO, view), Color("2A1848"), true)
	draw_rect(Rect2(Vector2(0, 0), Vector2(view.x, 420)), Color("3A2460"), true)
	Ink.halftone(self, Rect2(Vector2.ZERO, view), Color(1, 0.85, 0.45, 0.08), 22.0, 2.0)
	var moon := Vector2(view.x - 260.0, 180.0 + sin(_yard_time * 0.6) * 6.0)
	draw_circle(moon, 78.0, Ink.INK)
	draw_circle(moon, 70.0, Ink.BRASS)
	var hill := PackedVector2Array([
		Vector2(0, 620),
		Vector2(view.x * 0.28, 540),
		Vector2(view.x * 0.62, 600),
		Vector2(view.x, 520),
		Vector2(view.x, view.y),
		Vector2(0, view.y),
	])
	draw_colored_polygon(hill, Color("3E8A3A"))
	draw_polyline(hill, Ink.INK, 8.0, true)
	_draw_house(Vector2(view.x * 0.5, 560.0))
	if not _capture:
		Ink.outlined_text(self, "HAUNTEDSHOOTER  ·  COMIC KILLCAM PREVIEW", Vector2(0, 48), 28, Ink.CREAM, Ink.INK, 8, HORIZONTAL_ALIGNMENT_CENTER, view.x)


func _draw_house(origin: Vector2) -> void:
	var body := Rect2(origin + Vector2(-150, -40), Vector2(300, 180))
	draw_rect(body.grow(8), Ink.INK, true)
	draw_rect(body, Color("C9A06A"), true)
	var roof := PackedVector2Array([
		origin + Vector2(-176, -36),
		origin + Vector2(0, -150),
		origin + Vector2(176, -36),
	])
	draw_colored_polygon(roof, Color("8E241C"))
	draw_polyline(roof + PackedVector2Array([roof[0]]), Ink.INK, 8.0, true)
	for i in 3:
		var win := Rect2(origin + Vector2(-110 + i * 80, 10), Vector2(44, 52))
		draw_rect(win.grow(4), Ink.INK, true)
		draw_rect(win, Ink.BRASS, true)
	var door := Rect2(origin + Vector2(-28, 70), Vector2(56, 70))
	draw_rect(door.grow(4), Ink.INK, true)
	draw_rect(door, Ink.PLUM, true)


func _run_capture() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _settle()
	freeze.manual_clock = true
	freeze.apply_time_scale = false
	freeze.play_for_boss("grave_colossus")
	freeze.advance(0.36)
	await _shot("comic_killcam_freeze_ko_qa")
	freeze.teardown()
	freeze.play_for_boss("choirless_bishop")
	freeze.advance(0.36)
	await _shot("comic_killcam_freeze_banished_qa")
	freeze.teardown()
	_show_card(true)
	await _settle()
	await _shot("comic_killcam_issue_s_plus_qa")
	print("COMIC_KILLCAM_CAPTURE_DONE")
	get_tree().quit(0)


func _settle() -> void:
	for _i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _shot(shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("viewport image missing for %s" % shot_name)
		return
	var path := "%s/%s.png" % [ARTIFACTS, shot_name]
	image.save_png(path)
	print("SHOT ", path)
