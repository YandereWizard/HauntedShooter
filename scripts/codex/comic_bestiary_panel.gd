extends Control
class_name ComicBestiaryPanel

## Bold cartoon-comic Field Guide. Overlay a host with [method open]; the
## module never touches the title screen or the in-match HUD.

signal closed
signal page_changed(page: int, pages: int)
signal filter_changed(filter: String)

const ComicInkScript := preload("res://scripts/codex/comic_ink.gd")
const CatalogScript := preload("res://scripts/codex/bestiary_catalog.gd")
const ArtBankScript := preload("res://scripts/view/art_bank.gd")

var _db: ContentDB
var _tracker: RunStatsTracker
var _art: ArtBank
var _filter := "discovered"
var _page := 0
var _selected_id := ""
var _rows: Array = []
var _page_label: Label
var _count_label: Label
var _grid: GridContainer
var _detail: VBoxContainer
var _empty: Label
var _prev: Button
var _next: Button
var _filter_buttons: Dictionary = {}
var _card_nodes: Array[PanelContainer] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	ComicInkScript.fill_rect(self)
	_build()
	visible = false


func open(db: ContentDB, tracker: RunStatsTracker) -> void:
	_db = db
	_tracker = tracker
	if _art == null:
		_art = ArtBankScript.new()
		_art.load_all()
	visible = true
	_filter = "discovered"
	_page = 0
	_selected_id = ""
	_refresh()


func close() -> void:
	visible = false
	closed.emit()


func set_filter(filter: String) -> void:
	if filter not in CatalogScript.FILTERS:
		return
	_filter = filter
	_page = 0
	_selected_id = ""
	_refresh()
	filter_changed.emit(_filter)


func current_filter() -> String:
	return _filter


func current_page() -> int:
	return _page


func page_count() -> int:
	return int(CatalogScript.page_of(_rows, _page).get("pages", 1))


func visible_ids() -> Array[String]:
	var out: Array[String] = []
	var slice: Dictionary = CatalogScript.page_of(_rows, _page)
	for card in slice.get("cards", []):
		out.append(str(card.get("id", "")))
	return out


func filtered_count() -> int:
	return _rows.size()


func next_page() -> void:
	var pages := page_count()
	if _page + 1 < pages:
		_page += 1
		_refresh_page()
		page_changed.emit(_page, pages)


func prev_page() -> void:
	if _page > 0:
		_page -= 1
		_refresh_page()
		page_changed.emit(_page, page_count())


func select_entry(type_id: String) -> void:
	_selected_id = type_id
	_fill_detail()
	_paint_cards()


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.color = ComicInkScript.SCRIM
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	ComicInkScript.fill_rect(scrim)
	add_child(scrim)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 36.0
	sheet.offset_top = 24.0
	sheet.offset_right = -36.0
	sheet.offset_bottom = -24.0
	sheet.add_theme_stylebox_override("panel", ComicInkScript.paper_style(ComicInkScript.PAPER, 8, 22))
	add_child(sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	sheet.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	var title := ComicInkScript.shout_label("FIELD GUIDE", 46, ComicInkScript.CHERRY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_count_label = ComicInkScript.ink_label("0 discovered", 22, ComicInkScript.MUTED)
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_count_label)
	header.add_child(ComicInkScript.ink_button("Close", close, ComicInkScript.GOLD, 140, 48))

	var filters := HBoxContainer.new()
	filters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filters.add_theme_constant_override("separation", 10)
	column.add_child(filters)
	for filter_id in CatalogScript.FILTERS:
		var captured := str(filter_id)
		var caption := captured.capitalize()
		var button := ComicInkScript.ink_button(caption, func() -> void:
			set_filter(captured)
		, ComicInkScript.CREAM, 150, 44)
		filters.add_child(button)
		_filter_buttons[captured] = button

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

	_empty = ComicInkScript.wrap_label("No specimens yet — survive a night and the sketches fill in!", 24, ComicInkScript.MUTED)
	left.add_child(_empty)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	left.add_child(_grid)

	var detail_panel := PanelContainer.new()
	detail_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	detail_panel.custom_minimum_size = Vector2(520, 0)
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.add_theme_stylebox_override("panel", ComicInkScript.card_style(ComicInkScript.CREAM, false))
	body.add_child(detail_panel)
	_detail = VBoxContainer.new()
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_theme_constant_override("separation", 8)
	detail_panel.add_child(_detail)

	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	column.add_child(footer)
	_prev = ComicInkScript.ink_button("Prev", prev_page, ComicInkScript.TEAL, 140, 48)
	footer.add_child(_prev)
	_page_label = ComicInkScript.ink_label("Page 1 / 1", 22, ComicInkScript.INK)
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_page_label)
	_next = ComicInkScript.ink_button("Next", next_page, ComicInkScript.TEAL, 140, 48)
	footer.add_child(_next)


