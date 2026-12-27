extends Node
class_name KillcamDirector

## Watches a match for wave-boss defeats and the end of a run.
## Hosts attach this node; the module never edits project.godot.

signal boss_finisher(boss_id: String)
signal issue_opened(summary: Dictionary)

const FreezeScript := preload("res://scripts/comic_killcam/boss_freeze_frame.gd")
const CardScript := preload("res://scripts/comic_killcam/issue_stats_card.gd")
const LedgerScript := preload("res://scripts/comic_killcam/issue_ledger.gd")

var freeze: BossFreezeFrame
var card: IssueStatsCard
var ledger: IssueLedger
var db: ContentDB
var sim: GameSimulation
var auto_show_issue := true
var local_player_id := -1

var _seen_bosses: Dictionary = {}
var _fired_bosses: Dictionary = {}
var _issue_shown := false
var _layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ledger = LedgerScript.new()
	_ensure_overlays()
	set_process(true)


func bind_sim(next_sim: GameSimulation, next_db: ContentDB = null, player_id: int = -1) -> void:
	sim = next_sim
	db = next_db
	local_player_id = player_id
	_seen_bosses.clear()
	_fired_bosses.clear()
	_issue_shown = false
	if ledger == null:
		ledger = LedgerScript.new()
	ledger.begin_run()
	if sim != null:
		ledger.ingest_sim(sim, local_player_id)


func notify_boss_defeated(boss_id: String) -> void:
	_ensure_overlays()
	if freeze.is_showing():
		freeze.teardown()
	freeze.play_for_boss(boss_id)
	boss_finisher.emit(boss_id)


func notify_run_ended(won: bool = false) -> Dictionary:
	_ensure_overlays()
	if sim != null:
		ledger.ingest_sim(sim, local_player_id)
	var summary := ledger.finish_run(won, db)
	if auto_show_issue:
		card.show_issue(summary, db)
		issue_opened.emit(summary)
	_issue_shown = true
	return summary


func poll() -> void:
	if sim == null:
		return
	_poll_bosses()
	_poll_end()
	if ledger != null and not _issue_shown:
		ledger.ingest_sim(sim, local_player_id)


func living_boss_ids() -> Array[String]:
	var ids: Array[String] = []
	if sim == null:
		return ids
	for enemy in sim.enemies:
		if enemy == null:
			continue
		if LedgerScript.is_boss_type(str(enemy.type_id), db) and float(enemy.hp) > 0.0:
			ids.append(str(enemy.type_id))
	return ids


func _process(_delta: float) -> void:
	poll()


func _ensure_overlays() -> void:
	if freeze != null and card != null:
		return
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 80
		_layer.name = "ComicKillcamLayer"
		add_child(_layer)
	if freeze == null:
		freeze = FreezeScript.new()
		freeze.name = "BossFreezeFrame"
		_layer.add_child(freeze)
	if card == null:
		card = CardScript.new()
		card.name = "IssueStatsCard"
		_layer.add_child(card)


func _poll_bosses() -> void:
	var living: Dictionary = {}
	for enemy in sim.enemies:
		if enemy == null:
			continue
		var type_id := str(enemy.type_id)
		if not LedgerScript.is_boss_type(type_id, db):
			continue
		if float(enemy.hp) <= 0.0:
			continue
		living[int(enemy.id)] = type_id
		_seen_bosses[int(enemy.id)] = type_id
	for enemy_id in _seen_bosses.keys():
		if living.has(enemy_id):
			continue
		if _fired_bosses.has(enemy_id):
			continue
		_fired_bosses[enemy_id] = true
		notify_boss_defeated(str(_seen_bosses[enemy_id]))


func _poll_end() -> void:
	if _issue_shown or not auto_show_issue:
		return
	if sim.phase != GameSimulation.Phase.WON and sim.phase != GameSimulation.Phase.LOST:
		return
	if freeze != null and freeze.is_showing():
		return
	notify_run_ended(sim.phase == GameSimulation.Phase.WON)
