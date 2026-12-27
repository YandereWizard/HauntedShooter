extends Control
class_name DailyChallengeBoard

## Interactive corkboard for the date-seeded Daily Challenge.
## Preview past or future seeds with the date stepper, then emit
## [signal daily_run_requested] with the flyer currently on the board.

signal daily_run_requested(config: Dictionary)
signal date_changed(date: String, config: Dictionary)

const Ink := preload("res://scripts/daily_challenge/daily_challenge_ink.gd")
const GeneratorScript := preload("res://scripts/daily_challenge/daily_challenge_generator.gd")
const LedgerScript := preload("res://scripts/daily_challenge/daily_challenge_ledger.gd")
const CorkboardScript := preload("res://scripts/daily_challenge/daily_challenge_corkboard.gd")
const WaxSealScript := preload("res://scripts/daily_challenge/daily_challenge_wax_seal.gd")
const PinScript := preload("res://scripts/daily_challenge/daily_challenge_pin.gd")

var ledger: DailyChallengeLedger
var today := ""
var preview_date := ""
var config: Dictionary = {}

var _title: Label
var _date_label: Label
var _seed_label: Label
var _map_label: Label
var _map_sub: Label
var _defender_label: Label
var _mutator_a: Label
var _mutator_b: Label
var _mutator_a_blurb: Label
var _mutator_b_blurb: Label
var _objective_label: Label
var _objective_blurb: Label
var _gold_label: Label
var _silver_label: Label
var _bronze_label: Label
var _streak_label: Label
var _best_streak_label: Label
var _medal_label: Label
var _best_score_label: Label
var _status_label: Label
var _launch: Button
var _prev: Button
var _next: Button
var _today_btn: Button
var _seal: DailyChallengeWaxSeal
var _cleared_stamp: Label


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

	var margin := MarginContainer.new()
	Ink.fill_rect(margin)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	root.add_child(_build_header())
	root.add_child(_build_body())
	root.add_child(_build_footer())


func _build_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var banner := PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", Ink.paper_style(Ink.VIOLET, 8, 16))
	var banner_col := VBoxContainer.new()
	banner_col.add_theme_constant_override("separation", 0)
	banner.add_child(banner_col)
	_title = Ink.shout_label("DAILY CHALLENGE", 36, Ink.CREAM)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_col.add_child(_title)
	var kicker := Ink.shout_label("One seed. One night. Same dare for every defender.", 16, Ink.GOLD)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_col.add_child(kicker)
	row.add_child(banner)

	var streak_card := PanelContainer.new()
	streak_card.custom_minimum_size = Vector2(210, 0)
	streak_card.add_theme_stylebox_override("panel", Ink.paper_style(Ink.GOLD, 8, 16))
	var streak_col := VBoxContainer.new()
	streak_col.add_theme_constant_override("separation", 0)
	streak_card.add_child(streak_col)
	var streak_kicker := Ink.ink_label("CURRENT STREAK", 16, Ink.INK)
	streak_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	streak_col.add_child(streak_kicker)
	_streak_label = Ink.shout_label("0 DAYS", 28, Ink.INK)
	_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	streak_col.add_child(_streak_label)
	_best_streak_label = Ink.ink_label("Best 0", 18, Ink.INK)
	_best_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	streak_col.add_child(_best_streak_label)
	row.add_child(streak_card)
	return row


func _build_body() -> Control:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.clip_contents = true
	row.add_theme_constant_override("separation", 12)
	row.add_child(_pinned(_build_flyer(), Ink.PIN_RED, Ink.PIN_GOLD))
	row.add_child(_pinned(_build_side(), Ink.PIN_VIOLET, Ink.PIN_RED))
	return row


func _pinned(content: Control, left_color: Color, right_color: Color) -> Control:
	var wrap := Control.new()
	wrap.size_flags_horizontal = content.size_flags_horizontal
	wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrap.size_flags_stretch_ratio = content.size_flags_stretch_ratio
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 0
	content.offset_top = 8
	content.offset_right = 0
	content.offset_bottom = 0
	wrap.add_child(content)
	var left_pin: Control = PinScript.new()
	left_pin.pin_color = left_color
	left_pin.position = Vector2(18, 0)
	wrap.add_child(left_pin)
	var right_pin: Control = PinScript.new()
	right_pin.pin_color = right_color
	right_pin.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_pin.offset_left = -40
	right_pin.offset_top = 0
	right_pin.offset_right = -18
	right_pin.offset_bottom = 22
	wrap.add_child(right_pin)
	return wrap


