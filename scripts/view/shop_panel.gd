extends Control

## The armory. Cards are [ShopCard]: a short line on the face, exact stats on
## the info mark. The sheet sits centered as a bounded modal so the battlefield
## stays visible around it. Columns scroll inside the sheet.

const _Card := preload("res://scripts/view/shop_card.gd")
const _Offers := preload("res://scripts/view/armory_offers.gd")
const _Obituaries := preload("res://scripts/view/obituary_strip.gd")

var on_action: Callable = Callable()
var preview_locks: Dictionary = {}
var pinned_title := ""
var _sim: GameSimulation
var _local_id := 1
var _key := ""
var _root: Control
var _title: Label
var _sub: Label
var _guns: VBoxContainer
var _upgrades: VBoxContainer
var _defenses: VBoxContainer
var _house_page: ScrollContainer
var _shed_page: ScrollContainer
var _shed: VBoxContainer
var _obituaries
var _art = null
var _ready_row: HBoxContainer
var _bargain_box: VBoxContainer
var _ready_button: Button
var _main_row: HBoxContainer
var _ability_body: HBoxContainer
var _ability_scroll: ScrollContainer
var _sheet: PanelContainer
var page := "guns"
const SHEET_WIDTH_RATIO := 0.70
const SHEET_HEIGHT_RATIO := 0.76
const SHEET_MAX_WIDTH_RATIO := 0.75
const SHEET_MAX_HEIGHT_RATIO := 0.78
## Gun waiting on a "Replace which gun?" choice. Empty until Buy or Equip.
var _replace_weapon_id := ""
var _replace_needs_focus := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_viewport()
	if _root == null:
		_build()
	visible = false


func _fill_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := Vector2(1920, 1080)
	if get_viewport() != null:
		var seen := get_viewport().get_visible_rect().size
		if seen.x >= 8.0 and seen.y >= 8.0:
			view = seen
	if size.x < 8.0 or size.y < 8.0:
		position = Vector2.ZERO
		size = view
	if _root != null:
		_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if _root.size.x < 8.0 or _root.size.y < 8.0:
			_root.position = Vector2.ZERO
			_root.size = view


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_fit_sheet()


func bind_art(art) -> void:
	_art = art
	if _obituaries != null:
		_obituaries.bind_art(art)


func refresh(sim: GameSimulation, local_id: int) -> void:
	if _root == null:
		_build()
	_sim = sim
	_local_id = local_id
	var showing := sim != null and sim.phase == GameSimulation.Phase.SHOP
	visible = showing
	_fill_viewport()
	_fit_sheet()
	if not showing:
		_key = ""
		_replace_weapon_id = ""
		_replace_needs_focus = false
		return
	var player := _player()
	if player == null:
		visible = false
		return
	_keep_replace(player)
	var limit := sim.config.shop_timeout_seconds
	var left := maxf(limit - sim.shop_time, 0.0)
	_title.text = "The Armory"
	_sub.text = "Levels teach your hands. Coins arm the house.  Wave %d clear.  %d coins.  Next wave in %d." % [sim.wave_index + 1, player.coins, maxi(ceili(left), 1)]
	var key := page + "|" + _fingerprint(player, left)
	_ready_button.text = "Ready" if not player.shop_ready else "Waiting"
	_ready_button.disabled = player.shop_ready
	_paint_tabs()
	if key == _key:
		_paint_bargain(player)
		_paint_ready(sim)
		return
	_key = key
	if _obituaries != null:
		_obituaries.bind_art(_art)
		_obituaries.refresh(sim)
	var abilities := page == "ability"
	var house := page == "house"
	var shed := page == "shed"
	if _main_row != null:
		_main_row.visible = not abilities and not house and not shed
	if _ability_scroll != null:
		_ability_scroll.visible = abilities
	elif _ability_body != null:
		_ability_body.visible = abilities
	if _house_page != null:
		_house_page.visible = house
	if _shed_page != null:
		_shed_page.visible = shed
	if abilities:
		_fill_abilities(player)
	elif house:
		_fill_defenses(player)
	elif shed:
		_fill_shed(player)
	else:
		_fill_guns(player)
		_fill_upgrades(player)
	var focus_root: Control = _main_row
	if abilities:
		focus_root = _ability_scroll if _ability_scroll != null else _ability_body
	elif house:
		focus_root = _house_page
	elif shed:
		focus_root = _shed_page
	_wire_focus(focus_root)
	_wire_replace_neighbors(_guns)
	_paint_bargain(player)
	_paint_ready(sim)
	_open_pinned()
	if _replace_needs_focus and _replace_weapon_id != "":
		_replace_needs_focus = false
		_grab_replace_focus()


