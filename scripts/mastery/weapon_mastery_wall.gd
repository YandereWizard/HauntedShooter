extends Control
class_name WeaponMasteryWall

## Comic Armory Trophy Wall. Weapon cards, kill-milestone progress, stamped
## badges, and one-click skin preview / equip. Does not touch the HUD or menu.

signal weapon_selected(weapon_id: String)
signal qa_kills_requested(weapon_id: String, count: int)

const TrackerScript := preload("res://scripts/mastery/weapon_mastery_tracker.gd")
const PaletteScript := preload("res://scripts/mastery/comic_mastery_palette.gd")
const PegboardScript := preload("res://scripts/mastery/comic_pegboard.gd")
const ProgressScript := preload("res://scripts/mastery/comic_progress_bar.gd")
const StampScript := preload("res://scripts/mastery/comic_stamp_badge.gd")
const IconsScript := preload("res://scripts/view/weapon_icons.gd")

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const CREAM := Color("FFF4D6")
const CARD := Color("FFF8E6")
const GOLD := Color("F5C542")
const CHERRY := Color("E23D3D")
const TEAL := Color("2EC4B6")
const MUTED := Color("6B4A28")

var tracker: WeaponMasteryTracker
var show_qa := false
var selected_id := ""
var preview_tier := 0

var _grid: GridContainer
var _detail_name: Label
var _detail_stats: Label
var _detail_icon: TextureRect
var _detail_bar: ComicProgressBar
var _detail_status: Label
var _cards: Dictionary = {}
var _qa_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if tracker == null:
		tracker = TrackerScript.new()
	_build()
	refresh()
	_fit_to_viewport()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_to_viewport()


func _fit_to_viewport() -> void:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x < 8.0 or viewport_size.y < 8.0:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO


func bind(next_tracker: WeaponMasteryTracker) -> void:
	tracker = next_tracker
	if tracker != null:
		if not tracker.kill_recorded.is_connected(_on_kill_recorded):
			tracker.kill_recorded.connect(_on_kill_recorded)
		if not tracker.tier_unlocked.is_connected(_on_tier_unlocked):
			tracker.tier_unlocked.connect(_on_tier_unlocked)
		if not tracker.skin_equipped.is_connected(_on_skin_equipped):
			tracker.skin_equipped.connect(_on_skin_equipped)
	if is_inside_tree() and _grid != null:
		refresh()


func set_qa_visible(enabled: bool) -> void:
	show_qa = enabled
	var row := find_child("QaRow", true, false)
	if row != null:
		row.visible = enabled


func select_weapon(weapon_id: String) -> void:
	selected_id = weapon_id
	preview_tier = tracker.equipped_skin(weapon_id) if tracker != null else 0
	weapon_selected.emit(weapon_id)
	_refresh_detail()
	_refresh_selection()


func preview_skin(weapon_id: String, tier_index: int) -> void:
	if tracker == null:
		return
	if not tracker.is_tier_unlocked(weapon_id, tier_index):
		return
	selected_id = weapon_id
	preview_tier = tier_index
	_apply_icon_skin(_card_icon(weapon_id), weapon_id, tier_index)
	_refresh_detail()
	_refresh_selection()


func equip_preview() -> bool:
	if tracker == null or selected_id == "":
		return false
	return tracker.equip_skin(selected_id, preview_tier)


func unequip_selected() -> bool:
	if tracker == null or selected_id == "":
		return false
	preview_tier = 0
	return tracker.unequip_skin(selected_id)


func add_qa_kills(count: int = 25) -> void:
	if tracker == null:
		return
	var weapon_id := selected_id
	if weapon_id == "":
		weapon_id = _first_weapon_id()
	if weapon_id == "":
		return
	tracker.add_kills(weapon_id, count)
	qa_kills_requested.emit(weapon_id, count)


func card_count() -> int:
	return _cards.size()


func visible_weapon_ids() -> Array[String]:
	var ids: Array[String] = []
	for weapon_id in _cards.keys():
		ids.append(str(weapon_id))
	ids.sort()
	return ids


func refresh() -> void:
	if tracker == null or _grid == null:
		return
	if selected_id == "" or not tracker.has_weapon(selected_id):
		selected_id = _first_weapon_id()
		preview_tier = tracker.equipped_skin(selected_id) if selected_id != "" else 0
	_rebuild_cards()
	_refresh_detail()
	_refresh_selection()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var cork := ColorRect.new()
	cork.name = "CorkFill"
	cork.color = Color("C9843A")
	cork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cork)
	var board: Control = PegboardScript.new()
	board.name = "Pegboard"
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(board)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 44)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	root.add_child(_banner())
	root.add_child(_qa_row())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	body.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	body.add_child(_detail_panel())


func _banner() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper_style(CREAM, 8, 16))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(titles)
	titles.add_child(_shout("ARMORY MASTERY TROPHY WALL", 32, CHERRY))
	titles.add_child(_ink_label("Stamp a gun. Unlock a comic skin. Hang the badge.", 16, INK))
	var burst := _badge("KILL MILESTONES", GOLD, 16)
	row.add_child(burst)
	return panel