func _build_flyer() -> Control:
	var flyer := PanelContainer.new()
	flyer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flyer.size_flags_stretch_ratio = 1.55
	flyer.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 8, 18))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	flyer.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)

	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_constant_override("separation", 2)
	top.add_child(heading)
	heading.add_child(Ink.ink_label("TODAY'S FLYER", 16, Ink.INK))
	_date_label = Ink.shout_label("2026-12-27", 28, Ink.INK)
	heading.add_child(_date_label)
	_seed_label = Ink.shout_label("HS-20261227-0000", 20, Ink.VIOLET)
	heading.add_child(_seed_label)

	_seal = WaxSealScript.new()
	top.add_child(_seal)

	_cleared_stamp = Ink.shout_label("CLEARED!", 24, Ink.MOSS)
	_cleared_stamp.visible = false
	col.add_child(_cleared_stamp)

	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 10)
	col.add_child(facts)
	facts.add_child(_fact_card("FEATURED MAP", true))
	facts.add_child(_fact_card("STARTING DEFENDER", false))

	col.add_child(Ink.ink_label("CURATED MUTATORS", 16, Ink.INK))
	var mutators := HBoxContainer.new()
	mutators.add_theme_constant_override("separation", 10)
	col.add_child(mutators)
	mutators.add_child(_mutator_card(true))
	mutators.add_child(_mutator_card(false))

	var objective := PanelContainer.new()
	objective.add_theme_stylebox_override("panel", Ink.paper_style(Ink.CREAM, 6, 14))
	var objective_col := VBoxContainer.new()
	objective_col.add_theme_constant_override("separation", 2)
	objective.add_child(objective_col)
	objective_col.add_child(Ink.ink_label("BONUS OBJECTIVE", 16, Ink.INK))
	_objective_label = Ink.ink_label("Clear Wave 6 with Shotgun only", 20, Ink.INK)
	objective_col.add_child(_objective_label)
	_objective_blurb = Ink.wrap_label("Holster every other gun until wave 6 is in the bag.", 16, Ink.INK)
	objective_col.add_child(_objective_blurb)
	col.add_child(objective)
	return flyer