func _fingerprint(player: PlayerState, left: float) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append(str(player.coins))
	parts.append(player.weapon_id)
	parts.append(str(player.active_slot))
	var carried_bits: PackedStringArray = PackedStringArray()
	for carried_id in player.loadout:
		carried_bits.append(str(carried_id))
	parts.append(",".join(carried_bits))
	parts.append("|".join(player.owned_weapons))
	var ranks: Array = player.gun_ranks.keys()
	ranks.sort()
	for id in ranks:
		parts.append("%s:%d" % [id, int(player.gun_ranks[id])])
	for id in ["boards", "gate"]:
		parts.append("%s:%s:%.0f" % [id, "1" if _sim.defense_owned(id) else "0", _sim.defense_hp(id)])
	parts.append("survivors:%d" % _sim.survivor_count())
	parts.append(player.ability_id)
	var ability_ids: Array = player.ability_ranks.keys()
	ability_ids.sort()
	for id in ability_ids:
		parts.append("%s:%d" % [id, int(player.ability_ranks[id])])
	parts.append(str(int(left)))
	parts.append("pin:" + pinned_title)
	parts.append("offers:" + ",".join(player.gun_offers))
	parts.append("focus:" + player.focus_gun)
	parts.append("layaway:" + player.layaway_gun)
	parts.append("field:" + player.field_path_choice)
	parts.append("replace:" + _replace_weapon_id)
	parts.append("trap:" + player.trap_id + ":" + str(player.trap_charges))
	parts.append("traps:" + ",".join(player.trap_offers))
	parts.append("obit:" + Obituaries.fingerprint(_sim))
	parts.append("attic:" + AtticContraption.owned(_sim) + ":" + AtticContraption.pending(_sim) + ":" + str(AtticContraption.pledged(_sim)))
	parts.append("bargain:" + DevilsBargain.fingerprint(_sim))
	var lock_ids: Array = preview_locks.keys()
	lock_ids.sort()
	for id in lock_ids:
		parts.append("lock:%s:%s" % [str(id), str(preview_locks[id])])
	for entry in _sim.choosing_shop_names():
		parts.append(entry)
	return "|".join(parts)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.resized.connect(_fit_sheet)
	add_child(_root)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.03, 0.02, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_blank_click)
	_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "Sheet"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_blank_click)
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.clip_contents = true
	_root.add_child(panel)
	_sheet = panel
	_fit_sheet()
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_theme_constant_override("separation", 10)
	column.add_child(title_row)
	_title = _label("The Armory", 32, Color("2A1C16"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_title)
	title_row.add_child(_tab("Gunsmith", "guns"))
	title_row.add_child(_tab("Ability", "ability"))
	title_row.add_child(_tab("House", "house"))
	title_row.add_child(_tab("Potting Shed", "shed"))
	_sub = _label("", 18, Color("6B4A28"), true)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_sub)
	_obituaries = _Obituaries.new()
	_obituaries.name = "Obituaries"
	column.add_child(_obituaries)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	_main_row = row
	_ability_scroll = _scroll()
	_ability_scroll.visible = false
	column.add_child(_ability_scroll)
	_ability_body = HBoxContainer.new()
	_ability_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ability_body.add_theme_constant_override("separation", 12)
	_ability_scroll.add_child(_ability_body)
	_guns = _column()
	_guns.add_theme_constant_override("separation", 6)
	_upgrades = _column()
	_defenses = _column()
	row.add_child(_wrap_column(_guns, 1.2))
	row.add_child(_wrap_column(_upgrades, 1.0))
	_house_page = _scroll()
	_house_page.visible = false
	_house_page.add_child(_defenses)
	column.add_child(_house_page)
	_shed_page = _scroll()
	_shed_page.visible = false
	_shed = _column()
	_shed_page.add_child(_shed)
	column.add_child(_shed_page)
	_ready_row = HBoxContainer.new()
	_ready_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ready_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ready_row.add_theme_constant_override("separation", 14)
	_ready_row.custom_minimum_size = Vector2(0, 20)
	column.add_child(_ready_row)
	_bargain_box = VBoxContainer.new()
	_bargain_box.name = "DevilsBargain"
	_bargain_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bargain_box.add_theme_constant_override("separation", 4)
	_bargain_box.visible = false
	column.add_child(_bargain_box)
	var button_row := CenterContainer.new()
	button_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(button_row)
	_ready_button = Button.new()
	_ready_button.text = "Ready"
	_ready_button.custom_minimum_size = Vector2(220, 46)
	_ready_button.focus_mode = Control.FOCUS_NONE
	_ready_button.add_theme_font_size_override("font_size", 22)
	_ready_button.add_theme_color_override("font_color", Color("2A1C16"))
	_ready_button.add_theme_color_override("font_hover_color", Color("2A1C16"))
	_ready_button.add_theme_color_override("font_disabled_color", Color("6B5A48"))
	_ready_button.add_theme_stylebox_override("normal", _card_style(Color("E7D3A1"), Color("8A4E16")))
	_ready_button.add_theme_stylebox_override("hover", _card_style(Color("FFF1D0"), Color("C47A32")))
	_ready_button.add_theme_stylebox_override("pressed", _card_style(Color("D9C08A"), Color("8A4E16")))
	_ready_button.add_theme_stylebox_override("disabled", _card_style(Color("C9B89A"), Color("8A7A68")))
	_ready_button.pressed.connect(func() -> void:
		_emit("ready", "", true)
	)
	button_row.add_child(_ready_button)


func _column() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	return box


func _scroll() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	return scroll


func _wrap_column(box: VBoxContainer, stretch: float) -> ScrollContainer:
	var scroll := _scroll()
	scroll.size_flags_stretch_ratio = stretch
	scroll.add_child(box)
	return scroll


func _fit_sheet() -> void:
	if _sheet == null:
		return
	var view := Vector2(1920, 1080)
	if _root != null and _root.size.x >= 8.0 and _root.size.y >= 8.0:
		view = _root.size
	elif size.x >= 8.0 and size.y >= 8.0:
		view = size
	elif get_viewport() != null:
		var seen := get_viewport().get_visible_rect().size
		if seen.x >= 8.0 and seen.y >= 8.0:
			view = seen
	var width := clampf(view.x * SHEET_WIDTH_RATIO, 720.0, view.x * SHEET_MAX_WIDTH_RATIO)
	var height := clampf(view.y * SHEET_HEIGHT_RATIO, 480.0, view.y * SHEET_MAX_HEIGHT_RATIO)
	width = minf(width, maxf(view.x - 64.0, 320.0))
	height = minf(height, maxf(view.y - 64.0, 280.0))
	var left := (view.x - width) * 0.5
	var top := (view.y - height) * 0.5
	_sheet.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_sheet.anchor_left = 0.0
	_sheet.anchor_top = 0.0
	_sheet.anchor_right = 0.0
	_sheet.anchor_bottom = 0.0
	_sheet.offset_left = left
	_sheet.offset_top = top
	_sheet.offset_right = left + width
	_sheet.offset_bottom = top + height


