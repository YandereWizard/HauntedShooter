extends Control
class_name WardrobeBench

## Interactive comic wardrobe bench. Defender tabs, live paperdoll preview,
## lock badges, Randomize, and Equip confirmation. Self-contained: it never
## edits the title screen, HUD, or defender rigs.

signal closed
signal equipped(defender_id: String, loadout: Dictionary)
signal preview_changed(defender_id: String, loadout: Dictionary)
signal defender_changed(defender_id: String)

const Catalog := preload("res://scripts/wardrobe/wardrobe_catalog.gd")
const StoreScript := preload("res://scripts/wardrobe/wardrobe_store.gd")
const Ink := preload("res://scripts/wardrobe/wardrobe_ink.gd")
const PaperdollScript := preload("res://scripts/wardrobe/wardrobe_paperdoll.gd")

var store: WardrobeStore
var _defender_id := Catalog.DEFENDER_BARNABY
var _preview: Dictionary = {}
var _rng := RandomNumberGenerator.new()

var _title: Label
var _status: Label
var _role: Label
var _blurb: Label
var _unlock_toggle: Button
var _equip_button: Button
var _paperdoll: WardrobePaperdoll
var _tab_buttons: Dictionary = {}
var _slot_grids: Dictionary = {}
var _card_nodes: Dictionary = {}
var _lineup: Dictionary = {}
var _stamp: Label
var _stamp_timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	_rng.randomize()
	_build()
	if store == null:
		store = StoreScript.new()
		store.load_from_disk()
	open(store)


func _process(delta: float) -> void:
	if _stamp_timer <= 0.0:
		return
	_stamp_timer -= delta
	if _stamp_timer <= 0.0 and _stamp != null:
		_stamp.visible = false


func open(next_store: WardrobeStore = null) -> void:
	if next_store != null:
		store = next_store
	if store == null:
		store = StoreScript.new()
		store.load_from_disk()
	visible = true
	_defender_id = Catalog.DEFENDER_BARNABY
	_preview = store.equipped_for(_defender_id)
	_refresh()


func close() -> void:
	visible = false
	closed.emit()


func current_defender() -> String:
	return _defender_id


func preview_loadout() -> Dictionary:
	return _preview.duplicate(true)


func equipped_loadout() -> Dictionary:
	if store == null:
		return Catalog.default_loadout(_defender_id)
	return store.equipped_for(_defender_id)


func select_defender(defender_id: String) -> void:
	if not Catalog.has_defender(defender_id):
		return
	_defender_id = defender_id
	_preview = store.equipped_for(_defender_id) if store != null else Catalog.default_loadout(_defender_id)
	_refresh()
	defender_changed.emit(_defender_id)


func select_item(slot: String, item_id: String) -> bool:
	if store == null or slot not in Catalog.SLOTS:
		return false
	if not store.is_unlocked(slot, item_id):
		_set_status("Locked: %s" % Catalog.unlock_label(slot, item_id))
		return false
	_preview[slot] = item_id
	_refresh()
	preview_changed.emit(_defender_id, preview_loadout())
	return true


func randomize_preview(seed_value: int = -1) -> Dictionary:
	if store == null:
		return preview_loadout()
	if seed_value >= 0:
		_rng.seed = seed_value
	_preview = store.randomize_loadout(_defender_id, _rng)
	_refresh()
	_set_status("Randomized %s — press Equip to keep it." % Catalog.defender_name(_defender_id))
	preview_changed.emit(_defender_id, preview_loadout())
	return preview_loadout()


func confirm_equip() -> bool:
	if store == null:
		return false
	if not store.equip_loadout(_defender_id, _preview):
		_set_status("That look is still locked.")
		return false
	store.save_to_disk()
	_preview = store.equipped_for(_defender_id)
	_refresh()
	_flash_stamp("EQUIPPED!")
	_set_status("%s is wearing the new look." % Catalog.defender_name(_defender_id))
	equipped.emit(_defender_id, equipped_loadout())
	return true


