extends Control
class_name BossRushGauntletBoard

## Visual-first comic Boss Rush ladder, split HUD, fight panel, and perk draft.

signal perk_chosen(perk_id: String)
signal start_requested
signal dash_requested
signal fire_requested

const Catalog := preload("res://scripts/bossrush/boss_rush_catalog.gd")
const ControllerScript := preload("res://scripts/bossrush/boss_rush_controller.gd")
const Ink := preload("res://scripts/bossrush/boss_rush_ink.gd")
const ComicInk := preload("res://scripts/codex/comic_ink.gd")
const PortraitScript := preload("res://scripts/bossrush/boss_portrait.gd")
const PerkCardScript := preload("res://scripts/bossrush/perk_draft_card.gd")

var controller: BossRushController

var _portraits: Array[Control] = []
var _perk_cards: Array[Control] = []
var _timer_label: Label
var _split_label: Label
var _delta_label: Label
var _medal_label: Label
var _pb_label: Label
var _boss_label: Label
var _hp_label: Label
var _status_label: Label
var _fight_panel: Control
var _draft_row: HBoxContainer
var _banner: Label
var _start_button: Button
var _arena: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	ComicInk.fill_rect(self)
	_build()
	set_process(true)


func bind(rush: BossRushController) -> void:
	controller = rush
	refresh()


func refresh() -> void:
	if controller == null:
		return
	_refresh_ladder()
	_refresh_hud()
	_refresh_stage()


func visible_perk_ids() -> Array[String]:
	var out: Array[String] = []
	for card in _perk_cards:
		if card.visible:
			out.append(str(card.get("perk_id")))
	return out


func portrait_count() -> int:
	return _portraits.size()


func _process(_delta: float) -> void:
	if controller == null:
		return
	if controller.phase == ControllerScript.Phase.FIGHTING:
		_refresh_hud()
		if _arena != null:
			_arena.queue_redraw()


func _build() -> void:
	var night := ColorRect.new()
	night.color = Ink.NIGHT
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ComicInk.fill_rect(night)
	add_child(night)

	var paper := _PaperBackdrop.new()
	ComicInk.fill_rect(paper)
	add_child(paper)

	var root := MarginContainer.new()
	ComicInk.fill_rect(root)
	root.add_theme_constant_override("margin_left", 22)
	root.add_theme_constant_override("margin_right", 22)
	root.add_theme_constant_override("margin_top", 14)
	root.add_theme_constant_override("margin_bottom", 14)
	add_child(root)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	root.add_child(column)

	column.add_child(_build_header())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	column.add_child(body)

	body.add_child(_build_ladder())
	body.add_child(_build_stage())


func _build_header() -> Control:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ComicInk.paper_style(Ink.PAPER, 8, 18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	bar.add_child(row)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(titles)
	titles.add_child(ComicInk.shout_label("HAUNTED BOSS RUSH", 36, Ink.CHERRY))
	titles.add_child(ComicInk.ink_label("COMIC TIME-ATTACK GAUNTLET  ·  FIVE BOSSES  ·  ONE INK CLOCK", 16, ComicInk.MUTED))

	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 10)
	row.add_child(hud)
	_timer_label = _hud_stamp(hud, "TOTAL", "0:00.00", Ink.GOLD)
	_split_label = _hud_stamp(hud, "SPLIT", "0:00.00", Ink.TEAL)
	_delta_label = _hud_stamp(hud, "VS PB", "--", Ink.CREAM)
	_medal_label = _hud_stamp(hud, "MEDAL", "—", Ink.PUMPKIN)
	_pb_label = _hud_stamp(hud, "BEST", "NO PB", Ink.CREAM)
	_start_button = ComicInk.ink_button("START RUN", func() -> void:
		start_requested.emit()
	, Ink.GOLD, 170, 64)
	row.add_child(_start_button)
	return bar