func sheet_rect() -> Rect2:
	if _sheet == null:
		return Rect2()
	return _sheet.get_global_rect()


func _tab(text: String, id: String) -> Button:
	var button := Button.new()
	button.name = "Tab_" + id
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(118, 40)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color("2A1C16"))
	button.add_theme_stylebox_override("normal", _card_style(Color("E7D3A1"), Color("8A4E16")))
	button.add_theme_stylebox_override("hover", _card_style(Color("FFF1D0"), Color("C47A32")))
	button.add_theme_stylebox_override("pressed", _card_style(Color("D9C08A"), Color("8A4E16")))
	button.pressed.connect(func() -> void:
		if page == id:
			return
		page = id
		_key = ""
		refresh(_sim, _local_id)
	)
	return button


func _paint_tabs() -> void:
	if _sheet == null:
		return
	for id in ["guns", "ability", "house", "shed"]:
		var button := _sheet.find_child("Tab_" + id, true, false) as Button
		if button == null:
			continue
		var selected: bool = page == str(id)
		button.add_theme_stylebox_override("normal", _card_style(Color("F5B951") if selected else Color("E7D3A1"), Color("8A4E16")))
		button.add_theme_color_override("font_color", Color("2A1C16"))


func _fill_abilities(player: PlayerState) -> void:
	_clear(_ability_body)
	var equipped := VBoxContainer.new()
	equipped.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipped.mouse_filter = Control.MOUSE_FILTER_IGNORE
	equipped.add_theme_constant_override("separation", 6)
	var others := VBoxContainer.new()
	others.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	others.mouse_filter = Control.MOUSE_FILTER_IGNORE
	others.add_theme_constant_override("separation", 6)
	_ability_body.add_child(equipped)
	_ability_body.add_child(others)
	equipped.add_child(_label("Equipped", 22, Color("2A1C16")))
	var current: AbilityData = _sim.abilities.get(player.ability_id)
	if current != null:
		equipped.add_child(_offer(_compact_spec(_Offers.ability_equipped(_sim, player, current), 280.0), "", "", false))
		var up := AbilityRules.upgrade_for(_sim, current.id)
		if up != null:
			equipped.add_child(_offer(_compact_spec(_Offers.ability_upgrade(_sim, player, up), 280.0), "ability_upgrade", up.id, true))
	others.add_child(_label("Switch  ·  %d coins" % AbilityRules.SWITCH_COST, 22, Color("2A1C16")))
	others.add_child(_label("Switching clears the meter. Ranks you already bought stay on each ability.", 16, Color("6B4A28"), true))
	for id in AbilityRules.IDS:
		if id == player.ability_id:
			continue
		var data: AbilityData = _sim.abilities.get(id)
		if data == null:
			continue
		others.add_child(_offer(_compact_spec(_Offers.ability_switch(_sim, player, data), 280.0), "ability", data.id, true))


func _fill_guns(player: PlayerState) -> void:
	_clear(_guns)
	_guns.add_child(_label("Gunsmith", 22, Color("2A1C16")))
	var hand_index := clampi(player.active_slot, 0, 1)
	var holster_index := 1 - hand_index
	var carrying := _label("In hand  %s     Holster  %s" % [_weapon_name(_loadout_id(player, hand_index)), _weapon_name(_loadout_id(player, holster_index))], 16, Color("5C4030"), true)
	_guns.add_child(carrying)
	var focus_name := _weapon_name(player.focus_gun if player.focus_gun != "" else player.weapon_id)
	_guns.add_child(_label("Focus gun: %s. Level-ups teach this gun's next path rank." % focus_name, 15, Color("6B4A28"), true))
	var hand_id := _loadout_id(player, hand_index)
	var holster_id := _loadout_id(player, holster_index)
	# Two carried guns sit on one row so the replace prompt still leaves Ready on screen.
	if hand_id != "" and holster_id != "":
		var pair := HBoxContainer.new()
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_theme_constant_override("separation", 8)
		var hand_data: WeaponData = _sim.weapons.get(hand_id)
		var holster_data: WeaponData = _sim.weapons.get(holster_id)
		if hand_data != null:
			var hand_card := _held_card(player, hand_data, true, true)
			hand_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pair.add_child(hand_card)
		if holster_data != null:
			var holster_card := _held_card(player, holster_data, false, true)
			holster_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pair.add_child(holster_card)
		_guns.add_child(pair)
	else:
		for index in [hand_index, holster_index]:
			var carried_id := _loadout_id(player, index)
			if carried_id == "":
				continue
			var carried: WeaponData = _sim.weapons.get(carried_id)
			if carried == null:
				continue
			_guns.add_child(_held_card(player, carried, index == hand_index, false))
	_guns.add_child(_label("Today's offers", 22, Color("2A1C16")))
	var shown := 0
	for offer_id in player.gun_offers:
		if _holding(player, offer_id):
			continue
		var data: WeaponData = _sim.weapons.get(offer_id)
		if data == null:
			continue
		shown += 1
		_guns.add_child(_offer_block(player, data))
	if shown == 0:
		_guns.add_child(_label("Nothing else today.", 16, Color("6B4A28")))
	var hint := _label("Space or Y swaps", 16, Color("5C4030"))
	_guns.add_child(hint)


