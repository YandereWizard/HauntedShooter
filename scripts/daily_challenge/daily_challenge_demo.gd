extends Node

## Standalone host for the Daily Challenge corkboard. Does not touch the
## title screen or the in-match HUD.

const BoardScene := preload("res://scenes/daily_challenge/daily_challenge_board.tscn")
const LedgerScript := preload("res://scripts/daily_challenge/daily_challenge_ledger.gd")
const GeneratorScript := preload("res://scripts/daily_challenge/daily_challenge_generator.gd")

@export var demo_today := "2026-12-27"
@export var seed_demo_ledger := true

var board: Control
var ledger: DailyChallengeLedger


func _ready() -> void:
	ledger = LedgerScript.new()
	if seed_demo_ledger:
		_seed_demo()
	var layer := CanvasLayer.new()
	add_child(layer)
	board = BoardScene.instantiate()
	layer.add_child(board)
	board.call("bind_ledger", ledger)
	board.call("set_today", demo_today)
	board.connect("daily_run_requested", _on_launch)


func _seed_demo() -> void:
	LedgerScript.store_path = "user://daily_challenge_demo.json"
	ledger.clear_persistent()
	var day := GeneratorScript.shift_date(demo_today, -3)
	var bumps := [400, 900, 200]
	for i in 3:
		var config: Dictionary = GeneratorScript.generate(day)
		var gold := int(config.get("thresholds", {}).get("gold", 9000))
		ledger.record_result(day, gold - int(bumps[i]), config)
		day = GeneratorScript.shift_date(day, 1)


func _on_launch(config: Dictionary) -> void:
	print("DAILY RUN REQUESTED ", config.get("seed_code", ""), " ", config.get("date", ""))
