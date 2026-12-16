extends Control

## The armory. Cards are [ShopCard]: a short line on the face, exact stats on
## the info mark. Laid out under the HUD so the coin line, the columns, and
## Ready do not sit on top of each other.

const _Card := preload("res://scripts/view/shop_card.gd")
const _Offers := preload("res://scripts/view/armory_offers.gd")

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
var _ready_row: HBoxContainer
var _ready_button: Button
var _main_row: HBoxContainer
var _ability_body: HBoxContainer
var page := "guns"
## Gun waiting on a "Replace which gun?" choice. Empty until Buy or Equip.
var _replace_weapon_id := ""
var _replace_needs_focus := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if _root == null:
		_build()
	visible = false


func refresh(sim: GameSimulation, local_id: int) -> void:
	if _root == null:
		_build()
	_sim = sim
	_local_id = local_id
	var showing := sim != null and sim.phase == GameSimulation.Phase.SHOP
	visible = showing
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
	_sub.text = "Wave %d is clear.  %d coins.  Next wave in %d." % [sim.wave_index + 1, player.coins, maxi(ceili(left), 1)]
	var key := page + "|" + _fingerprint(player, left)
	_ready_button.text = "Ready" if not player.shop_ready else "Waiting"
	_ready_button.disabled = player.shop_ready
	if key == _key:
		_paint_ready(sim)
		return
	_key = key
	var abilities := page == "ability"
	if _main_row != null:
		_main_row.visible = not abilities
	if _ability_body != null:
		_ability_body.visible = abilities
	if abilities:
		_fill_abilities(player)
	else:
		_fill_guns(player)
		_fill_upgrades(player)
		_fill_defenses(player)
	_wire_focus(_ability_body if abilities else _main_row)
	_wire_replace_neighbors(_guns)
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
	parts.append("replace:" + _replace_weapon_id)
	var lock_ids: Array = preview_locks.keys()
	lock_ids.sort()
	for id in lock_ids:
		parts.append("lock:%s:%s" % [str(id), str(preview_locks[id])])
	for entry in _sim.choosing_shop_names():
		parts.append(entry)
	return "|".join(parts)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.03, 0.02, 0.06, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.offset_top = 168.0
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_blank_click)
	_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 70.0
	panel.offset_top = 176.0
	panel.offset_right = -110.0
	panel.offset_bottom = -20.0
	panel.name = "Sheet"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_blank_click)
	panel.add_theme_stylebox_override("panel", _panel_style())
	_root.add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_theme_constant_override("separation", 12)
	column.add_child(title_row)
	_title = _label("The Armory", 40, Color("2A1C16"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_title)
	title_row.add_child(_tab("Guns", "guns"))
	title_row.add_child(_tab("Ability", "ability"))
	_sub = _label("", 22, Color("6B4A28"))
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_sub)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	_main_row = row
	_ability_body = HBoxContainer.new()
	_ability_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability_body.add_theme_constant_override("separation", 18)
	_ability_body.visible = false
	column.add_child(_ability_body)
	_guns = _column(520.0)
	_guns.add_theme_constant_override("separation", 6)
	_upgrades = _column(660.0)
	_defenses = _column(450.0)
	row.add_child(_guns)
	row.add_child(_upgrades)
	row.add_child(_defenses)
	_ready_row = HBoxContainer.new()
	_ready_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ready_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ready_row.add_theme_constant_override("separation", 18)
	_ready_row.custom_minimum_size = Vector2(0, 24)
	column.add_child(_ready_row)
	var button_row := CenterContainer.new()
	button_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(button_row)
	_ready_button = Button.new()
	_ready_button.text = "Ready"
	_ready_button.custom_minimum_size = Vector2(280, 58)
	_ready_button.focus_mode = Control.FOCUS_NONE
	_ready_button.add_theme_font_size_override("font_size", 28)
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