func _hud_stamp(parent: Control, caption: String, value: String, fill: Color) -> Label:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(132, 64)
	box.add_theme_stylebox_override("panel", ComicInk.stamp_style(fill))
	parent.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	box.add_child(col)
	var cap := ComicInk.ink_label(caption, 13, ComicInk.MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cap)
	var label := ComicInk.ink_label(value, 22, Ink.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(label)
	return label


func _build_ladder() -> Control:
	var sheet := PanelContainer.new()
	sheet.custom_minimum_size = Vector2(340, 0)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.add_theme_stylebox_override("panel", ComicInk.paper_style(Ink.PAPER, 8, 18))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	sheet.add_child(col)
	col.add_child(ComicInk.shout_label("GAUNTLET LADDER", 26, Ink.PUMPKIN))
	col.add_child(ComicInk.ink_label("GREEN ahead of PB  ·  RED behind  ·  crown = no-hit", 14, ComicInk.MUTED))
	for i in Catalog.STAGE_COUNT:
		var portrait: Control = PortraitScript.new()
		portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
		portrait.custom_minimum_size = Vector2(320, 118)
		col.add_child(portrait)
		_portraits.append(portrait)
	return sheet


func _build_stage() -> Control:
	var sheet := PanelContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.add_theme_stylebox_override("panel", ComicInk.paper_style(Ink.CREAM, 8, 18))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	sheet.add_child(col)

	_banner = ComicInk.shout_label("INK THE CLOCK", 32, Ink.CHERRY)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_banner)

	_fight_panel = Control.new()
	_fight_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fight_panel.custom_minimum_size = Vector2(0, 360)
	col.add_child(_fight_panel)

	_arena = _Arena.new()
	_arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arena.mouse_filter = Control.MOUSE_FILTER_STOP
	_arena.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			fire_requested.emit()
	)
	_fight_panel.add_child(_arena)

	_boss_label = ComicInk.shout_label("", 30, Ink.PUMPKIN)
	_boss_label.position = Vector2(24, 16)
	_fight_panel.add_child(_boss_label)
	_hp_label = ComicInk.ink_label("", 20, Ink.INK)
	_hp_label.position = Vector2(24, 56)
	_fight_panel.add_child(_hp_label)
	_status_label = ComicInk.ink_label("Click the panel to fire. SPACE dashes.", 18, ComicInk.MUTED)
	_status_label.position = Vector2(24, 84)
	_fight_panel.add_child(_status_label)

	_draft_row = HBoxContainer.new()
	_draft_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_draft_row.add_theme_constant_override("separation", 18)
	_draft_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_draft_row.visible = false
	col.add_child(_draft_row)
	for _i in Catalog.DRAFT_SIZE:
		var card: Control = PerkCardScript.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.picked.connect(_on_perk_picked)
		_draft_row.add_child(card)
		_perk_cards.append(card)
	return sheet


func _refresh_ladder() -> void:
	for i in _portraits.size():
		var boss := Catalog.boss_at(i)
		var state := "locked"
		var split_text := "PB %s" % (controller.format_time(controller.pb_stage_split(i)) if controller.pb_stage_split(i) > 0.0 else "--:--.--")
		var tone := "NONE"
		var crowned := false
		if i < controller.stage_splits.size():
			state = "cleared"
			split_text = "%s  %s" % [controller.format_time(controller.stage_splits[i]), controller.format_delta(controller.split_delta(i)) if controller.has_personal_best() else ""]
			tone = controller.split_tone(i)
			crowned = i < controller.crowns.size() and controller.crowns[i]
		elif controller.phase == ControllerScript.Phase.FIGHTING and i == controller.stage_index:
			state = "current"
			split_text = controller.format_time(controller.stage_elapsed)
			tone = controller.live_split_tone()
		elif controller.phase == ControllerScript.Phase.PERK_DRAFT and i == controller.stage_index:
			state = "draft"
			if i < controller.stage_splits.size():
				state = "cleared"
		_portraits[i].call("bind", {
			"id": str(boss.get("id", "")),
			"name": str(boss.get("name", "")),
			"stage": i + 1,
			"state": state,
			"split_text": split_text.strip_edges(),
			"tone": tone,
			"crowned": crowned,
			"selected": i == controller.stage_index,
		})


func _refresh_hud() -> void:
	_timer_label.text = controller.format_time(controller.elapsed)
	_split_label.text = controller.format_time(controller.stage_elapsed)
	var tone := controller.live_split_tone()
	if controller.phase == ControllerScript.Phase.PERK_DRAFT and not controller.stage_splits.is_empty():
		tone = controller.split_tone(controller.stage_splits.size() - 1)
		_delta_label.text = controller.format_delta(controller.split_delta(controller.stage_splits.size() - 1)) if controller.has_personal_best() else "FIRST"
	elif tone == "NONE":
		_delta_label.text = "NO PB" if not controller.has_personal_best() else controller.format_delta(controller.live_split_delta())
	else:
		_delta_label.text = controller.format_delta(controller.live_split_delta())
	_delta_label.add_theme_color_override("font_color", Ink.tone_color(tone) if tone != "NONE" else Ink.INK)
	var medal := controller.last_medal
	if medal == "":
		medal = str(controller.records.get("best_medal", ""))
	_medal_label.text = medal if medal != "" else "—"
	var pb := float(controller.records.get("pb_total", -1.0))
	_pb_label.text = controller.format_time(pb) if pb > 0.0 else "NO PB"
	_start_button.visible = controller.phase == ControllerScript.Phase.IDLE or controller.phase == ControllerScript.Phase.VICTORY or controller.phase == ControllerScript.Phase.DEFEAT


