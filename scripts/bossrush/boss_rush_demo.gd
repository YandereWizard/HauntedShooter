extends Node

## Standalone host for the comic Boss Rush gauntlet. Does not touch the title
## screen, project autoloads, or the in-match HUD.

const ControllerScript := preload("res://scripts/bossrush/boss_rush_controller.gd")
const BoardScript := preload("res://scripts/bossrush/gauntlet_board.gd")

const QA_CAPTURE := "/opt/cursor/artifacts/comic_boss_rush_qa.png"

var controller: BossRushController
var board: Control
var auto_fire := true


func _ready() -> void:
	controller = ControllerScript.new()
	var layer := CanvasLayer.new()
	add_child(layer)
	board = BoardScript.new()
	layer.add_child(board)
	board.call("bind", controller)
	board.connect("start_requested", start_run)
	board.connect("perk_chosen", pick_perk)
	board.connect("fire_requested", _on_fire)
	board.connect("dash_requested", _on_dash)
	if OS.get_environment("BOSS_RUSH_QA_CAPTURE") == "1":
		call_deferred("_run_qa_capture")
	elif OS.get_environment("BOSS_RUSH_QA_SHOWCASE") == "1":
		present_qa_showcase()


func _process(delta: float) -> void:
	if controller == null:
		return
	if controller.phase == ControllerScript.Phase.FIGHTING:
		controller.tick(delta)
		if board != null:
			board.call("refresh")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			_on_dash()
		elif event.physical_keycode == KEY_ENTER:
			if controller.phase == ControllerScript.Phase.IDLE or controller.phase == ControllerScript.Phase.VICTORY or controller.phase == ControllerScript.Phase.DEFEAT:
				start_run()


func start_run() -> void:
	controller.begin_run(Time.get_ticks_msec() % 100000 + 1)
	board.call("refresh")


func pick_perk(perk_id: String) -> void:
	controller.pick_perk(perk_id)
	board.call("refresh")


func present_qa_showcase() -> void:
	controller.store_path = "user://boss_rush_qa_showcase.json"
	controller.seed_qa_records()
	controller.begin_run(11)
	## Stage 1: faster than PB, no-hit crown.
	controller.stage_elapsed = 13.42
	controller.elapsed = 13.42
	controller.complete_current_boss()
	controller.pick_perk(str(controller.draft_cards()[0].get("id", "fire_rate")))
	## Stage 2: slower than PB, took a hit.
	controller.note_player_hit(8.0)
	controller.stage_elapsed = 21.05
	controller.elapsed = 34.47
	controller.complete_current_boss()
	## Leave the run on the between-boss perk draft so the ladder and cards share the frame.
	if board != null:
		board.call("refresh")


func _on_fire() -> void:
	if controller.phase == ControllerScript.Phase.FIGHTING:
		controller.fire_once()
		board.call("refresh")


func _on_dash() -> void:
	controller.try_dash()
	board.call("refresh")


func _run_qa_capture() -> void:
	present_qa_showcase()
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	for _i in 16:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("Boss Rush QA viewport image missing")
		get_tree().quit(1)
		return
	image.save_png(QA_CAPTURE)
	print("saved ", QA_CAPTURE)
	get_tree().quit(0)