func _held_card(player: PlayerState, data: WeaponData, in_hand: bool, narrow: bool) -> Control:
	var spec: Dictionary = _gun_spec(player, data)
	if narrow:
		spec["min_size"] = Vector2(168, 0)
	if in_hand:
		spec["state"] = "owned"
		spec["action"] = "In hand"
		spec["price"] = ""
		var held := _offer(spec, "equip", data.id, false)
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 4)
		box.add_child(held)
		var focus := Button.new()
		var focused := player.focus_gun == data.id or (player.focus_gun == "" and data.id == player.weapon_id)
		focus.text = "Focus" if not focused else "Focused"
		focus.disabled = focused
		focus.focus_mode = Control.FOCUS_NONE
		_style_small_button(focus)
		var gun_id := data.id
		focus.pressed.connect(func() -> void: _emit("focus", gun_id, true))
		box.add_child(focus)
		return box
	spec["state"] = "buy"
	spec["action"] = "Draw"
	spec["price"] = ""
	var slot := player.loadout.find(data.id)
	var card := _offer(spec, "equip", data.id, true, slot)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	box.add_child(card)
	var focus := Button.new()
	var focused := player.focus_gun == data.id or (player.focus_gun == "" and data.id == player.weapon_id)
	focus.text = "Focus" if not focused else "Focused"
	focus.disabled = focused
	focus.focus_mode = Control.FOCUS_NONE
	_style_small_button(focus)
	var gun_id := data.id
	focus.pressed.connect(func() -> void: _emit("focus", gun_id, true))
	box.add_child(focus)
	return box


func _offer_block(player: PlayerState, data: WeaponData) -> Control:
	var spec: Dictionary = _gun_spec(player, data)
	var owned := player.owned_weapons.has(data.id)
	if not owned and data.unlock_wave > 0 and not _sim.weapon_unlocked(data):
		spec["state"] = "locked"
		spec["action"] = "Unlocks wave %d" % data.unlock_wave
		spec["price"] = ""
	var block := VBoxContainer.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.add_theme_constant_override("separation", 4)
	var card := _offer(spec, "equip" if owned else "weapon", data.id, false)
	block.add_child(card)
	var buyable := str(spec.get("state", "")) == "buy"
	if buyable and card is ShopCard:
		var picked := data.id
		var kind := "equip" if owned else "weapon"
		(card as ShopCard).chosen.connect(func() -> void:
			_choose_offer(player, picked, kind)
		)
	if buyable and _replace_weapon_id == data.id and not _has_open_slot(player):
		block.add_child(_replace_row(player, data, owned))
	if not owned:
		block.add_child(_offer_extras(player, data))
	return block


func _offer_extras(player: PlayerState, data: WeaponData) -> Control:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	var ranks := RunRules.field_training_ranks(_sim.reached_wave())
	if ranks > 0 and WeaponPaths.has_paths(_sim.weapon_upgrades, data.id):
		for path_id in WeaponPaths.path_ids(_sim.weapon_upgrades, data.id):
			var path := str(path_id)
			var button := Button.new()
			var chosen := player.field_path_choice == path
			button.text = ("Field: %s" % WeaponPaths.path_name(_sim.weapon_upgrades, data.id, path)) if not chosen else ("Training %s" % WeaponPaths.path_name(_sim.weapon_upgrades, data.id, path))
			button.focus_mode = Control.FOCUS_NONE
			_style_small_button(button)
			button.pressed.connect(func() -> void: _emit("field_path", path, true))
			box.add_child(button)
		box.add_child(_label("Includes rank %d" % ranks if ranks == 1 else "Includes ranks 1–%d" % ranks, 14, Color("6B4A28"), true))
	var lay := Button.new()
	lay.text = "Layaway held" if player.layaway_gun == data.id else "Layaway"
	lay.focus_mode = Control.FOCUS_NONE
	lay.disabled = player.layaway_gun == data.id
	_style_small_button(lay)
	var gun_id := data.id
	lay.pressed.connect(func() -> void: _emit("layaway", gun_id, true))
	box.add_child(lay)
	return box


func _choose_offer(player: PlayerState, weapon_id: String, kind: String) -> void:
	if _has_open_slot(player):
		_replace_weapon_id = ""
		_emit(kind, weapon_id, true, -1)
		return
	if _replace_weapon_id == weapon_id:
		_close_replace()
		return
	_replace_weapon_id = weapon_id
	_replace_needs_focus = true
	_key = ""
	refresh(_sim, _local_id)


func _replace_row(player: PlayerState, data: WeaponData, owned: bool) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = "ReplacePrompt"
	column.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_theme_constant_override("separation", 6)
	column.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			column.accept_event()
	)
	column.add_child(_label("Replace which gun?", 18, Color("2A1C16")))
	var row := HBoxContainer.new()
	row.name = "ReplaceRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	var kind := "equip" if owned else "weapon"
	var picked := data.id
	for i in 2:
		var slot_index := i
		var button := _replace_button(_weapon_name(_loadout_id(player, i)))
		button.name = "ReplaceSlot%d" % i
		button.pressed.connect(func() -> void:
			_emit(kind, picked, true, slot_index)
		)
		row.add_child(button)
	var cancel := _replace_button("Cancel")
	cancel.name = "ReplaceCancel"
	cancel.pressed.connect(func() -> void:
		_close_replace()
	)
	row.add_child(cancel)
	column.add_child(row)
	return column


func _replace_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 40)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color("2A1C16"))
	button.add_theme_color_override("font_hover_color", Color("2A1C16"))
	button.add_theme_color_override("font_focus_color", Color("2A1C16"))
	button.add_theme_color_override("font_pressed_color", Color("2A1C16"))
	button.add_theme_stylebox_override("normal", _slot_style(Color("E7D3A1"), Color("8A4E16")))
	button.add_theme_stylebox_override("hover", _slot_style(Color("FFF1D0"), Color("C47A32")))
	button.add_theme_stylebox_override("pressed", _slot_style(Color("D9C08A"), Color("8A4E16")))
	button.add_theme_stylebox_override("focus", _slot_style(Color("FFF1D0"), Color("C47A32")))
	return button