func _refresh() -> void:
	_rows = CatalogScript.entries(_db, _tracker, _filter)
	var discovered_n := 0
	if _tracker != null:
		discovered_n = _tracker.discovered_ids().size()
	var roster_n := CatalogScript.roster_ids(_db).size()
	_count_label.text = "%d / %d discovered" % [discovered_n, roster_n]
	_paint_filters()
	_refresh_page()


func _refresh_page() -> void:
	var slice: Dictionary = CatalogScript.page_of(_rows, _page)
	_page = int(slice.get("page", 0))
	var pages := int(slice.get("pages", 1))
	_page_label.text = "Page %d / %d" % [_page + 1, pages]
	_prev.disabled = _page <= 0
	_next.disabled = _page + 1 >= pages
	_rebuild_cards(slice.get("cards", []))
	var visible_ids: Array = []
	for card in slice.get("cards", []):
		visible_ids.append(str(card.get("id", "")))
	if (_selected_id == "" or _selected_id not in visible_ids) and not visible_ids.is_empty():
		_selected_id = str(visible_ids[0])
	_fill_detail()
	page_changed.emit(_page, pages)


func _rebuild_cards(cards: Array) -> void:
	for child in _grid.get_children():
		child.queue_free()
	_card_nodes.clear()
	_empty.visible = cards.is_empty()
	_grid.visible = not cards.is_empty()
	for row in cards:
		var card := _make_card(row)
		_grid.add_child(card)
		_card_nodes.append(card)


func _make_card(row: Dictionary) -> PanelContainer:
	var type_id := str(row.get("id", ""))
	var discovered := bool(row.get("discovered", false))
	var selected := type_id == _selected_id
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.custom_minimum_size = Vector2(250, 248)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ComicInkScript.card_style(ComicInkScript.CARD, selected))
	card.set_meta("enemy_id", type_id)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(_portrait_well(type_id, discovered, 132.0))
	var name := ComicInkScript.ink_label(str(row.get("display_name", type_id)) if discovered else "???", 20, ComicInkScript.INK)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.clip_text = true
	box.add_child(name)
	var badges := HBoxContainer.new()
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badges.alignment = BoxContainer.ALIGNMENT_CENTER
	badges.add_theme_constant_override("separation", 6)
	box.add_child(badges)
	if discovered:
		badges.add_child(ComicInkScript.badge("K.O. %d" % int(row.get("lifetime_kills", 0)), ComicInkScript.GOLD, 14))
		badges.add_child(ComicInkScript.badge("HP %d" % int(round(float(row.get("max_health", 0.0)))), ComicInkScript.CHERRY, 14))
		if bool(row.get("is_boss", false)):
			badges.add_child(ComicInkScript.badge("BOSS", ComicInkScript.PUMPKIN, 14))
		elif bool(row.get("is_spirit", false)):
			badges.add_child(ComicInkScript.badge("SPIRIT", ComicInkScript.TEAL, 14))
	else:
		badges.add_child(ComicInkScript.badge("LOCKED", ComicInkScript.LOCKED, 14))
	var captured_id := type_id
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_entry(captured_id)
	)
	return card


