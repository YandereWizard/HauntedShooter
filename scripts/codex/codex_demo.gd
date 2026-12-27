extends Node

## Standalone host for the Field Guide and Post-Run card. Does not touch
## the title screen or the in-match HUD.

const TrackerScript := preload("res://scripts/codex/run_stats_tracker.gd")
const BestiaryScene := preload("res://scenes/codex/comic_bestiary_panel.tscn")
const SummaryScene := preload("res://scenes/codex/post_run_summary_card.tscn")

var _db: ContentDB
var _tracker: RunStatsTracker
var _bestiary: Control
var _summary: Control


func _ready() -> void:
	_db = ContentDB.load_default()
	_tracker = TrackerScript.new()
	_tracker.seed_demo()
	var night := _tracker.finish_run(true)
	var layer := CanvasLayer.new()
	add_child(layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color("1B2430")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(backdrop)
	_bestiary = BestiaryScene.instantiate()
	layer.add_child(_bestiary)
	_summary = SummaryScene.instantiate()
	layer.add_child(_summary)
	_summary.connect("bestiary_requested", _open_bestiary)
	_summary.connect("closed", _open_bestiary)
	_bestiary.connect("closed", _open_summary.bind(night))
	_summary.call("show_summary", night, _db)


func _open_bestiary() -> void:
	_summary.visible = false
	_bestiary.call("open", _db, _tracker)
	_bestiary.call("set_filter", "all")


func _open_summary(night: Dictionary) -> void:
	_bestiary.visible = false
	_summary.call("show_summary", night, _db)