func _gun_spec(player: PlayerState, data: WeaponData) -> Dictionary:
	var spec: Dictionary = _Offers.gun(_sim, player, data)
	spec["min_size"] = Vector2(220, 0)
	spec["compact"] = true
	spec["title_size"] = 18
	spec["summary_size"] = 15
	spec["action_size"] = 16
	return spec


func _has_open_slot(player: PlayerState) -> bool:
	return player.loadout.find("") >= 0


func _holding(player: PlayerState, weapon_id: String) -> bool:
	for i in mini(player.loadout.size(), 2):
		if str(player.loadout[i]) == weapon_id:
			return true
	return false


func _keep_replace(player: PlayerState) -> void:
	if _replace_weapon_id == "":
		return
	if _has_open_slot(player) or not player.gun_offers.has(_replace_weapon_id) or _holding(player, _replace_weapon_id):
		_replace_weapon_id = ""
		_replace_needs_focus = false


func _close_replace() -> void:
	if _replace_weapon_id == "":
		return
	_replace_weapon_id = ""
	_replace_needs_focus = false
	_key = ""
	refresh(_sim, _local_id)


func _on_blank_click(event: InputEvent) -> void:
	if _replace_weapon_id == "":
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_close_replace()


func _grab_replace_focus() -> void:
	var button := _find_named(_guns, "ReplaceSlot0") as Control
	if button != null and button.is_inside_tree():
		button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _replace_weapon_id != "" and event.is_action_pressed("ui_cancel"):
		_close_replace()
		get_viewport().set_input_as_handled()
		return
	# Accept on a gun card opens the replace prompt or draws the holster.
	# Space stays the swap; this is the gamepad accept button.
	if not event.is_action_pressed("ui_accept"):
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is ShopCard and _guns != null and _guns.is_ancestor_of(focus) and str((focus as ShopCard).state) == "buy":
		(focus as ShopCard).chosen.emit()
		get_viewport().set_input_as_handled()


func _loadout_id(player: PlayerState, index: int) -> String:
	if index < 0 or index >= player.loadout.size():
		return ""
	return str(player.loadout[index])


func _weapon_name(weapon_id: String) -> String:
	if weapon_id == "":
		return "Empty"
	var data: WeaponData = _sim.weapons.get(weapon_id)
	if data == null:
		return weapon_id
	return data.display_name


func _fill_upgrades(player: PlayerState) -> void:
	_clear(_upgrades)
	var weapon: WeaponData = _sim.weapons.get(player.weapon_id)
	var title := "Weapon paths"
	if weapon != null:
		title = "%s paths" % weapon.display_name
	_upgrades.add_child(_label(title, 22, Color("2A1C16"), true))
	_upgrades.add_child(_label("Weapon upgrades are earned on the level-up screen. Coins buy guns and Masterworks. House Works and traps have their own tabs.", 15, Color("6B4A28"), true))
	_fill_masterwork(player)
	if weapon != null and WeaponPaths.has_paths(_sim.weapon_upgrades, weapon.id):
		var locked := WeaponPaths.locked_path(player, weapon.id, _sim.weapon_upgrades)
		if locked == "":
			_upgrades.add_child(_label("No path chosen yet. The next level-up can start one.", 16, Color("5C4030"), true))
		else:
			var rank := 0
			var path_name := locked
			for id in _sim.weapon_upgrades.keys():
				var data: WeaponUpgradeData = _sim.weapon_upgrades[id]
				if data == null or data.weapon_id != weapon.id or data.path_id != locked:
					continue
				if data.path_name != "":
					path_name = data.path_name
				if int(player.gun_ranks.get(data.id, 0)) > 0:
					rank = maxi(rank, data.path_rank)
			_upgrades.add_child(_label("%s, rank %d." % [path_name, rank], 16, Color("5C4030"), true))
			if rank >= 3:
				_upgrades.add_child(_label("Keystone learned: +15% gun damage.", 15, Color("8C2F39"), true))


func _fill_masterwork(player: PlayerState) -> void:
	if _sim.reached_wave() < RunRules.MASTERWORK_SHOP_WAVE:
		_upgrades.add_child(_label("The Forge opens at the wave 15 shop.", 15, Color("6B4A28"), true))
		return
	_upgrades.add_child(_label("Masterworks", 22, Color("2A1C16")))
	var shown := false
	for weapon_id in player.owned_weapons:
		var mw := WeaponPaths.masterwork_of(player, str(weapon_id), _sim.weapon_upgrades)
		if mw == null:
			continue
		shown = true
		var ready := WeaponPaths.path_complete(player, str(weapon_id), _sim.weapon_upgrades) and not player.forged_this_shop
		var price := RunRules.masterwork_price(str(weapon_id), player.masterworks_forged)
		var owned := int(player.gun_ranks.get(mw.id, 0)) > 0
		var line := "%s — %s" % [mw.display_name, mw.effect_text]
		if owned:
			_upgrades.add_child(_label("Forged: %s" % mw.display_name, 15, Color("2F4C6E"), true))
			continue
		_upgrades.add_child(_label(line, 14, Color("5C4030"), true))
		var button := Button.new()
		button.text = "Forge %s  %d" % [mw.display_name, price]
		button.disabled = not ready or player.coins < price
		button.focus_mode = Control.FOCUS_NONE
		_style_small_button(button)
		button.pressed.connect(func() -> void: _emit("masterwork", mw.id, true))
		_upgrades.add_child(button)
	if not shown:
		_upgrades.add_child(_label("Finish a path to forge its Masterwork.", 15, Color("6B4A28"), true))