func set_preview_unlock_all(enabled: bool) -> void:
	if store == null:
		return
	store.set_preview_unlock_all(enabled)
	_preview = store.sanitize_loadout(_defender_id, _preview)
	_refresh()


func preview_unlock_all() -> bool:
	return store != null and store.preview_unlock_all


func is_item_locked(slot: String, item_id: String) -> bool:
	if store == null:
		return not Catalog.is_unlocked(slot, item_id, Catalog.empty_progress(), false)
	return not store.is_unlocked(slot, item_id)


func lock_badge_text(slot: String, item_id: String) -> String:
	if is_item_locked(slot, item_id):
		return "LOCKED"
	if Catalog.unlock_kind(slot, item_id) == Catalog.UNLOCK_DEFAULT:
		return "STARTER"
	return "UNLOCKED"


func paperdoll_look() -> Dictionary:
	if _paperdoll == null:
		return {}
	return _paperdoll.current_look()


func _build() -> void:
	var night := ColorRect.new()
	night.color = Ink.NIGHT
	night.mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(night)
	add_child(night)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 12.0
	sheet.offset_top = 10.0
	sheet.offset_right = -12.0
	sheet.offset_bottom = -10.0
	sheet.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 8, 20))
	add_child(sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	sheet.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 12)
	column.add_child(header)
	_title = Ink.shout_label("WARDROBE BENCH", 30, Ink.CHERRY)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_unlock_toggle = Ink.ink_button("Preview Unlock All", _toggle_unlock_all, Ink.VIOLET, 210, 42)
	header.add_child(_unlock_toggle)
	header.add_child(Ink.ink_button("Close", close, Ink.GOLD, 110, 42))

	var tabs := HBoxContainer.new()
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.add_theme_constant_override("separation", 10)
	column.add_child(tabs)
	for defender_id in Catalog.defender_ids():
		var captured := str(defender_id)
		var button := Ink.ink_button(Catalog.defender_name(captured), func() -> void:
			select_defender(captured)
		, Ink.CREAM, 200, 42)
		tabs.add_child(button)
		_tab_buttons[captured] = button

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	column.add_child(body)

	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.92
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)

	_paperdoll = PaperdollScript.new()
	_paperdoll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_paperdoll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paperdoll.custom_minimum_size = Vector2(280, 250)
	left.add_child(_paperdoll)

	_role = Ink.ink_label("", 16, Ink.MUTED)
	left.add_child(_role)
	_blurb = Ink.wrap_label("", 14, Ink.INK)
	_blurb.custom_minimum_size = Vector2(0, 36)
	left.add_child(_blurb)

	var actions := HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 10)
	left.add_child(actions)
	actions.add_child(Ink.ink_button("Randomize", func() -> void:
		randomize_preview()
	, Ink.TEAL, 150, 46))
	_equip_button = Ink.ink_button("Equip", confirm_equip, Ink.CHERRY, 150, 46)
	_equip_button.add_theme_color_override("font_color", Ink.CREAM)
	_equip_button.add_theme_color_override("font_hover_color", Ink.CREAM)
	_equip_button.add_theme_color_override("font_pressed_color", Ink.CREAM)
	_equip_button.add_theme_color_override("font_focus_color", Ink.CREAM)
	actions.add_child(_equip_button)

	_status = Ink.wrap_label("Pick a hat, a cloak, and a charm.", 16, Ink.MUTED)
	left.add_child(_status)

	_stamp = Ink.shout_label("EQUIPPED!", 22, Ink.GOLD)
	_stamp.visible = false
	left.add_child(_stamp)

	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.2
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)

	for slot in Catalog.SLOTS:
		right.add_child(Ink.ink_label(Catalog.slot_title(slot), 18, Ink.INK))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 6)
		right.add_child(grid)
		_slot_grids[slot] = grid
		_card_nodes[slot] = {}

	var lineup_wrap := VBoxContainer.new()
	lineup_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lineup_wrap.add_theme_constant_override("separation", 4)
	lineup_wrap.custom_minimum_size = Vector2(0, 168)
	column.add_child(lineup_wrap)
	lineup_wrap.add_child(Ink.ink_label("CAST LINEUP", 16, Ink.MUTED))
	var lineup := HBoxContainer.new()
	lineup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lineup.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lineup.add_theme_constant_override("separation", 10)
	lineup_wrap.add_child(lineup)
	for defender_id in Catalog.defender_ids():
		var slot := VBoxContainer.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.add_theme_constant_override("separation", 2)
		lineup.add_child(slot)
		var doll: WardrobePaperdoll = PaperdollScript.new()
		doll.compact = true
		doll.show_caption = false
		doll.custom_minimum_size = Vector2(150, 118)
		doll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.add_child(doll)
		var caption := Ink.ink_label(Catalog.defender_name(defender_id), 14, Ink.INK)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(caption)
		_lineup[defender_id] = doll


