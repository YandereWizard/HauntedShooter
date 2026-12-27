extends Control
class_name IssueStatsCard

## Back-page comic Issue breakdown. Feed it an [method IssueLedger.snapshot]
## dictionary. Play Again and Main Menu sit in a clean footer row.

signal play_again_pressed
signal main_menu_pressed
signal closed

const Ink := preload("res://scripts/comic_killcam/killcam_ink.gd")
const Rank := preload("res://scripts/comic_killcam/issue_rank.gd")
const SealScript := preload("res://scripts/comic_killcam/halftone_seal.gd")

var _summary: Dictionary = {}
var _db: ContentDB
var _title: Label
var _subtitle: Label
var _issue_line: Label
var _seal: HalftoneSeal
var _accuracy_value: Label
var _kills_value: Label
var _streak_value: Label
var _mvp_value: Label
var _souls_value: Label
var _play_again: Button
var _main_menu: Button
var _sheet: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	clip_contents = false
	_build()
	visible = false


func show_issue(summary: Dictionary, db: ContentDB = null) -> void:
	_summary = summary.duplicate(true)
	_db = db
	visible = true
	_fill()


func show_ledger(ledger: IssueLedger, db: ContentDB = null, won: bool = false) -> void:
	if ledger == null:
		return
	show_issue(ledger.finish_run(won, db), db)


func close() -> void:
	visible = false
	closed.emit()


func summary() -> Dictionary:
	return _summary.duplicate(true)


func grade_text() -> String:
	return str(_summary.get("rank_grade", "C"))


func accuracy_text() -> String:
	return _accuracy_value.text if _accuracy_value != null else ""


func kills_text() -> String:
	return _kills_value.text if _kills_value != null else ""


func streak_text() -> String:
	return _streak_value.text if _streak_value != null else ""


func mvp_text() -> String:
	return _mvp_value.text if _mvp_value != null else ""


func souls_text() -> String:
	return _souls_value.text if _souls_value != null else ""


func play_again_button() -> Button:
	return _play_again


func main_menu_button() -> Button:
	return _main_menu


func sheet() -> PanelContainer:
	return _sheet


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.color = Ink.SCRIM
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(scrim)
	add_child(scrim)

	_sheet = PanelContainer.new()
	_sheet.name = "IssueSheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.clip_contents = false
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.offset_left = 72.0
	_sheet.offset_top = 40.0
	_sheet.offset_right = -72.0
	_sheet.offset_bottom = -40.0
	_sheet.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 10, 22))
	add_child(_sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sheet.add_child(column)

	_issue_line = Ink.ink_label("HAUNTED SHOOTER  ·  BACK PAGE  ·  HORROR COMIC ISSUE", 20, Ink.MUTED)
	_issue_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_issue_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_issue_line)

	_title = Ink.shout_label("ISSUE COMPLETE!", 56, Ink.HOT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_title)

	_subtitle = Ink.ink_label("The hill held. Stamp the night and turn the page.", 22, Ink.MUTED)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_subtitle)

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 28)
	column.add_child(body)

	var seal_wrap := CenterContainer.new()
	seal_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_wrap.custom_minimum_size = Vector2(380, 380)
	seal_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(seal_wrap)
	_seal = SealScript.new()
	_seal.custom_minimum_size = Vector2(340, 340)
	seal_wrap.add_child(_seal)

	var stats := VBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("separation", 10)
	body.add_child(stats)

	_accuracy_value = _add_stat_row(stats, "ACCURACY", Ink.TEAL)
	_kills_value = _add_stat_row(stats, "TOTAL KILLS", Ink.HOT)
	_streak_value = _add_stat_row(stats, "LONGEST KILLSTREAK", Ink.PUMPKIN)
	_mvp_value = _add_stat_row(stats, "MVP WEAPON", Ink.BRASS)
	_souls_value = _add_stat_row(stats, "SOULS EARNED", Ink.MAGENTA)

	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 24)
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(footer)
	_play_again = Ink.ink_button("Play Again", _on_play_again, Ink.BRASS, 260, 68)
	_main_menu = Ink.ink_button("Main Menu", _on_main_menu, Ink.TEAL, 260, 68)
	footer.add_child(_play_again)
	footer.add_child(_main_menu)


func _add_stat_row(parent: VBoxContainer, caption: String, fill: Color) -> Label:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 78)
	panel.add_theme_stylebox_override("panel", Ink.badge_style(fill))
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var head := Ink.ink_label(caption, 22, Ink.INK)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(head)
	var value := Ink.shout_label("—", 34, Ink.CREAM)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.custom_minimum_size = Vector2(280, 0)
	row.add_child(value)
	return value


func _fill() -> void:
	var won := bool(_summary.get("won", false))
	_title.text = "ISSUE COMPLETE!" if won else "TO BE CONTINUED..."
	_title.add_theme_color_override("font_color", Ink.HOT if won else Ink.MAGENTA)
	var wave := int(_summary.get("waves_survived", _summary.get("wave", 0)))
	var grade := str(_summary.get("rank_grade", Rank.grade_for(_summary)))
	_summary["rank_grade"] = grade
	_subtitle.text = "Wave %d   ·   Rank %s   ·   %s" % [
		wave,
		grade,
		"Night stamped." if won else "The porch light went out.",
	]
	_seal.set_grade(grade)

	var acc_pct := int(_summary.get("accuracy_pct", int(round(float(_summary.get("accuracy", 0.0)) * 100.0))))
	_accuracy_value.text = "%d%%" % acc_pct
	_kills_value.text = str(int(_summary.get("total_kills", _summary.get("kills", 0))))
	_streak_value.text = str(int(_summary.get("longest_killstreak", _summary.get("best_streak", 0))))
	var mvp_name := str(_summary.get("mvp_weapon_name", ""))
	if mvp_name == "":
		mvp_name = Rank.weapon_display_name(str(_summary.get("mvp_weapon", "")), _db)
	_mvp_value.text = mvp_name
	_souls_value.text = str(int(_summary.get("souls_earned", _summary.get("souls", _summary.get("gold_earned", 0)))))


func _on_play_again() -> void:
	play_again_pressed.emit()
	if get_tree() != null and get_tree().current_scene != null:
		var path := get_tree().current_scene.scene_file_path
		if path.begins_with("res://scenes/comic_killcam/"):
			return
	if get_tree() != null:
		get_tree().reload_current_scene()


func _on_main_menu() -> void:
	main_menu_pressed.emit()
	if get_tree() != null and get_tree().current_scene != null:
		var path := get_tree().current_scene.scene_file_path
		if path.begins_with("res://scenes/comic_killcam/"):
			return
	if get_tree() != null:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