func _fill_shed(player: PlayerState) -> void:
	_clear(_shed)
	_shed.add_child(_label("The Potting Shed", 22, Color("2A1C16")))
	_shed.add_child(_label("One trap slot. Buy a pack, then press T and click the hill. Same hill on every stage.", 15, Color("6B4A28"), true))
	var held := "Empty slot"
	if player.trap_id != "":
		held = "%s  ·  %d charges" % [Traps.display_name(player.trap_id), player.trap_charges]
	_shed.add_child(_label(held, 16, Color("5C4030"), true))
	var shown := 0
	for trap_id in player.trap_offers:
		var row := Traps.catalog_row(str(trap_id))
		if row.is_empty():
			continue
		shown += 1
		_shed.add_child(_trap_card(player, row))
	if shown == 0:
		_shed.add_child(_label("The shed is shut until the first shop.", 16, Color("6B4A28")))
	if sim_reached_for_gourd():
		_shed.add_child(_label("Volunteer Gourd joins the shed from the wave 10 shop. One player plants, another pops it for Carved!", 14, Color("6B4A28"), true))


func sim_reached_for_gourd() -> bool:
	return _sim != null and _sim.reached_wave() >= Traps.GOURD_SHOP_WAVE


func _trap_card(player: PlayerState, row: Dictionary) -> Control:
	var trap_id := str(row.get("id", ""))
	var price := int(row.get("price", 0))
	var pack := int(row.get("pack", 0))
	var spec := {
		"title": str(row.get("name", trap_id)),
		"summary": str(row.get("summary", "")),
		"price": "%d coins · %d traps" % [price, pack],
		"action": "Buy pack (%d coins, x%d)" % [price, pack],
		"state": "buy",
		"min_size": Vector2(280, 0),
		"compact": true,
		"title_size": 18,
		"summary_size": 15,
		"action_size": 16,
		"stats": PackedStringArray([
			"Pack of %d" % pack,
			"Place with T, then click the hill",
			"Charges cap at %d" % Traps.CHARGE_CAP,
		]),
	}
	var notes: PackedStringArray = PackedStringArray()
	var rifle_note := Traps.rifle_warning(_sim, player, trap_id)
	if rifle_note != "":
		notes.append(rifle_note)
	var swap := Traps.swap_note(player, trap_id)
	if swap != "":
		notes.append(swap)
	if not notes.is_empty():
		spec["note"] = "  ".join(notes)
	if not Traps.unlocked(trap_id, _sim.reached_wave()):
		spec["state"] = "locked"
		spec["action"] = "Opens at the wave 10 shop"
		spec["price"] = ""
	elif player.coins < price:
		spec["state"] = "broke"
		spec["action"] = "Not enough coins"
		spec["price"] = "%d coins · %d traps" % [price, pack]
	elif player.trap_id == trap_id and player.trap_charges >= Traps.CHARGE_CAP:
		spec["state"] = "owned"
		spec["action"] = "Slot full"
		spec["price"] = ""
	return _offer(spec, "trap", trap_id, true)


func _fill_defenses(player: PlayerState) -> void:
	_clear(_defenses)
	_defenses.add_child(_label("House Works", 22, Color("2A1C16")))
	_defenses.add_child(_label("Shared. Anyone can pledge. Unfinished pledges refund when the shop closes.", 14, Color("6B4A28"), true))
	_fill_contraption(player)
	for id in ["foundations", "drill", "lantern"]:
		var price := HouseWorks.next_price(_sim, id)
		if price <= 0:
			continue
		var pledged := HouseWorks.pledged(_sim, id)
		var button := Button.new()
		button.text = "%s  %d/%d" % [str(HouseWorks.PROJECTS[id]["title"]), pledged, price]
		button.disabled = player.coins <= 0
		button.focus_mode = Control.FOCUS_NONE
		_style_small_button(button)
		var project: String = id
		button.pressed.connect(func() -> void: _emit("pledge", project, true))
		_defenses.add_child(button)
	var masonry := HouseWorks.masonry_price(_sim)
	var mason := Button.new()
	mason.text = "Masonry  %d" % masonry
	mason.disabled = player.coins < masonry or _sim.masonry_shop >= 2
	mason.focus_mode = Control.FOCUS_NONE
	_style_small_button(mason)
	mason.pressed.connect(func() -> void: _emit("masonry", "", true))
	_defenses.add_child(mason)
	if _sim.reached_wave() >= 26:
		_defenses.add_child(_label("Tithe", 22, Color("2A1C16")))
		_defenses.add_child(_label("Earned coins mend the house.  %d / %d HP." % [int(round(_sim.tithe_healed)), RunRules.tithe_cap(_sim.players.size())], 14, Color("6B4A28"), true))
	_defenses.add_child(_label("Defenses", 22, Color("2A1C16")))
	for id in ["boards", "gate"]:
		var data: DefenseData = _sim.defense_defs.get(id)
		if data == null:
			continue
		_defenses.add_child(_defense_card(player, data))
	_defenses.add_child(_label("Survivors", 22, Color("2A1C16")))
	_defenses.add_child(_survivor_card(player))


func _fill_contraption(player: PlayerState) -> void:
	_defenses.add_child(_label("The Attic Contraption", 20, Color("2A1C16")))
	if not AtticContraption.unlocked(_sim):
		_defenses.add_child(_label("Opens at the wave 15 shop. The team funds one machine for the rest of the run.", 14, Color("6B4A28"), true))
		return
	var owned := AtticContraption.owned(_sim)
	if owned != "":
		var row := AtticContraption.catalog_row(owned)
		_defenses.add_child(_offer({
			"title": str(row.get("name", owned)),
			"summary": str(row.get("summary", "")),
			"price": "",
			"action": "Installed",
			"state": "owned",
			"min_size": Vector2(280, 0),
			"compact": true,
			"title_size": 18,
			"summary_size": 15,
			"action_size": 16,
		}, "contraption", owned, false))
		return
	var price := AtticContraption.price(_sim)
	var pledged := AtticContraption.pledged(_sim)
	var pending := AtticContraption.pending(_sim)
	_defenses.add_child(_label("Pick one. Shared pledge %d / %d coins. Unfinished pledges refund when the shop closes." % [pledged, price], 14, Color("6B4A28"), true))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for contraption_id in AtticContraption.IDS:
		var card := _contraption_card(player, str(contraption_id), price, pledged, pending)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
	_defenses.add_child(row)


