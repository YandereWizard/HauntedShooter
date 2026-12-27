extends Control

## Playable preview for the comic intro strip and lore Codex.
##   godot --path . --resolution 1920x1080 res://scenes/comic_codex/comic_codex_demo.tscn

const IntroScene := preload("res://scenes/comic_codex/comic_intro_strip.tscn")
const CodexScene := preload("res://scenes/comic_codex/lore_codex_page.tscn")
const ProgressScript := preload("res://scripts/comic_codex/lore_progress.gd")

var _progress: LoreProgress
var _intro: Control
var _codex: Control
var _hint: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	ProgressScript.store_path = "user://comic_lore_codex_demo.json"
	_progress = ProgressScript.new()
	_progress.load_from_disk()
	if _progress.total_kills() <= 0:
		_progress.seed_demo()
		_progress.save_to_disk()

	var backdrop := ColorRect.new()
	backdrop.color = Color("1B1430")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_hint = Label.new()
	_hint.text = "Intro plays first. After Skip or the last panel, the Field Guide opens.  C reopens the Codex.  I replays the intro."
	_hint.position = Vector2(36, 16)
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_color", Color("FFF4D6"))
	add_child(_hint)

	_codex = CodexScene.instantiate()
	add_child(_codex)
	_codex.connect("closed", _on_codex_closed)

	_intro = IntroScene.instantiate()
	add_child(_intro)
	_intro.connect("finished", _on_intro_finished)
	_intro.call("start")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_C:
		_open_codex()
	elif event.keycode == KEY_I:
		_replay_intro()


func _on_intro_finished(_skipped: bool) -> void:
	_progress.mark_intro_seen()
	_progress.save_to_disk()
	_open_codex()


func _on_codex_closed() -> void:
	_hint.text = "Field Guide closed.  C reopens the Codex.  I replays the intro."


func _open_codex() -> void:
	if _intro != null:
		_intro.visible = false
	_codex.call("open", _progress)


func _replay_intro() -> void:
	if _codex != null:
		_codex.visible = false
	_intro.call("start")
