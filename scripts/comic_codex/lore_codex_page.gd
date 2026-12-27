extends Control
class_name LoreCodexPage

## ISSUE #1 field guide. Tabs filter Monsters, Hunters, and Haunted Maps.
## Kill counts unlock pages; locked cards keep the punchy portrait frame.

signal closed
signal tab_changed(tab: String)
signal entry_selected(tab: String, entry_id: String)

const Ink := preload("res://scripts/comic_codex/comic_codex_ink.gd")
const Catalog := preload("res://scripts/comic_codex/lore_catalog.gd")
const ProgressScript := preload("res://scripts/comic_codex/lore_progress.gd")
const PanelArt := preload("res://scripts/comic_codex/comic_panel_art.gd")

var _progress: LoreProgress
var _tab := "monsters"
var _selected_id := ""
var _unlocked_only := false
var _count_label: Label
var _grid: GridContainer
var _detail: VBoxContainer
var _empty: Label
var _tab_buttons: Dictionary = {}
var _card_nodes: Array[PanelContainer] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	_build()
	visible = false


func open(progress: LoreProgress = null) -> void:
	_progress = progress if progress != null else ProgressScript.new()
	visible = true
	_tab = "monsters"
	_selected_id = ""
	_refresh()


func close() -> void:
	visible = false
	closed.emit()


func set_tab(tab: String) -> void:
	if tab not in Catalog.TABS:
		return
	_tab = tab
	_selected_id = ""
	_refresh()
	tab_changed.emit(_tab)


func current_tab() -> String:
	return _tab


func set_unlocked_only(enabled: bool) -> void:
	_unlocked_only = enabled
	_refresh()


func filtered_ids() -> Array[String]:
	if _progress == null:
		return Catalog.ids_for(_tab)
	return _progress.filtered_ids(_tab, _unlocked_only)


func filtered_count() -> int:
	return filtered_ids().size()


func unlocked_count() -> int:
	if _progress == null:
		return 0
	return _progress.unlocked_ids(_tab).size()


func select_entry(entry_id: String) -> void:
	_selected_id = entry_id
	_fill_detail()
	_paint_cards()
	entry_selected.emit(_tab, entry_id)


func selected_id() -> String:
	return _selected_id


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.color = Ink.SCRIM
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(scrim)
	add_child(scrim)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 36.0
	sheet.offset_top = 24.0
	sheet.offset_right = -36.0
	sheet.offset_bottom = -24.0
	sheet.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 8, 22))
	add_child(sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	sheet.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	var title := Ink.shout_label(Catalog.ISSUE_TITLE, 34, Ink.CHERRY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_count_label = Ink.ink_label("0 unlocked", 22, Ink.MUTED)
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_count_label)
	header.add_child(Ink.ink_button("Close", close, Ink.GOLD, 140, 48))

	var tabs := HBoxContainer.new()
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.add_theme_constant_override("separation", 10)
	column.add_child(tabs)
	for tab_id in Catalog.TABS:
		var captured := str(tab_id)
		var button := Ink.ink_button(Catalog.tab_label(captured), func() -> void:
			set_tab(captured)
		, Ink.CREAM, 200, 46)
		tabs.add_child(button)
		_tab_buttons[captured] = button

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	column.add_child(body)

	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.35
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)

	_empty = Ink.wrap_label("No pages match this tab yet.", 24, Ink.MUTED)
	left.add_child(_empty)

	var scroll := ScrollContainer.new()
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_grid)

	var detail_panel := PanelContainer.new()
	detail_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	detail_panel.custom_minimum_size = Vector2(520, 0)
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.add_theme_stylebox_override("panel", Ink.card_style(Ink.CREAM, false))
	body.add_child(detail_panel)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_panel.add_child(detail_scroll)
	_detail = VBoxContainer.new()
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 8)
	detail_scroll.add_child(_detail)


func _refresh() -> void:
	var ids := filtered_ids()
	var unlocked_n := unlocked_count()
	var roster_n := Catalog.ids_for(_tab).size()
	_count_label.text = "%d / %d unlocked" % [unlocked_n, roster_n]
	_paint_tabs()
	_rebuild_cards(ids)
	if (_selected_id == "" or _selected_id not in ids) and not ids.is_empty():
		_selected_id = str(ids[0])
	_fill_detail()


func _rebuild_cards(ids: Array[String]) -> void:
	for child in _grid.get_children():
		child.queue_free()
	_card_nodes.clear()
	_empty.visible = ids.is_empty()
	_grid.visible = not ids.is_empty()
	for entry_id in ids:
		var card := _make_card(entry_id)
		_grid.add_child(card)
		_card_nodes.append(card)