func _contraption_card(player: PlayerState, contraption_id: String, price: int, pledged: int, pending: String) -> Control:
	var row := AtticContraption.catalog_row(contraption_id)
	var locked_other := pending != "" and pending != contraption_id
	var spec := {
		"title": str(row.get("name", contraption_id)),
		"summary": str(row.get("summary", "")),
		"price": "%d / %d coins" % [pledged if pending == contraption_id or pending == "" else 0, price],
		"action": "Pledge" if player.coins > 0 and not locked_other else ("Team chose another" if locked_other else "Need coins"),
		"state": "buy" if player.coins > 0 and not locked_other else "broke",
		"min_size": Vector2(180, 0),
		"compact": true,
		"title_size": 16,
		"summary_size": 13,
		"action_size": 14,
		"stats": PackedStringArray([
			"Shared House Works pledge",
			"Lasts the rest of the run",
			"Solo price %d, scaled by team size" % AtticContraption.SOLO_PRICE,
		]),
	}
	if pending == contraption_id:
		spec["note"] = "Funding this machine  %d / %d" % [pledged, price]
	return _offer(spec, "contraption", contraption_id, true)


func _paint_bargain(player: PlayerState) -> void:
	if _bargain_box == null:
		return
	_clear(_bargain_box)
	var showing := DevilsBargain.showing(_sim)
	_bargain_box.visible = showing
	if not showing:
		return
	var curse := DevilsBargain.offered_curse(_sim.reached_wave())
	var row := DevilsBargain.curse_row(curse)
	var tally := DevilsBargain.tally(_sim)
	var mine := DevilsBargain.vote_of(_sim, player.id)
	var repair := _sim.reached_wave() >= 25
	var reward := "house repairs" if repair else "an equal coin bonus"
	var strip := HBoxContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_constant_override("separation", 10)
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var copy := VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	copy.add_child(_label("The Devil's Bargain  ·  %s" % str(row.get("name", curse)), 16, Color("2A1C16")))
	copy.add_child(_label("%s Survive five waves for %s worth about 15%% of that stretch. Skipping is free.  Vote %d accept · %d skip · you: %s" % [str(row.get("summary", "")), reward, int(tally.get("accepts", 0)), int(tally.get("skips", 0)), "Accept" if mine == "accept" else "Skip"], 13, Color("6B4A28"), true))
	strip.add_child(copy)
	var accept := Button.new()
	accept.text = "Accept curse"
	accept.focus_mode = Control.FOCUS_NONE
	accept.custom_minimum_size = Vector2(148, 36)
	_style_small_button(accept)
	accept.disabled = mine == "accept"
	accept.pressed.connect(func() -> void: _emit("bargain", "accept", true))
	var skip := Button.new()
	skip.text = "Skip  ·  free"
	skip.focus_mode = Control.FOCUS_NONE
	skip.custom_minimum_size = Vector2(132, 36)
	_style_small_button(skip)
	skip.pressed.connect(func() -> void: _emit("bargain", "skip", true))
	strip.add_child(accept)
	strip.add_child(skip)
	_bargain_box.add_child(strip)


func _defense_card(player: PlayerState, data: DefenseData) -> Control:
	var owned := _sim.defense_owned(data.id)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	box.add_child(_offer(_compact_spec(_Offers.defense(_sim, player, data), 200.0), "defense", data.id, true))
	if not owned:
		return box
	var repairs := HBoxContainer.new()
	repairs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	repairs.add_theme_constant_override("separation", 10)
	var half := _sim.repair_price(data.id, false)
	var full := _sim.repair_price(data.id, true)
	repairs.add_child(_repair_button(data.id, "Repair half  %d" % half, false, half > 0 and player.coins >= half))
	repairs.add_child(_repair_button(data.id, "Repair all  %d" % full, true, full > 0 and player.coins >= full))
	box.add_child(repairs)
	return box


func _survivor_card(player: PlayerState) -> Control:
	return _offer(_compact_spec(_Offers.survivor(_sim, player), 200.0), "survivor", "", true)


func _repair_button(id: String, text: String, full: bool, enabled: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 36)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("2A1C16"))
	button.add_theme_color_override("font_disabled_color", Color("6B5A48"))
	button.add_theme_stylebox_override("normal", _card_style(Color("E7D3A1"), Color("8A4E16")))
	button.add_theme_stylebox_override("hover", _card_style(Color("FFF1D0"), Color("C47A32")))
	button.add_theme_stylebox_override("pressed", _card_style(Color("D9C08A"), Color("8A4E16")))
	button.add_theme_stylebox_override("disabled", _card_style(Color("C9B89A"), Color("8A7A68")))
	button.pressed.connect(func() -> void:
		_emit("repair", id, full)
	)
	return button


func _paint_ready(sim: GameSimulation) -> void:
	for child in _ready_row.get_children():
		child.queue_free()
	for entry in sim.choosing_shop_names():
		var bits := entry.split("|")
		var name := bits[0] if bits.size() > 0 else entry
		var state := bits[1] if bits.size() > 1 else "shopping"
		var ready := state == "ready"
		var text := "%s  %s" % [name, "Ready" if ready else "Shopping"]
		var label := _label(text, 16, Color("1E6B3A") if ready else Color("8A4E16"))
		_ready_row.add_child(label)