func _fill_detail() -> void:
	for child in _detail.get_children():
		child.queue_free()
	if _selected_id == "":
		_detail.add_child(ComicInkScript.wrap_label("Pick a card to read the field notes.", 22, ComicInkScript.MUTED))
		return
	var row := CatalogScript.entry_for(_selected_id, _db, _tracker)
	var discovered := bool(row.get("discovered", false))
	_detail.add_child(_portrait_well(_selected_id, discovered, 196.0))
	var title := ComicInkScript.shout_label(str(row.get("display_name", "")) if discovered else "UNKNOWN SPECIMEN", 32, ComicInkScript.PUMPKIN)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(title)
	if not discovered:
		_detail.add_child(ComicInkScript.wrap_label("Defeat this foe once and the Field Guide inks the page.", 20, ComicInkScript.MUTED))
		return
	var badges := HBoxContainer.new()
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badges.add_theme_constant_override("separation", 8)
	_detail.add_child(badges)
	badges.add_child(ComicInkScript.badge("HP %d" % int(round(float(row.get("max_health", 0.0)))), ComicInkScript.CHERRY, 16))
	if float(row.get("rind_health", 0.0)) > 0.0:
		badges.add_child(ComicInkScript.badge("RIND %d" % int(round(float(row.get("rind_health", 0.0)))), ComicInkScript.PUMPKIN, 16))
	badges.add_child(ComicInkScript.badge("SPD %d" % int(round(float(row.get("move_speed", 0.0)))), ComicInkScript.TEAL, 16))
	var armor := float(row.get("armor", 0.0))
	if armor > 0.0:
		badges.add_child(ComicInkScript.badge("ARM %d%%" % int(round(armor * 100.0)), ComicInkScript.VIOLET, 16))
	badges.add_child(ComicInkScript.badge("GOLD %d" % int(row.get("coin_reward", 0)), ComicInkScript.GOLD, 16))
	_detail.add_child(ComicInkScript.wrap_label(str(row.get("blurb", "")), 20, ComicInkScript.INK))
	_detail.add_child(ComicInkScript.ink_label("WEAKNESS", 16, ComicInkScript.CHERRY))
	_detail.add_child(ComicInkScript.wrap_label(str(row.get("tip", "")), 20, ComicInkScript.INK))
	_detail.add_child(ComicInkScript.wrap_label(str(row.get("debut", "")), 18, ComicInkScript.MUTED))
	_detail.add_child(ComicInkScript.ink_label("This run %d   ·   Lifetime %d" % [int(row.get("run_kills", 0)), int(row.get("lifetime_kills", 0))], 18, ComicInkScript.MUTED))


func _paint_cards() -> void:
	for card in _card_nodes:
		if not is_instance_valid(card):
			continue
		var type_id := str(card.get_meta("enemy_id", ""))
		card.add_theme_stylebox_override("panel", ComicInkScript.card_style(ComicInkScript.CARD, type_id == _selected_id))


func _paint_filters() -> void:
	for filter_id in _filter_buttons.keys():
		var button: Button = _filter_buttons[filter_id]
		var fill := ComicInkScript.GOLD if str(filter_id) == _filter else ComicInkScript.CREAM
		button.add_theme_stylebox_override("normal", ComicInkScript.badge_style(fill))


func _portrait_well(type_id: String, discovered: bool, height: float) -> PanelContainer:
	var well := PanelContainer.new()
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.custom_minimum_size = Vector2(0, height)
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := ComicInkScript.badge_style(Color("2A1C16") if discovered else Color("3A2C22"))
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	well.add_theme_stylebox_override("panel", style)
	var portrait := TextureRect.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = _portrait(type_id) if discovered else null
	portrait.modulate = Color.WHITE if discovered else Color(0.45, 0.38, 0.32, 0.9)
	well.add_child(portrait)
	return well


func _portrait(type_id: String) -> Texture2D:
	if _art == null:
		return null
	return _art.portrait(type_id)