func _qa_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "QaRow"
	row.add_theme_constant_override("separation", 10)
	row.visible = show_qa
	_qa_label = _ink_label("QA: selected gun", 16, INK)
	var qa_chip := PanelContainer.new()
	qa_chip.add_theme_stylebox_override("panel", _paper_style(CREAM, 4, 10))
	qa_chip.add_child(_qa_label)
	row.add_child(qa_chip)
	row.add_child(_ink_button("+25 Kills", _on_qa_kills, GOLD, 160, 44))
	row.add_child(_ink_button("Preview Skin", _on_preview_next, TEAL, 160, 44))
	row.add_child(_ink_button("Equip Skin", _on_equip, CHERRY, 150, 44))
	row.add_child(_ink_button("Unequip", _on_unequip, PAPER, 130, 44))
	return row


func _detail_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340, 0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _paper_style(CARD, 7, 16))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(_shout("SKIN PREVIEW", 24, INK))
	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(260, 180)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_detail_icon)
	_detail_name = _ink_label("Select a gun", 22, INK)
	_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_detail_name)
	_detail_stats = _ink_label("", 15, MUTED)
	_detail_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_stats)
	_detail_bar = ProgressScript.new()
	_detail_bar.custom_minimum_size = Vector2(280, 24)
	box.add_child(_detail_bar)
	_detail_status = _ink_label("", 16, INK)
	_detail_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_status)
	box.add_child(_ink_button("Equip Preview", _on_equip, GOLD, 280, 46))
	box.add_child(_ink_button("Factory Ink", _on_unequip, PAPER, 280, 42))
	return panel


func _rebuild_cards() -> void:
	for child in _grid.get_children():
		child.queue_free()
	_cards.clear()
	if tracker == null:
		return
	for row in tracker.roster:
		var weapon_id := str(row.get("id", ""))
		if weapon_id == "":
			continue
		var card := _make_card(weapon_id)
		_grid.add_child(card)
		_cards[weapon_id] = card