func _offer(spec: Dictionary, action: String, id: String, clickable: bool, slot: int = -1) -> Control:
	var card = _Card.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.configure(spec)
	if clickable and str(spec.get("state", "")) == "buy":
		var picked := id
		var kind := action
		var slot_index := slot
		card.chosen.connect(func() -> void:
			_emit(kind, picked, true, slot_index)
		)
	return card


func _stack_offers(host: VBoxContainer, cards: Array, groups: PackedStringArray) -> void:
	var rows: Array = []
	var waiting := {}
	for i in cards.size():
		var group := groups[i] if i < groups.size() else ""
		if group == "":
			rows.append([cards[i]])
		elif waiting.has(group):
			rows.append([waiting[group], cards[i]])
			waiting.erase(group)
		else:
			waiting[group] = cards[i]
	for group in waiting.keys():
		rows.append([waiting[group]])
	var pending = null
	for row in rows:
		if row.size() == 2:
			if pending != null:
				host.add_child(_offer_row(pending, null))
				pending = null
			host.add_child(_Card.choice_pair(row[0], row[1]))
		elif pending == null:
			pending = row[0]
		else:
			host.add_child(_offer_row(pending, row[0]))
			pending = null
	if pending != null:
		host.add_child(_offer_row(pending, null))


func _offer_row(left: Control, right: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	if right != null:
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(right)
	else:
		var spacer := Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	return row


func _wire_focus(root: Node) -> void:
	var items: Array = []
	_collect_focus(root, items)
	if items.size() < 2:
		return
	for i in items.size():
		var item: Control = items[i]
		var prev: Control = items[(i - 1 + items.size()) % items.size()]
		var nxt: Control = items[(i + 1) % items.size()]
		item.focus_neighbor_top = item.get_path_to(prev)
		item.focus_neighbor_bottom = item.get_path_to(nxt)


func _collect_focus(node: Node, items: Array) -> void:
	if node == null or node.is_queued_for_deletion():
		return
	if is_instance_of(node, _Card):
		items.append(node)
		return
	if node is BaseButton and (node as BaseButton).focus_mode != Control.FOCUS_NONE and not (node as BaseButton).disabled:
		items.append(node)
		return
	for child in node.get_children():
		_collect_focus(child, items)


func _wire_replace_neighbors(root: Node) -> void:
	var row := _find_named(root, "ReplaceRow")
	if row == null:
		return
	var buttons: Array[Control] = []
	for child in row.get_children():
		if child is BaseButton:
			buttons.append(child)
	if buttons.size() < 2:
		return
	for i in buttons.size():
		var button: Control = buttons[i]
		var prev: Control = buttons[(i - 1 + buttons.size()) % buttons.size()]
		var nxt: Control = buttons[(i + 1) % buttons.size()]
		button.focus_neighbor_left = button.get_path_to(prev)
		button.focus_neighbor_right = button.get_path_to(nxt)


func _find_named(node: Node, node_name: String) -> Node:
	if node == null or node.is_queued_for_deletion():
		return null
	if str(node.name) == node_name:
		return node
	for child in node.get_children():
		var found := _find_named(child, node_name)
		if found != null:
			return found
	return null


func _collect_cards(node: Node, cards: Array) -> void:
	if node == null or node.is_queued_for_deletion():
		return
	if is_instance_of(node, _Card):
		cards.append(node)
		return
	for child in node.get_children():
		_collect_cards(child, cards)


func _open_pinned() -> void:
	if pinned_title == "":
		return
	var card = find_card(pinned_title)
	if card != null:
		card.reveal_stats()


func preview_lock(id: String, reason: String) -> void:
	preview_locks[id] = reason
	_key = ""


func pin_stats(title: String) -> void:
	pinned_title = title
	_key = ""


func find_card(title: String):
	return _find_card(self, title)


func _find_card(node: Node, title: String):
	if node == null or node.is_queued_for_deletion():
		return null
	if is_instance_of(node, _Card) and str(node.title_text) == title:
		return node
	for child in node.get_children():
		var found = _find_card(child, title)
		if found != null:
			return found
	return null


func _emit(action: String, id: String, full: bool, slot: int = -1) -> void:
	var closing := _replace_weapon_id != ""
	_replace_weapon_id = ""
	_replace_needs_focus = false
	if closing:
		_key = ""
	if on_action.is_valid():
		on_action.call(action, id, full, slot)
	if closing and _sim != null:
		refresh(_sim, _local_id)


func _player() -> PlayerState:
	if _sim == null:
		return null
	var player := _sim.player_by_id(_local_id)
	if player == null and not _sim.players.is_empty():
		return _sim.players[0]
	return player


func _clear(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


func _label(text: String, size: int, color: Color, wrap: bool = false) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


func _compact_spec(spec: Dictionary, width: float) -> Dictionary:
	spec["min_size"] = Vector2(width, 0)
	spec["compact"] = true
	spec["title_size"] = 18
	spec["summary_size"] = 15
	spec["action_size"] = 16
	return spec


func _style_small_button(button: Button) -> void:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 32)
	button.clip_text = false
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("2A1C16"))
	button.add_theme_color_override("font_hover_color", Color("2A1C16"))
	button.add_theme_color_override("font_disabled_color", Color("6B5A48"))
	button.add_theme_stylebox_override("normal", _slot_style(Color("E7D3A1"), Color("8A4E16")))
	button.add_theme_stylebox_override("hover", _slot_style(Color("FFF1D0"), Color("C47A32")))
	button.add_theme_stylebox_override("pressed", _slot_style(Color("D9C08A"), Color("8A4E16")))
	button.add_theme_stylebox_override("disabled", _slot_style(Color("C9B89A"), Color("8A7A68")))


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("F3E2C4")
	style.border_color = Color("C47A32")
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 12
	return style


func _slot_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := _card_style(fill, border)
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _card_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(14)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	return style