func _column(width: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(width, 0)
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	return box


func _tab(text: String, id: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(180, 48)
	button.add_theme_font_size_override("font_size", 22)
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


func _fill_abilities(player: PlayerState) -> void:
	_clear(_ability_body)
	var equipped := VBoxContainer.new()
	equipped.custom_minimum_size = Vector2(820, 0)
	equipped.mouse_filter = Control.MOUSE_FILTER_IGNORE
	equipped.add_theme_constant_override("separation", 10)
	var others := VBoxContainer.new()
	others.custom_minimum_size = Vector2(760, 0)
	others.mouse_filter = Control.MOUSE_FILTER_IGNORE
	others.add_theme_constant_override("separation", 10)
	_ability_body.add_child(equipped)
	_ability_body.add_child(others)
	equipped.add_child(_label("Equipped", 26, Color("2A1C16")))
	var current: AbilityData = _sim.abilities.get(player.ability_id)
	if current != null:
		equipped.add_child(_offer(_Offers.ability_equipped(_sim, player, current), "", "", false))
		var up := AbilityRules.upgrade_for(_sim, current.id)
		if up != null:
			equipped.add_child(_offer(_Offers.ability_upgrade(_sim, player, up), "ability_upgrade", up.id, true))
	others.add_child(_label("Switch  ·  %d coins" % AbilityRules.SWITCH_COST, 26, Color("2A1C16")))
	var note := _label("Switching clears the meter. Ranks you already bought stay on each ability.", 18, Color("6B4A28"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	others.add_child(note)
	for id in ["flask", "salt", "spectral", "lantern"]:
		if id == player.ability_id:
			continue
		var data: AbilityData = _sim.abilities.get(id)
		if data == null:
			continue
		others.add_child(_offer(_Offers.ability_switch(_sim, player, data), "ability", data.id, true))


func _fill_guns(player: PlayerState) -> void:
	_clear(_guns)
	_guns.add_child(_label("Guns", 26, Color("2A1C16")))
	var hand_index := clampi(player.active_slot, 0, 1)
	var holster_index := 1 - hand_index
	var carrying := _label("In hand  %s     Holster  %s" % [_weapon_name(_loadout_id(player, hand_index)), _weapon_name(_loadout_id(player, holster_index))], 22, Color("5C4030"))
	_guns.add_child(carrying)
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
	_guns.add_child(_label("Today's offers", 26, Color("2A1C16")))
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
		_guns.add_child(_label("Nothing else today.", 20, Color("6B4A28")))
	var hint := _label("Space or Y swaps", 22, Color("5C4030"))
	_guns.add_child(hint)
	var equipped: WeaponData = _sim.weapons.get(player.weapon_id)
	if equipped != null and WeaponPaths.has_paths(_sim.weapon_upgrades, equipped.id):
		_guns.add_child(WeaponPathPanel.respec_card(player, equipped, _sim.weapon_upgrades, on_action))


func _held_card(player: PlayerState, data: WeaponData, in_hand: bool, narrow: bool) -> Control:
	var spec: Dictionary = _gun_spec(player, data)
	if narrow:
		spec["min_size"] = Vector2(248, 0)
	if in_hand:
		spec["state"] = "owned"
		spec["action"] = "In hand"
		spec["price"] = ""
		return _offer(spec, "equip", data.id, false)
	spec["state"] = "buy"
	spec["action"] = "Draw"
	spec["price"] = ""
	var slot := player.loadout.find(data.id)
	return _offer(spec, "equip", data.id, true, slot)


func _offer_block(player: PlayerState, data: WeaponData) -> Control:
	var spec: Dictionary = _gun_spec(player, data)
	var owned := player.owned_weapons.has(data.id)
	if not owned and data.unlock_wave > 0 and not _sim.weapon_unlocked(data):
		spec["state"] = "locked"
		spec["action"] = "Unlocks wave %d" % data.unlock_wave
		spec["price"] = ""
	var block := VBoxContainer.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_theme_constant_override("separation", 6)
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
	return block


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
	column.add_child(_label("Replace which gun?", 22, Color("2A1C16")))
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
	button.custom_minimum_size = Vector2(0, 52)
	button.add_theme_font_size_override("font_size", 22)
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
	spec["min_size"] = Vector2(500, 0)
	spec["compact"] = true
	spec["title_size"] = 22
	spec["summary_size"] = 18
	spec["action_size"] = 20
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
	var title := "Upgrades"
	if weapon != null:
		title = "%s upgrades" % weapon.display_name
	_upgrades.add_child(_label(title, 26, Color("2A1C16")))
	var ids: Array = []
	var path_ids: Array = []
	for id in _sim.weapon_upgrades.keys():
		var data: WeaponUpgradeData = _sim.weapon_upgrades[id]
		if data == null or data.weapon_id != player.weapon_id:
			continue
		if data.path_id != "":
			path_ids.append(data.id)
		else:
			ids.append(data.id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var left: WeaponUpgradeData = _sim.weapon_upgrades[a]
		var right: WeaponUpgradeData = _sim.weapon_upgrades[b]
		if int(left.effect) == int(right.effect):
			return a < b
		return int(left.effect) < int(right.effect)
	)
	if ids.is_empty() and path_ids.is_empty():
		_upgrades.add_child(_label("This gun has no shop upgrades.", 20, Color("6B4A28")))
		return
	if not path_ids.is_empty() and weapon != null:
		_upgrades.add_child(WeaponPathPanel.shop_block(player, weapon, _sim.weapon_upgrades, on_action))
	if ids.is_empty():
		return
	var grid := VBoxContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("separation", 10)
	_upgrades.add_child(grid)
	var cards: Array = []
	var groups := PackedStringArray()
	for i in ids.size():
		var data: WeaponUpgradeData = _sim.weapon_upgrades[ids[i]]
		cards.append(_offer(_Offers.weapon_upgrade(_sim, player, data, preview_locks), "upgrade", data.id, true))
		groups.append(_Offers.choice_group(data))
	_stack_offers(grid, cards, groups)


func _fill_defenses(player: PlayerState) -> void:
	_clear(_defenses)
	_defenses.add_child(_label("Defenses", 26, Color("2A1C16")))
	for id in ["boards", "gate"]:
		var data: DefenseData = _sim.defense_defs.get(id)
		if data == null:
			continue
		_defenses.add_child(_defense_card(player, data))
	_defenses.add_child(_label("Survivors", 26, Color("2A1C16")))
	_defenses.add_child(_survivor_card(player))


func _defense_card(player: PlayerState, data: DefenseData) -> Control:
	var owned := _sim.defense_owned(data.id)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	box.add_child(_offer(_Offers.defense(_sim, player, data), "defense", data.id, true))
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
	return _offer(_Offers.survivor(_sim, player), "survivor", "", true)


func _repair_button(id: String, text: String, full: bool, enabled: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(230, 48)
	button.add_theme_font_size_override("font_size", 18)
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
		var label := _label(text, 20, Color("1E6B3A") if ready else Color("8A4E16"))
		_ready_row.add_child(label)


func _offer(spec: Dictionary, action: String, id: String, clickable: bool, slot: int = -1) -> Control:
	var card = _Card.new()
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


func _label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return node


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("F3E2C4")
	style.border_color = Color("C47A32")
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 16
	style.content_margin_bottom = 16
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
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 16
	return style
