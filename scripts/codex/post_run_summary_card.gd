extends Control
class_name PostRunSummaryCard

## Punchy comic-book Post-Run Stats Breakdown. Feed it a [method RunStatsTracker.finish_run]
## summary, or call [method show_tracker] after a night ends.

signal closed
signal bestiary_requested

const ComicInkScript := preload("res://scripts/codex/comic_ink.gd")
const CatalogScript := preload("res://scripts/codex/bestiary_catalog.gd")

var _summary: Dictionary = {}
var _db: ContentDB
var _title: Label
var _subtitle: Label
var _stamp_row: HBoxContainer
var _stat_row: HBoxContainer
var _badge_row: HBoxContainer
var _mvp_value: Label
var _grade_value: Label
var _nemesis_value: Label
var _gold_value: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	ComicInkScript.fill_rect(self)
	_build()
	visible = false


func show_summary(summary: Dictionary, db: ContentDB = null) -> void:
	_summary = summary.duplicate(true)
	_db = db
	visible = true
	_fill()


func show_tracker(tracker: RunStatsTracker, db: ContentDB = null, won: bool = false) -> void:
	if tracker == null:
		return
	var summary := tracker.snapshot_run()
	summary["won"] = won or bool(summary.get("won", false))
	show_summary(summary, db)


func close() -> void:
	visible = false
	closed.emit()


func summary() -> Dictionary:
	return _summary.duplicate(true)


func grade_text() -> String:
	return str(_summary.get("accuracy_grade", "C"))


func mvp_text() -> String:
	return _mvp_value.text if _mvp_value != null else ""


func nemesis_text() -> String:
	return _nemesis_value.text if _nemesis_value != null else ""


func gold_text() -> String:
	return _gold_value.text if _gold_value != null else ""


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.color = ComicInkScript.SCRIM
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	ComicInkScript.fill_rect(scrim)
	add_child(scrim)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 80.0
	sheet.offset_top = 48.0
	sheet.offset_right = -80.0
	sheet.offset_bottom = -48.0
	sheet.add_theme_stylebox_override("panel", ComicInkScript.paper_style(ComicInkScript.PAPER, 8, 22))
	add_child(sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 14)
	sheet.add_child(column)

	_title = ComicInkScript.shout_label("NIGHT CLEARED!", 52, ComicInkScript.GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_subtitle = ComicInkScript.ink_label("Post-run breakdown", 22, ComicInkScript.MUTED)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_subtitle)

	_stamp_row = HBoxContainer.new()
	_stamp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stamp_row.add_theme_constant_override("separation", 14)
	column.add_child(_stamp_row)
	_mvp_value = _add_stamp(_stamp_row, "MVP WEAPON", ComicInkScript.TEAL)
	_grade_value = _add_stamp(_stamp_row, "ACCURACY", ComicInkScript.GOLD)
	_nemesis_value = _add_stamp(_stamp_row, "TOP NEMESIS", ComicInkScript.CHERRY)
	_gold_value = _add_stamp(_stamp_row, "GOLD HAUL", ComicInkScript.PUMPKIN)

	_stat_row = HBoxContainer.new()
	_stat_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stat_row.add_theme_constant_override("separation", 10)
	column.add_child(_stat_row)

	_badge_row = HBoxContainer.new()
	_badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_badge_row.add_theme_constant_override("separation", 8)
	column.add_child(_badge_row)

	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	column.add_child(footer)
	footer.add_child(ComicInkScript.ink_button("Field Guide", func() -> void:
		bestiary_requested.emit()
	, ComicInkScript.TEAL, 200, 52))
	footer.add_child(ComicInkScript.ink_button("Close", close, ComicInkScript.GOLD, 180, 52))