func _refresh_stage() -> void:
	var drafting := controller.phase == ControllerScript.Phase.PERK_DRAFT
	_draft_row.visible = drafting
	_fight_panel.visible = not drafting
	if drafting:
		_banner.text = "PICK A COMIC PERK!"
		var cards := controller.draft_cards()
		for i in _perk_cards.size():
			if i < cards.size():
				_perk_cards[i].visible = true
				_perk_cards[i].call("bind", cards[i])
			else:
				_perk_cards[i].visible = false
		return
	for card in _perk_cards:
		card.visible = false
	if controller.phase == ControllerScript.Phase.IDLE:
		_banner.text = "FIVE BOSSES. ONE CLOCK."
		_boss_label.text = "THE LADDER IS WAITING"
		_hp_label.text = "Start a run to ink the first split."
		_status_label.text = "No-hit crowns, PB splits, and a perk after every boss."
	elif controller.phase == ControllerScript.Phase.VICTORY:
		_banner.text = "GAUNTLET CLEARED!"
		_boss_label.text = controller.last_medal if controller.last_medal != "" else "CLEAR"
		_hp_label.text = "Total %s   Crowns %d / 5" % [controller.format_time(controller.last_total), controller.crown_count()]
		_status_label.text = "Personal Best saved to the ink ledger."
	elif controller.phase == ControllerScript.Phase.DEFEAT:
		_banner.text = "THE INK RAN DRY"
		_boss_label.text = controller.boss_name()
		_hp_label.text = "Down on stage %d" % (controller.stage_index + 1)
		_status_label.text = "Start again and chase the GREEN splits."
	else:
		_banner.text = str(controller.current_boss().get("title", "BOSS FIGHT"))
		_boss_label.text = controller.boss_name()
		_hp_label.text = "BOSS %d / %d    YOU %d HP%s" % [
			int(ceil(controller.boss_hp)),
			int(ceil(controller.boss_max_hp)),
			int(ceil(controller.player_hp)),
			("  +%d SHIELD" % int(controller.player_shield)) if controller.player_shield > 0.0 else "",
		]
		_status_label.text = "Click the panel to fire. SPACE dashes when Turbo Dash is inked."
	if _arena != null:
		_arena.set("boss_id", controller.boss_id() if controller.phase == ControllerScript.Phase.FIGHTING else "")
		_arena.set("boss_ratio", 0.0 if controller.boss_max_hp <= 0.0 else controller.boss_hp / controller.boss_max_hp)
		_arena.set("player_ratio", 0.0 if controller.player_max_hp <= 0.0 else controller.player_hp / controller.player_max_hp)
		_arena.queue_redraw()


func _on_perk_picked(perk_id: String) -> void:
	perk_chosen.emit(perk_id)


class _PaperBackdrop extends Control:
	const InkScript := preload("res://scripts/bossrush/boss_rush_ink.gd")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("2A1C30"), true)
		InkScript.draw_halftone(self, Rect2(Vector2.ZERO, size), Color(0.96, 0.78, 0.42, 0.10), 16.0)
		draw_rect(Rect2(Vector2(18, 18), size - Vector2(36, 36)), InkScript.INK, false, 8.0)


class _Arena extends Control:
	const InkScript := preload("res://scripts/bossrush/boss_rush_ink.gd")

	var boss_id := ""
	var boss_ratio := 1.0
	var player_ratio := 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color("F3D48A"), true)
		InkScript.draw_halftone(self, rect, Color(0.10, 0.06, 0.04, 0.12), 13.0)
		draw_rect(rect, InkScript.INK, false, 6.0)
		var hill := PackedVector2Array([
			Vector2(0, size.y * 0.72),
			Vector2(size.x * 0.35, size.y * 0.58),
			Vector2(size.x, size.y * 0.70),
			Vector2(size.x, size.y),
			Vector2(0, size.y),
		])
		draw_colored_polygon(hill, Color("7CB35A"))
		draw_polyline(hill, InkScript.INK, 5.0, true)
		if boss_id != "":
			InkScript.draw_boss(self, boss_id, Vector2(size.x * 0.68, size.y * 0.46), minf(size.x, size.y) * 0.22)
		_bar(Vector2(size.x * 0.42, size.y * 0.78), Vector2(size.x * 0.50, 22.0), boss_ratio, InkScript.CHERRY)
		_bar(Vector2(40, size.y * 0.78), Vector2(size.x * 0.28, 22.0), player_ratio, InkScript.TEAL)
		draw_circle(Vector2(size.x * 0.22, size.y * 0.52), 36.0, InkScript.INK)
		draw_circle(Vector2(size.x * 0.22, size.y * 0.52), 28.0, Color("F4E2C4"))
		draw_rect(Rect2(Vector2(size.x * 0.22 - 10, size.y * 0.52 + 20), Vector2(20, 34)), Color("3A6EA5"), true)

	func _bar(at: Vector2, bar_size: Vector2, ratio: float, fill: Color) -> void:
		draw_rect(Rect2(at, bar_size), InkScript.INK, true)
		var inner := Rect2(at + Vector2(3, 3), Vector2((bar_size.x - 6.0) * clampf(ratio, 0.0, 1.0), bar_size.y - 6.0))
		draw_rect(inner, fill, true)
