extends Control
class_name DailyChallengeBoard

## Comic-book splash for the date-seeded Daily Challenge.
## Illustrated panels first, short labels, then PLAY DAILY.

signal daily_run_requested(config: Dictionary)
signal date_changed(date: String, config: Dictionary)
signal seed_copied(seed_code: String)

const Ink := preload("res://scripts/daily_challenge/daily_challenge_ink.gd")
const Art := preload("res://scripts/daily_challenge/daily_challenge_art.gd")
const GeneratorScript := preload("res://scripts/daily_challenge/daily_challenge_generator.gd")
const LedgerScript := preload("res://scripts/daily_challenge/daily_challenge_ledger.gd")
const CorkboardScript := preload("res://scripts/daily_challenge/daily_challenge_corkboard.gd")
const PanelScript := preload("res://scripts/daily_challenge/daily_challenge_panel.gd")
const ButtonScript := preload("res://scripts/daily_challenge/daily_challenge_chunk_button.gd")

var ledger: DailyChallengeLedger
var today := ""
var preview_date := ""
var config: Dictionary = {}

var _issue_label: Label
var _date_label: Label
var _seed_label: Label
var _streak_label: Label
var _best_streak_label: Label
var _best_score_label: Label
var _map_panel: DailyChallengePanel
var _defender_panel: DailyChallengePanel
var _weapon_panel: DailyChallengePanel
var _mutator_a: DailyChallengePanel
var _mutator_b: DailyChallengePanel
var _objective_panel: DailyChallengePanel
var _medal_bronze: DailyChallengePanel
var _medal_silver: DailyChallengePanel
var _medal_gold: DailyChallengePanel
var _medal_cursed: DailyChallengePanel
var _ticket: DailyChallengePanel
var _callout_a: Label
var _callout_b: Label
var _callout_c: Label
var _leader_rows: Array[Label] = []
var _play: Button
var _copy: Button
var _custom: Button
var _seed_edit: LineEdit
var _custom_box: Control
var _stage: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	if ledger == null:
		ledger = LedgerScript.new()
	if today == "":
		today = GeneratorScript.utc_today()
	if preview_date == "":
		preview_date = today
	_build()
	refresh()


func bind_ledger(store: DailyChallengeLedger) -> void:
	ledger = store
	refresh()


func set_today(date: String) -> void:
	if not GeneratorScript.is_valid_date(date):
		return
	today = date
	preview_date = date
	refresh()


func show_date(date: String) -> void:
	if not GeneratorScript.is_valid_date(date):
		return
	preview_date = date
	refresh()
	date_changed.emit(preview_date, config.duplicate(true))


func step_date(days: int) -> void:
	var next := GeneratorScript.shift_date(preview_date, days)
	if next == "":
		return
	show_date(next)


func jump_to_today() -> void:
	show_date(today)


func current_config() -> Dictionary:
	return config.duplicate(true)


func current_date() -> String:
	return preview_date


func seed_code_text() -> String:
	return _seed_label.text if _seed_label != null else ""


func streak_text() -> String:
	return _streak_label.text if _streak_label != null else ""


func launch_daily_run() -> void:
	if config.is_empty():
		return
	daily_run_requested.emit(config.duplicate(true))


func copy_seed() -> String:
	var code := str(config.get("seed_code", ""))
	if code == "":
		return ""
	DisplayServer.clipboard_set(code)
	seed_copied.emit(code)
	return code


func apply_custom_seed(text: String) -> bool:
	var date := GeneratorScript.parse_seed_code(text)
	if date == "":
		return false
	show_date(date)
	if _custom_box != null:
		_custom_box.visible = false
	return true


func toggle_custom_seed() -> void:
	if _custom_box == null:
		return
	_custom_box.visible = not _custom_box.visible
	if _custom_box.visible and _seed_edit != null:
		_seed_edit.grab_focus()


func refresh() -> void:
	if ledger == null:
		ledger = LedgerScript.new()
	if today == "":
		today = GeneratorScript.utc_today()
	if preview_date == "" or not GeneratorScript.is_valid_date(preview_date):
		preview_date = today
	config = GeneratorScript.generate(preview_date)
	_fill()


func _build() -> void:
	var cork: Control = CorkboardScript.new()
	Ink.fill_rect(cork)
	add_child(cork)

	_stage = Control.new()
	Ink.fill_rect(_stage)
	add_child(_stage)

	_build_masthead()
	_build_hero_row()
	_build_stamp_row()
	_build_medal_row()
	_build_footer()
	_build_custom_box()
	resized.connect(_place)
	call_deferred("_place")