func _make_card(entry_id: String) -> PanelContainer:
	var unlocked := _progress != null and _progress.is_unlocked(_tab, entry_id)
	var row := Catalog.entry(_tab, entry_id)
	var selected := entry_id == _selected_id
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.custom_minimum_size = Vector2(220, 188)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", Ink.card_style(Ink.CARD, selected))
	card.set_meta("entry_id", entry_id)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(_portrait_well(entry_id, unlocked, 96.0, false))
	var name := Ink.ink_label(str(row.get("name", entry_id)) if unlocked else "???", 20, Ink.INK)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.clip_text = true
	box.add_child(name)
	var badges := HBoxContainer.new()
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badges.alignment = BoxContainer.ALIGNMENT_CENTER
	badges.add_theme_constant_override("separation", 6)
	box.add_child(badges)
	if unlocked:
		badges.add_child(Ink.badge(str(row.get("kicker", "")), Ink.GOLD, 14))
		if _tab == "monsters":
			badges.add_child(Ink.badge("K.O. %d" % _progress.kill_count(entry_id), Ink.CHERRY, 14))
	else:
		var need := Catalog.unlock_kills(_tab, entry_id)
		var have := _progress.progress_for(_tab, entry_id) if _progress != null else 0
		badges.add_child(Ink.badge("LOCKED %d/%d" % [have, need], Ink.LOCKED, 14))
	var captured := entry_id
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_entry(captured)
	)
	return card


func _fill_detail() -> void:
	for child in _detail.get_children():
		child.queue_free()
	if _selected_id == "":
		_detail.add_child(Ink.wrap_label("Pick a portrait to ink the field notes.", 22, Ink.MUTED))
		return
	var unlocked := _progress != null and _progress.is_unlocked(_tab, _selected_id)
	var row := Catalog.entry(_tab, _selected_id)
	_detail.add_child(_portrait_well(_selected_id, unlocked, 188.0, false))
	var title := Ink.shout_label(str(row.get("name", "")) if unlocked else "LOCKED PAGE", 30, Ink.PUMPKIN)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(title)
	if not unlocked:
		var need := Catalog.unlock_kills(_tab, _selected_id)
		var have := _progress.progress_for(_tab, _selected_id) if _progress != null else 0
		_detail.add_child(Ink.wrap_label("Keep fighting. This page inks at %d kills (%d so far)." % [need, have], 20, Ink.MUTED))
		return
	_detail.add_child(Ink.badge(str(row.get("kicker", "")), Ink.GOLD, 16))
	_detail.add_child(Ink.wrap_label(str(row.get("blurb", "")), 20, Ink.INK))
	var hazard := "WEAKNESS" if _tab == "monsters" else "WATCH OUT"
	_detail.add_child(_callout(hazard, str(row.get("weakness", "")), Ink.CHERRY))
	_detail.add_child(_callout("TIP", str(row.get("tip", "")), Ink.TEAL))
	if _tab == "monsters" and _progress != null:
		_detail.add_child(Ink.ink_label("Lifetime K.O.  %d" % _progress.kill_count(_selected_id), 18, Ink.INK))
	elif _progress != null:
		_detail.add_child(Ink.ink_label("Unlock progress  %d squad K.O." % _progress.total_kills(), 18, Ink.INK))


func _callout(title: String, body: String, fill: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", Ink.callout_style(Ink.CREAM))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(Ink.ink_label(title, 18, fill.darkened(0.35)))
	box.add_child(Ink.wrap_label(body, 18, Ink.INK))
	return panel


func _paint_cards() -> void:
	for card in _card_nodes:
		if not is_instance_valid(card):
			continue
		var entry_id := str(card.get_meta("entry_id", ""))
		card.add_theme_stylebox_override("panel", Ink.card_style(Ink.CARD, entry_id == _selected_id))


func _paint_tabs() -> void:
	for tab_id in _tab_buttons.keys():
		var button: Button = _tab_buttons[tab_id]
		var fill := Ink.GOLD if str(tab_id) == _tab else Ink.CREAM
		button.add_theme_stylebox_override("normal", Ink.badge_style(fill))


func _portrait_well(entry_id: String, unlocked: bool, height: float, _expand: bool = false) -> PanelContainer:
	var well := PanelContainer.new()
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.custom_minimum_size = Vector2(0, height)
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	well.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var style := Ink.badge_style(Color("2A1C16") if unlocked else Color("3A2C22"))
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	well.add_theme_stylebox_override("panel", style)
	var art: Control = PanelArt.new()
	art.custom_minimum_size = Vector2(0, height - 12.0)
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	well.add_child(art)
	if art.has_method("show_portrait"):
		art.call("show_portrait", _tab, entry_id, not unlocked)
	return well