func _fact_card(kicker: String, is_map: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", Ink.paper_style(Ink.CARD, 6, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	col.add_child(Ink.ink_label(kicker, 15, Ink.INK))
	if is_map:
		_map_label = Ink.ink_label("Northgate Mansion", 20, Ink.INK)
		col.add_child(_map_label)
		_map_sub = Ink.ink_label("Hold the rooftop.", 16, Ink.VIOLET)
		col.add_child(_map_sub)
	else:
		_defender_label = Ink.ink_label("Pistol Guard", 20, Ink.INK)
		col.add_child(_defender_label)
		col.add_child(Ink.ink_label("Locked in for this seed.", 16, Ink.VIOLET))
	return card


func _mutator_card(first: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill := Ink.PUMPKIN if first else Ink.TEAL
	card.add_theme_stylebox_override("panel", Ink.paper_style(fill, 6, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	var name := Ink.ink_label("Foggy Reloads", 20, Ink.INK)
	var blurb := Ink.wrap_label("Every reload takes a beat longer.", 16, Ink.INK)
	col.add_child(name)
	col.add_child(blurb)
	if first:
		_mutator_a = name
		_mutator_a_blurb = blurb
	else:
		_mutator_b = name
		_mutator_b_blurb = blurb
	return card


func _build_side() -> Control:
	var side := PanelContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER_DEEP, 8, 18))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)

	col.add_child(Ink.ink_label("MEDAL THRESHOLDS", 16, Ink.INK))
	_gold_label = _medal_row(col, "GOLD", Ink.GOLD)
	_silver_label = _medal_row(col, "SILVER", Color("D9D3C5"))
	_bronze_label = _medal_row(col, "BRONZE", Color("D08A3A"))

	var record := PanelContainer.new()
	record.size_flags_vertical = Control.SIZE_EXPAND_FILL
	record.add_theme_stylebox_override("panel", Ink.paper_style(Ink.CREAM, 6, 14))
	var record_col := VBoxContainer.new()
	record_col.add_theme_constant_override("separation", 4)
	record.add_child(record_col)
	record_col.add_child(Ink.ink_label("PERSONAL BEST", 16, Ink.INK))
	_best_score_label = Ink.shout_label("0", 28, Ink.INK)
	record_col.add_child(_best_score_label)
	_medal_label = Ink.ink_label("Medal: NONE", 18, Ink.INK)
	record_col.add_child(_medal_label)
	_status_label = Ink.wrap_label("Today's dare is still open.", 16, Ink.INK)
	record_col.add_child(_status_label)
	col.add_child(record)

	var stepper := PanelContainer.new()
	stepper.add_theme_stylebox_override("panel", Ink.paper_style(Ink.VIOLET, 6, 14))
	var step_col := VBoxContainer.new()
	step_col.add_theme_constant_override("separation", 8)
	stepper.add_child(step_col)
	var step_title := Ink.shout_label("SEED STEPPER", 20, Ink.CREAM)
	step_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	step_col.add_child(step_title)
	var step_row := HBoxContainer.new()
	step_row.alignment = BoxContainer.ALIGNMENT_CENTER
	step_row.add_theme_constant_override("separation", 8)
	step_col.add_child(step_row)
	_prev = Ink.ink_button("PREV", _on_prev, Ink.GOLD, 100, 46)
	_today_btn = Ink.ink_button("TODAY", jump_to_today, Ink.CREAM, 100, 46)
	_next = Ink.ink_button("NEXT", _on_next, Ink.GOLD, 100, 46)
	step_row.add_child(_prev)
	step_row.add_child(_today_btn)
	step_row.add_child(_next)
	var hint := Ink.ink_label("Preview past and future seeds.", 15, Ink.GOLD)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	step_col.add_child(hint)
	col.add_child(stepper)
	return side


func _medal_row(parent: VBoxContainer, medal: String, fill: Color) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	row.add_child(Ink.badge(medal, fill, 16))
	var value := Ink.ink_label("0", 22, Ink.INK)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	return value


func _build_footer() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.custom_minimum_size = Vector2(0, 58)
	row.add_theme_constant_override("separation", 12)
	_launch = Ink.ink_button("LAUNCH DAILY RUN", launch_daily_run, Ink.PUMPKIN, 400, 54)
	_launch.add_theme_font_size_override("font_size", 26)
	row.add_child(_launch)
	return row


func _fill() -> void:
	if _date_label == null or config.is_empty():
		return
	_date_label.text = str(config.get("date", preview_date))
	_seed_label.text = str(config.get("seed_code", ""))
	_map_label.text = str(config.get("map_name", ""))
	_map_sub.text = str(config.get("map_subtitle", ""))
	_defender_label.text = str(config.get("defender_name", ""))
	var mutators: Array = config.get("mutators", [])
	if mutators.size() >= 1:
		_mutator_a.text = str(mutators[0].get("name", ""))
		_mutator_a_blurb.text = str(mutators[0].get("blurb", ""))
	if mutators.size() >= 2:
		_mutator_b.text = str(mutators[1].get("name", ""))
		_mutator_b_blurb.text = str(mutators[1].get("blurb", ""))
	var objective: Dictionary = config.get("bonus_objective", {})
	_objective_label.text = str(objective.get("name", ""))
	_objective_blurb.text = str(objective.get("blurb", ""))
	var thresholds: Dictionary = config.get("thresholds", {})
	_gold_label.text = str(int(thresholds.get("gold", 0)))
	_silver_label.text = str(int(thresholds.get("silver", 0)))
	_bronze_label.text = str(int(thresholds.get("bronze", 0)))

	var streak := ledger.current_streak(today)
	_streak_label.text = "%d DAY%s" % [streak, "" if streak == 1 else "S"]
	_best_streak_label.text = "Best %d" % ledger.best_streak_value()

	var record: Dictionary = ledger.day_record(preview_date)
	_best_score_label.text = str(int(record.get("high_score", 0)))
	_medal_label.text = "Medal: %s" % str(record.get("medal", "NONE"))
	var cleared := bool(record.get("cleared", false))
	_cleared_stamp.visible = cleared
	if preview_date == today:
		_status_label.text = "Today's dare is cleared. Replay for a better medal." if cleared else "Today's dare is still open."
		_launch.text = "REPLAY DAILY RUN" if cleared else "LAUNCH DAILY RUN"
		_seal.set_caption("DONE" if cleared else "TODAY")
	elif preview_date < today:
		_status_label.text = "Archive seed. Preview only, or launch a practice run."
		_launch.text = "LAUNCH ARCHIVE RUN"
		_seal.set_caption("PAST")
	else:
		_status_label.text = "Future seed preview. The dare locks in on that UTC day."
		_launch.text = "LAUNCH PREVIEW RUN"
		_seal.set_caption("SOON")


func _on_prev() -> void:
	step_date(-1)


func _on_next() -> void:
	step_date(1)