func _build_masthead() -> void:
	var burst: DailyChallengePanel = PanelScript.new()
	burst.name = "IssueBurst"
	burst.setup(PanelScript.Kind.STARBURST, "", "HAUNT", "", Ink.GOLD)
	_stage.add_child(burst)

	var banner := PanelContainer.new()
	banner.name = "Masthead"
	banner.add_theme_stylebox_override("panel", Ink.paper_style(Ink.VIOLET, 5, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	banner.add_child(col)
	var title := Ink.shout_label("TONIGHT'S HAUNT", 36, Ink.CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	_issue_label = Ink.ink_label("ISSUE #0", 18, Ink.GOLD)
	_issue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_issue_label)
	_date_label = Ink.ink_label("2026-12-27", 18, Ink.CREAM)
	_date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_date_label)
	_stage.add_child(banner)

	var streak := PanelContainer.new()
	streak.name = "StreakCard"
	streak.add_theme_stylebox_override("panel", Ink.paper_style(Ink.GOLD, 5, 12))
	var streak_col := VBoxContainer.new()
	streak_col.add_theme_constant_override("separation", 0)
	streak.add_child(streak_col)
	var kicker := Ink.ink_label("STREAK", 14, Ink.INK)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	streak_col.add_child(kicker)
	_streak_label = Ink.ink_label("0 DAYS", 26, Ink.INK)
	_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	streak_col.add_child(_streak_label)
	_best_streak_label = Ink.ink_label("BEST 0", 14, Ink.INK)
	_best_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	streak_col.add_child(_best_streak_label)
	_stage.add_child(streak)


func _build_hero_row() -> void:
	_map_panel = _panel("MapCard", PanelScript.Kind.MAP, "northgate", "MANSION")
	_defender_panel = _panel("DefenderCard", PanelScript.Kind.DEFENDER, "p1", "GUARD")
	_weapon_panel = _panel("WeaponCard", PanelScript.Kind.WEAPON, "starter_pistol", "PISTOL")
	_ticket = _panel("SeedTicket", PanelScript.Kind.TICKET, "", "HS-00000000-0000")
	_seed_label = Ink.shout_label("HS-00000000-0000", 1, Color(0, 0, 0, 0))
	_seed_label.visible = false
	_stage.add_child(_seed_label)

	var callouts := HBoxContainer.new()
	callouts.name = "Callouts"
	callouts.add_theme_constant_override("separation", 8)
	_callout_a = _pill("WAVES: 30")
	_callout_b = _pill("PAR: 04:30")
	_callout_c = _pill("BEST: 0")
	callouts.add_child(_callout_a.get_parent())
	callouts.add_child(_callout_b.get_parent())
	callouts.add_child(_callout_c.get_parent())
	_best_score_label = _callout_c
	_stage.add_child(callouts)


func _build_stamp_row() -> void:
	_mutator_a = _panel("MutatorA", PanelScript.Kind.MUTATOR, "foggy_reloads", "FOG RELOADS", "RELOAD x1.4", Ink.PUMPKIN)
	_mutator_b = _panel("MutatorB", PanelScript.Kind.MUTATOR, "glass_cannon", "GLASS CANNON", "DMG x1.5", Ink.TEAL)
	_objective_panel = _panel("BonusCard", PanelScript.Kind.MUTATOR, "house_hp_80", "HP 80%", "BONUS", Ink.CHERRY)


func _build_medal_row() -> void:
	_medal_bronze = _panel("MedalBronze", PanelScript.Kind.MEDAL, "BRONZE", "BRONZE", "0")
	_medal_silver = _panel("MedalSilver", PanelScript.Kind.MEDAL, "SILVER", "SILVER", "0")
	_medal_gold = _panel("MedalGold", PanelScript.Kind.MEDAL, "GOLD", "GOLD", "0")
	_medal_cursed = _panel("MedalCursed", PanelScript.Kind.MEDAL, "CURSED", "CURSED", "0")

	var board := PanelContainer.new()
	board.name = "Leaderboard"
	board.add_theme_stylebox_override("panel", Ink.paper_style(Ink.CREAM, 5, 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	board.add_child(col)
	col.add_child(Ink.ink_label("TOP RUNS", 20, Ink.INK))
	_leader_rows.clear()
	for i in 3:
		var row := Ink.ink_label("#%d  ----" % (i + 1), 22, Ink.INK)
		col.add_child(row)
		_leader_rows.append(row)
	_stage.add_child(board)


func _build_footer() -> void:
	var row := HBoxContainer.new()
	row.name = "Actions"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var prev: Button = ButtonScript.new()
	prev.setup("PREV", _on_prev, Ink.GOLD, 92, 48)
	var today_btn: Button = ButtonScript.new()
	today_btn.setup("TODAY", jump_to_today, Ink.CREAM, 100, 48)
	var next: Button = ButtonScript.new()
	next.setup("NEXT", _on_next, Ink.GOLD, 92, 48)
	_play = ButtonScript.new()
	_play.setup("PLAY DAILY!", launch_daily_run, Ink.PUMPKIN, 210, 56)
	_copy = ButtonScript.new()
	_copy.setup("COPY SEED", copy_seed, Ink.TEAL, 150, 52)
	_custom = ButtonScript.new()
	_custom.setup("CUSTOM SEED", toggle_custom_seed, Ink.VIOLET, 170, 52)
	_custom.add_theme_color_override("font_color", Ink.CREAM)
	_custom.add_theme_color_override("font_hover_color", Ink.CREAM)
	_custom.add_theme_color_override("font_pressed_color", Ink.CREAM)
	row.add_child(prev)
	row.add_child(today_btn)
	row.add_child(next)
	row.add_child(_play)
	row.add_child(_copy)
	row.add_child(_custom)
	_stage.add_child(row)


func _build_custom_box() -> void:
	_custom_box = PanelContainer.new()
	_custom_box.name = "CustomSeed"
	_custom_box.visible = false
	_custom_box.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 5, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_custom_box.add_child(row)
	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = "HS-YYYYMMDD-XXXX"
	_seed_edit.custom_minimum_size = Vector2(240, 40)
	_seed_edit.add_theme_font_size_override("font_size", 18)
	row.add_child(_seed_edit)
	var go: Button = ButtonScript.new()
	go.setup("GO!", _submit_custom, Ink.GOLD, 80, 40)
	row.add_child(go)
	_stage.add_child(_custom_box)


func _panel(node_name: String, kind: int, id: String, title: String, stamp: String = "", fill: Color = Ink.PAPER) -> DailyChallengePanel:
	var panel: DailyChallengePanel = PanelScript.new()
	panel.name = node_name
	panel.setup(kind, id, title, stamp, fill)
	_stage.add_child(panel)
	return panel


func _pill(text: String) -> Label:
	var wrap := PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", Ink.badge_style(Ink.GOLD))
	var label := Ink.ink_label(text, 18, Ink.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrap.add_child(label)
	return label


func _place() -> void:
	if size.x < 64.0 or size.y < 64.0:
		return
	var w := size.x
	var h := size.y
	_set_rect("IssueBurst", Rect2(22, 18, 108, 108))
	_set_rect("Masthead", Rect2(140, 22, w * 0.50, 96))
	_set_rect("StreakCard", Rect2(w - 188, 22, 160, 96))
	_tilt("MapCard", Rect2(36, 158, w * 0.28, h * 0.28), -2.2)
	_tilt("DefenderCard", Rect2(w * 0.31, 146, w * 0.17, h * 0.28), 1.6)
	_tilt("WeaponCard", Rect2(w * 0.49, 150, w * 0.17, h * 0.28), -1.3)
	_tilt("SeedTicket", Rect2(w * 0.68, 140, w * 0.28, 108), 1.8)
	_set_rect("Callouts", Rect2(w * 0.68, 256, w * 0.28, 42))
	_tilt("MutatorA", Rect2(36, h * 0.50, w * 0.20, h * 0.20), -1.5)
	_tilt("MutatorB", Rect2(w * 0.245, h * 0.505, w * 0.20, h * 0.20), 1.4)
	_tilt("BonusCard", Rect2(w * 0.455, h * 0.50, w * 0.18, h * 0.20), -1.0)
	_tilt("Leaderboard", Rect2(w * 0.66, h * 0.50, w * 0.30, h * 0.22), 1.2)
	_tilt("MedalBronze", Rect2(40, h * 0.715, 168, 158), -1.6)
	_tilt("MedalSilver", Rect2(220, h * 0.712, 168, 158), 1.1)
	_tilt("MedalGold", Rect2(400, h * 0.715, 168, 158), -1.2)
	_tilt("MedalCursed", Rect2(580, h * 0.710, 168, 158), 1.7)
	_set_rect("Actions", Rect2(28, h - 92, w - 56, 62))
	_set_rect("CustomSeed", Rect2(w * 0.34, h - 142, 380, 52))


func _set_rect(node_name: String, rect: Rect2) -> void:
	var node := _stage.get_node_or_null(node_name) as Control
	if node == null:
		return
	node.position = rect.position
	node.size = rect.size
	node.custom_minimum_size = rect.size


func _tilt(node_name: String, rect: Rect2, degrees: float) -> void:
	_set_rect(node_name, rect)
	var node := _stage.get_node_or_null(node_name) as Control
	if node == null:
		return
	node.pivot_offset = rect.size * 0.5
	node.rotation_degrees = degrees


func _fill() -> void:
	if _date_label == null or config.is_empty():
		return
	_date_label.text = str(config.get("date", preview_date))
	_issue_label.text = "ISSUE #%d" % int(config.get("issue", 0))
	_seed_label.text = str(config.get("seed_code", ""))
	_ticket.setup(PanelScript.Kind.TICKET, "", str(config.get("seed_code", "")))
	_map_panel.setup(PanelScript.Kind.MAP, str(config.get("map_id", "")), _short_map(str(config.get("map_id", ""))))
	_defender_panel.setup(PanelScript.Kind.DEFENDER, str(config.get("defender_id", "")), _short_defender(str(config.get("defender_id", ""))))
	_weapon_panel.setup(PanelScript.Kind.WEAPON, str(config.get("weapon_id", "")), str(config.get("weapon_short", "GUN")))
	var mutators: Array = config.get("mutators", [])
	if mutators.size() >= 1:
		_mutator_a.setup(PanelScript.Kind.MUTATOR, str(mutators[0].get("id", "")), str(mutators[0].get("short", "")), str(mutators[0].get("callout", "")), Ink.PUMPKIN)
	if mutators.size() >= 2:
		_mutator_b.setup(PanelScript.Kind.MUTATOR, str(mutators[1].get("id", "")), str(mutators[1].get("short", "")), str(mutators[1].get("callout", "")), Ink.TEAL)
	var objective: Dictionary = config.get("bonus_objective", {})
	_objective_panel.setup(PanelScript.Kind.MUTATOR, str(objective.get("id", "")), str(objective.get("short", "BONUS")), "BONUS", Ink.CHERRY)
	var thresholds: Dictionary = config.get("thresholds", {})
	_medal_bronze.setup(PanelScript.Kind.MEDAL, "BRONZE", "BRONZE", str(int(thresholds.get("bronze", 0))))
	_medal_silver.setup(PanelScript.Kind.MEDAL, "SILVER", "SILVER", str(int(thresholds.get("silver", 0))))
	_medal_gold.setup(PanelScript.Kind.MEDAL, "GOLD", "GOLD", str(int(thresholds.get("gold", 0))))
	_medal_cursed.setup(PanelScript.Kind.MEDAL, "CURSED", "CURSED", str(int(thresholds.get("cursed", 0))))
	_callout_a.text = "WAVES: %d" % int(config.get("waves", 30))
	_callout_b.text = "PAR: %s" % str(config.get("par_time", "04:30"))
	var record: Dictionary = ledger.day_record(preview_date)
	_best_score_label.text = "BEST: %d" % int(record.get("high_score", 0))
	_callout_c.text = _best_score_label.text

	var streak := ledger.current_streak(today)
	_streak_label.text = "%d DAY%s" % [streak, "" if streak == 1 else "S"]
	_best_streak_label.text = "BEST %d" % ledger.best_streak_value()

	var leaders: Array = ledger.top_scores(3)
	for i in 3:
		if i < leaders.size():
			var row: Dictionary = leaders[i]
			_leader_rows[i].text = "#%d  %s  %d" % [i + 1, str(row.get("medal", "NONE")), int(row.get("score", 0))]
		else:
			_leader_rows[i].text = "#%d  ----" % (i + 1)

	if preview_date == today:
		_play.text = "REPLAY!" if bool(record.get("cleared", false)) else "PLAY DAILY!"
	elif preview_date < today:
		_play.text = "PLAY PAST!"
	else:
		_play.text = "PREVIEW!"


func _short_map(map_id: String) -> String:
	match map_id:
		"cemetery":
			return "CHAPEL"
		"orchard":
			return "ORCHARD"
		_:
			return "MANSION"


func _short_defender(defender_id: String) -> String:
	match defender_id:
		"p2":
			return "RUST"
		"p3":
			return "BLUE"
		"p4":
			return "VIOLET"
		"p5_agnes":
			return "AGNES"
		"p6_barnaby":
			return "BARNABY"
		_:
			return "PISTOL"


func _submit_custom() -> void:
	if _seed_edit != null:
		apply_custom_seed(_seed_edit.text)


func _on_prev() -> void:
	step_date(-1)


func _on_next() -> void:
	step_date(1)