func _make_card(weapon_id: String) -> PanelContainer:
	var record := tracker.record_for(weapon_id)
	var unlocked := int(record.get("unlocked_tier", 0))
	var equipped := int(record.get("equipped_skin", 0))
	var shown := preview_tier if weapon_id == selected_id else equipped
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(250, 176)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel", _card_style(weapon_id == selected_id))
	panel.gui_input.connect(_on_card_input.bind(weapon_id))

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)

	var icon := TextureRect.new()
	icon.name = "GunIcon"
	icon.texture = IconsScript.texture(weapon_id)
	icon.custom_minimum_size = Vector2(56, 56)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_icon_skin(icon, weapon_id, shown)
	top.add_child(icon)

	var meta := VBoxContainer.new()
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(meta)
	var title := _ink_label(tracker.display_name(weapon_id), 14, INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	meta.add_child(title)
	meta.add_child(_ink_label("%d kills" % int(record.get("kills", 0)), 14, MUTED))
	var tier_label := TrackerScript.tier_name(unlocked) if unlocked > 0 else "Unstamped"
	meta.add_child(_badge(tier_label, PaletteScript.stamp_fill(unlocked), 12))

	var stamps := HBoxContainer.new()
	stamps.add_theme_constant_override("separation", 4)
	stamps.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(stamps)
	for tier_index in range(1, 5):
		var stamp: Control = StampScript.new()
		stamp.custom_minimum_size = Vector2(36, 36)
		stamp.call(
			"configure",
			PaletteScript.stamp_label(tier_index),
			PaletteScript.stamp_fill(tier_index),
			unlocked >= tier_index,
			-10.0 + float(tier_index) * 4.0
		)
		stamps.add_child(stamp)

	var bar: ComicProgressBar = ProgressScript.new()
	bar.custom_minimum_size = Vector2(220, 16)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var next_kills := tracker.next_tier_kills(weapon_id)
	var caption := "MAX CHROME" if unlocked >= 4 else "%d / %d" % [int(record.get("kills", 0)), next_kills]
	bar.set_progress(tracker.progress_ratio(weapon_id), PaletteScript.stamp_fill(maxi(unlocked, 1)), caption)
	box.add_child(bar)

	var skins := HBoxContainer.new()
	skins.add_theme_constant_override("separation", 4)
	box.add_child(skins)
	for tier_index in range(1, 5):
		var chip := _ink_button(
			PaletteScript.stamp_label(tier_index).substr(0, 1),
			_on_preview_chip.bind(weapon_id, tier_index),
			PaletteScript.stamp_fill(tier_index),
			32,
			24
		)
		chip.disabled = unlocked < tier_index
		chip.tooltip_text = TrackerScript.tier_name(tier_index)
		skins.add_child(chip)
	var equip := _ink_button("Equip", _on_equip_card.bind(weapon_id), GOLD, 64, 24)
	equip.disabled = unlocked <= 0
	skins.add_child(equip)
	return panel


func _refresh_detail() -> void:
	if tracker == null or selected_id == "":
		return
	var record := tracker.record_for(selected_id)
	_detail_name.text = tracker.display_name(selected_id)
	_detail_icon.texture = IconsScript.texture(selected_id)
	_apply_icon_skin(_detail_icon, selected_id, preview_tier)
	_detail_stats.text = "Kills %d   Crits %d\nBosses %d   Waves %d" % [
		int(record.get("kills", 0)),
		int(record.get("crits", 0)),
		int(record.get("boss_kills", 0)),
		int(record.get("waves_cleared", 0)),
	]
	var unlocked := int(record.get("unlocked_tier", 0))
	var caption := "MAX CHROME" if unlocked >= 4 else "%d / %d to %s" % [
		int(record.get("kills", 0)),
		tracker.next_tier_kills(selected_id),
		TrackerScript.tier_name(tracker.next_tier_index(selected_id)),
	]
	_detail_bar.set_progress(tracker.progress_ratio(selected_id), PaletteScript.stamp_fill(maxi(preview_tier, 1)), caption)
	var equipped := int(record.get("equipped_skin", 0))
	_detail_status.text = "Preview: %s\nEquipped: %s" % [
		PaletteScript.palette_for(preview_tier).get("tier_name", "Factory Ink"),
		PaletteScript.palette_for(equipped).get("tier_name", "Factory Ink"),
	]
	if _qa_label != null:
		_qa_label.text = "QA: %s" % tracker.display_name(selected_id)


func _refresh_selection() -> void:
	for weapon_id in _cards.keys():
		var card: PanelContainer = _cards[weapon_id]
		card.add_theme_stylebox_override("panel", _card_style(str(weapon_id) == selected_id))


func _apply_icon_skin(icon: TextureRect, _weapon_id: String, tier_index: int) -> void:
	if icon == null:
		return
	PaletteScript.apply_to(icon, tier_index)


func _card_icon(weapon_id: String) -> TextureRect:
	if not _cards.has(weapon_id):
		return null
	var card: Node = _cards[weapon_id]
	return card.find_child("GunIcon", true, false) as TextureRect


func _first_weapon_id() -> String:
	if tracker == null or tracker.roster.is_empty():
		return ""
	return str(tracker.roster[0].get("id", ""))


func _on_card_input(event: InputEvent, weapon_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		select_weapon(weapon_id)


func _on_preview_chip(weapon_id: String, tier_index: int) -> void:
	preview_skin(weapon_id, tier_index)


func _on_equip_card(weapon_id: String) -> void:
	select_weapon(weapon_id)
	if preview_tier <= 0:
		preview_tier = tracker.unlocked_tier(weapon_id)
	tracker.equip_skin(weapon_id, preview_tier)


func _on_preview_next() -> void:
	if tracker == null or selected_id == "":
		return
	var unlocked := tracker.unlocked_tier(selected_id)
	if unlocked <= 0:
		return
	var next := preview_tier + 1
	if next > unlocked:
		next = 1
	preview_skin(selected_id, next)


func _on_equip() -> void:
	equip_preview()


func _on_unequip() -> void:
	unequip_selected()


func _on_qa_kills() -> void:
	add_qa_kills(25)


func _on_kill_recorded(_weapon_id: String, _kills: int) -> void:
	refresh()


func _on_tier_unlocked(_weapon_id: String, _tier_name: String) -> void:
	refresh()


func _on_skin_equipped(weapon_id: String, tier_index: int) -> void:
	if weapon_id == selected_id:
		preview_tier = tier_index
	refresh()


func _paper_style(fill: Color, border: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	style.shadow_size = 0
	style.shadow_offset = Vector2(6, 6)
	style.shadow_color = Color(0.10, 0.06, 0.04, 0.45)
	return style


func _card_style(selected: bool) -> StyleBoxFlat:
	var style := _paper_style(CARD, 6 if selected else 5, 12)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	if selected:
		style.border_color = CHERRY
		style.set_border_width_all(7)
	return style


func _ink_label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0.10, 0.06, 0.04, 0.28))
	node.add_theme_constant_override("shadow_offset_x", 2)
	node.add_theme_constant_override("shadow_offset_y", 2)
	return node


func _shout(text: String, size: int, fill: Color) -> Label:
	var node := _ink_label(text, size, fill)
	node.add_theme_constant_override("outline_size", 8)
	node.add_theme_color_override("font_outline_color", INK)
	return node


func _badge(text: String, fill: Color, font_size: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", style)
	var label := _ink_label(text, font_size, INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return panel


func _ink_button(text: String, on_pressed: Callable, fill: Color, width: float, height: float) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(width, height)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("font_size", 14)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	node.add_theme_stylebox_override("normal", _badge_style(fill))
	node.add_theme_stylebox_override("hover", _badge_style(fill.lightened(0.12)))
	node.add_theme_stylebox_override("pressed", _badge_style(fill.darkened(0.12)))
	node.add_theme_stylebox_override("disabled", _badge_style(Color("C9B48A")))
	node.add_theme_stylebox_override("focus", _badge_style(fill.lightened(0.12)))
	if on_pressed.is_valid():
		node.pressed.connect(on_pressed)
	return node


func _badge_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style