func _toggle_unlock_all() -> void:
	set_preview_unlock_all(not preview_unlock_all())


func _refresh() -> void:
	if store == null:
		return
	_preview = store.sanitize_loadout(_defender_id, _preview)
	var who := Catalog.defender(_defender_id)
	_role.text = "%s  ·  %s" % [str(who.get("name", "")), str(who.get("role", ""))]
	_blurb.text = str(who.get("blurb", ""))
	_unlock_toggle.text = "Unlock All: ON" if store.preview_unlock_all else "Preview Unlock All"
	_paperdoll.show_look(_defender_id, _preview)
	_paint_tabs()
	_rebuild_cards()
	_paint_lineup()


func _paint_tabs() -> void:
	for defender_id in _tab_buttons.keys():
		var button: Button = _tab_buttons[defender_id]
		var selected := str(defender_id) == _defender_id
		button.add_theme_stylebox_override("normal", Ink.badge_style(Ink.GOLD if selected else Ink.CREAM))
		button.add_theme_stylebox_override("hover", Ink.badge_style(Ink.GOLD if selected else Ink.PAPER_DEEP))


func _rebuild_cards() -> void:
	for slot in Catalog.SLOTS:
		var grid: GridContainer = _slot_grids[slot]
		for child in grid.get_children():
			child.queue_free()
		_card_nodes[slot] = {}
		for item_id in Catalog.item_ids(slot):
			var card := _make_card(slot, item_id)
			grid.add_child(card)
			_card_nodes[slot][item_id] = card


func _make_card(slot: String, item_id: String) -> PanelContainer:
	var locked := is_item_locked(slot, item_id)
	var selected := str(_preview.get(slot, "")) == item_id
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.custom_minimum_size = Vector2(128, 58)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", Ink.card_style(Ink.CARD, selected, locked))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var name := Ink.ink_label(Catalog.item_name(slot, item_id), 14, Ink.INK)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name)
	var badge_fill := Ink.LOCKED if locked else (Ink.GOLD if selected else Ink.TEAL)
	box.add_child(Ink.badge(lock_badge_text(slot, item_id), badge_fill, 12))
	var hint := Catalog.unlock_label(slot, item_id) if locked else ("Ready" if selected else "Tap to preview")
	box.add_child(Ink.ink_label(hint, 12, Ink.MUTED))
	if not locked:
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				select_item(slot, item_id)
		)
	else:
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_set_status("Locked: %s" % Catalog.unlock_label(slot, item_id))
		)
	return card


func _paint_lineup() -> void:
	for defender_id in Catalog.defender_ids():
		var doll: WardrobePaperdoll = _lineup[defender_id]
		var look := _preview if defender_id == _defender_id else store.equipped_for(defender_id)
		doll.show_look(defender_id, look)


func _set_status(text: String) -> void:
	if _status != null:
		_status.text = text


func _flash_stamp(text: String) -> void:
	if _stamp == null:
		return
	_stamp.text = text
	_stamp.visible = true
	_stamp_timer = 1.6