func _add_stamp(row: HBoxContainer, caption: String, fill: Color) -> Label:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(240, 220)
	panel.add_theme_stylebox_override("panel", ComicInkScript.stamp_style(fill))
	row.add_child(panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var head := ComicInkScript.ink_label(caption, 18, ComicInkScript.INK)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var value := ComicInkScript.shout_label("—", 40, ComicInkScript.CREAM)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(value)
	return value


func _fill() -> void:
	var won := bool(_summary.get("won", false))
	_title.text = "NIGHT CLEARED!" if won else "THE HILL WENT QUIET"
	_title.add_theme_color_override("font_color", ComicInkScript.GOLD if won else ComicInkScript.CHERRY)
	var wave := int(_summary.get("waves_survived", 0))
	var kills := int(_summary.get("kills", 0))
	_subtitle.text = "Wave %d   ·   %d foes bonked   ·   Grade %s" % [wave, kills, str(_summary.get("accuracy_grade", "C"))]

	_mvp_value.text = _weapon_name(str(_summary.get("mvp_weapon", _summary.get("favorite_weapon", ""))))
	var grade := str(_summary.get("accuracy_grade", "C"))
	var acc := float(_summary.get("accuracy", 0.0))
	_grade_value.text = "%s\n%d%%" % [grade, int(round(acc * 100.0))]
	_grade_value.add_theme_color_override("font_color", ComicInkScript.GRADE_COLORS.get(grade, ComicInkScript.CREAM))
	_nemesis_value.text = _enemy_name(str(_summary.get("top_nemesis", "")))
	_gold_value.text = "%d" % int(_summary.get("gold_earned", 0))

	for child in _stat_row.get_children():
		child.queue_free()
	_stat_row.add_child(_stat_chip("WAVES", str(wave), ComicInkScript.TEAL))
	_stat_row.add_child(_stat_chip("KILLS", str(kills), ComicInkScript.CHERRY))
	_stat_row.add_child(_stat_chip("STREAK", str(int(_summary.get("best_streak", 0))), ComicInkScript.PUMPKIN))
	_stat_row.add_child(_stat_chip("DAMAGE", str(int(round(float(_summary.get("damage", 0.0))))), ComicInkScript.VIOLET))
	_stat_row.add_child(_stat_chip("SHOTS", "%d / %d" % [int(_summary.get("hits", 0)), int(_summary.get("shots", 0))], ComicInkScript.GOLD))
	_stat_row.add_child(_stat_chip("BOSSES", str(int(_summary.get("boss_defeats", 0))), ComicInkScript.CHERRY))

	for child in _badge_row.get_children():
		child.queue_free()
	var any_best := false
	any_best = _maybe_best("NEW BEST WAVE", bool(_summary.get("new_wave", false))) or any_best
	any_best = _maybe_best("NEW BEST KILLS", bool(_summary.get("new_kills", false))) or any_best
	any_best = _maybe_best("NEW BEST GOLD", bool(_summary.get("new_gold", false))) or any_best
	any_best = _maybe_best("NEW BEST STREAK", bool(_summary.get("new_streak", false))) or any_best
	any_best = _maybe_best("NEW BEST AIM", bool(_summary.get("new_accuracy", false))) or any_best
	any_best = _maybe_best("NEW BEST DAMAGE", bool(_summary.get("new_damage", false))) or any_best
	any_best = _maybe_best("NEW BEST BOSSES", bool(_summary.get("new_bosses", false))) or any_best
	if not any_best:
		_badge_row.add_child(ComicInkScript.badge("KEEP CLIMBING — BESTS STAND", ComicInkScript.CREAM, 16))


func _maybe_best(text: String, flag: bool) -> bool:
	if not flag:
		return false
	_badge_row.add_child(ComicInkScript.badge(text, ComicInkScript.GOLD, 16))
	return true


func _stat_chip(caption: String, value: String, fill: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", ComicInkScript.badge_style(fill))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	var head := ComicInkScript.ink_label(caption, 14, ComicInkScript.INK)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var body := ComicInkScript.ink_label(value, 22, ComicInkScript.INK)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	return panel


func _weapon_name(weapon_id: String) -> String:
	if weapon_id == "":
		return "—"
	if _db != null and _db.weapons.has(weapon_id):
		var weapon: WeaponData = _db.weapons[weapon_id]
		if weapon != null and weapon.display_name != "":
			return weapon.display_name
	return weapon_id.capitalize()


func _enemy_name(type_id: String) -> String:
	if type_id == "":
		return "—"
	if _db != null and _db.enemies.has(type_id):
		var data: EnemyData = _db.enemies[type_id]
		if data != null and data.display_name != "":
			return data.display_name
	var notes := CatalogScript.note_for(type_id)
	if notes.has("blurb"):
		return type_id.capitalize()
	return type_id.capitalize()
