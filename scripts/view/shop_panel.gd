extends Control

## The armory. Same cream cards as a level-up, laid out under the HUD so the
## coin line, the three columns, and Ready do not sit on top of each other.

var on_action: Callable = Callable()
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

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	visible = false


func refresh(sim: GameSimulation, local_id: int) -> void:
	_sim = sim
	_local_id = local_id
	var showing := sim != null and sim.phase == GameSimulation.Phase.SHOP
	visible = showing
	if not showing:
		_key = ""
		return
	var player := _player()
	if player == null:
		visible = false
		return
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
	_paint_ready(sim)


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
	for entry in _sim.choosing_shop_names():
		parts.append(entry)
	return "|".join(parts)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.offset_top = 168.0
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 70.0
	panel.offset_top = 176.0
	panel.offset_right = -110.0
	panel.offset_bottom = -20.0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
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
	_guns = _column(470.0)
	_guns.add_theme_constant_override("separation", 6)
	_upgrades = _column(700.0)
	_defenses = _column(470.0)
	row.add_child(_guns)
	row.add_child(_upgrades)
	row.add_child(_defenses)
	_ready_row = HBoxContainer.new()
	_ready_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ready_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ready_row.add_theme_constant_override("separation", 18)
	_ready_row.custom_minimum_size = Vector2(0, 36)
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
		var stats := AbilityRules.stats_for(_sim, player)
		var detail := "%s\nCharge %d kills. Tiers stay on this ability if you switch away." % [current.blurb, int(stats.get("cost", current.charge_cost))]
		equipped.add_child(_plain_card(current.display_name, detail, "In hand", Color("C47A32"), 210, 800))
		var up := AbilityRules.upgrade_for(_sim, current.id)
		if up != null:
			equipped.add_child(_ability_upgrade_card(player, up))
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
		others.add_child(_switch_card(player, data))


func _ability_upgrade_card(player: PlayerState, data: AbilityUpgradeData) -> Button:
	var have := int(player.ability_ranks.get(data.id, 0))
	var cost := AbilityRules.price(data, have)
	var detail := "%s\n%d / %d" % [data.effect_text, have, data.max_stacks]
	var action := "Maxed"
	var enabled := false
	if have < data.max_stacks:
		if player.coins >= cost:
			action = "Buy  %d" % cost
			enabled = true
		else:
			action = "Need %d" % cost
	var button := _card(data.display_name, detail, action, enabled, Color("3E6B8A"), 200, 800)
	if enabled:
		var picked := data.id
		button.pressed.connect(func() -> void:
			_emit("ability_upgrade", picked, true)
		)
	return button


func _switch_card(player: PlayerState, data: AbilityData) -> Button:
	var enabled := player.coins >= AbilityRules.SWITCH_COST
	var action := "Switch  %d" % AbilityRules.SWITCH_COST if enabled else "Need %d" % AbilityRules.SWITCH_COST
	var button := _card(data.display_name, data.blurb, action, enabled, Color("5C4030"), 150, 740)
	if enabled:
		var picked := data.id
		button.pressed.connect(func() -> void:
			_emit("ability", picked, true)
		)
	return button


func _plain_card(title: String, detail: String, action: String, accent: Color, min_height: float, min_width: float) -> Button:
	return _card(title, detail, action, false, accent, min_height, min_width)


func _fill_guns(player: PlayerState) -> void:
	_clear(_guns)
	_guns.add_child(_label("Guns", 26, Color("2A1C16")))
	var hand := _weapon_name(_loadout_id(player, player.active_slot))
	var holster := _weapon_name(_loadout_id(player, 1 - clampi(player.active_slot, 0, 1)))
	var carrying := _label("In hand  %s     Holster  %s" % [hand, holster], 22, Color("5C4030"))
	_guns.add_child(carrying)
	var ids: Array = _sim.weapons.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var left: WeaponData = _sim.weapons[a]
		var right: WeaponData = _sim.weapons[b]
		if left.slot == right.slot:
			return a < b
		return left.slot < right.slot
	)
	for id in ids:
		var data: WeaponData = _sim.weapons[id]
		if data.slot <= 0 and data.shop_price <= 0 and id != _sim.config.starting_weapon_id:
			continue
		_guns.add_child(_gun_card(player, data))
	var hint := _label("Space or Y swaps", 22, Color("5C4030"))
	_guns.add_child(hint)


func _gun_card(player: PlayerState, data: WeaponData) -> Control:
	var owned := player.owned_weapons.has(data.id)
	var carried := player.loadout.find(data.id)
	var in_hand := carried >= 0 and carried == player.active_slot
	var detail := _gun_detail(data)
	if in_hand:
		return _card(data.display_name, detail, "In hand", false, _accent(data.id), 128, 450)
	if carried >= 0:
		var draw := _card(data.display_name, detail, "Draw", true, _accent(data.id), 128, 450)
		var picked := data.id
		var slot_index := carried
		draw.pressed.connect(func() -> void:
			_emit("equip", picked, true, slot_index)
		)
		return draw
	var open_slot := player.loadout.find("") >= 0
	var can_pay := owned or (data.shop_price > 0 and player.coins >= data.shop_price)
	if data.shop_price <= 0 and not owned:
		return _card(data.display_name, detail, "Starter", false, _accent(data.id), 128, 450)
	if open_slot or not can_pay:
		var action := "Equip" if owned else "Need %d" % data.shop_price
		var enabled := owned
		if not owned and data.shop_price > 0:
			if can_pay:
				action = "Buy  %d" % data.shop_price
				enabled = true
			else:
				enabled = false
		var button := _card(data.display_name, detail, action, enabled, _accent(data.id), 128, 450)
		if enabled:
			var picked := data.id
			var kind := "equip" if owned else "weapon"
			button.pressed.connect(func() -> void:
				_emit(kind, picked, true, -1)
			)
		return button
	var block := VBoxContainer.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_theme_constant_override("separation", 6)
	var price := "Equip" if owned else "Buy  %d" % data.shop_price
	block.add_child(_info_block(data.display_name, detail, price, _accent(data.id), 450))
	block.add_child(_replace_row(player, data, owned))
	return block


func _gun_detail(data: WeaponData) -> String:
	var far_rate := Gunfire.far_shots_per_second(data)
	var rate := "%.2f/s" % data.shots_per_second
	if far_rate < data.shots_per_second - 0.01:
		rate = "%.2f–%.2f/s" % [data.shots_per_second, far_rate]
	var detail := "%d dmg   %s   mag %d   %.2fs   ±%.1f°" % [int(round(data.damage)), rate, data.magazine_size, data.reload_seconds, data.spread_degrees]
	if data.base_pierce > 0:
		detail += "   pierce %d" % data.base_pierce
	return detail


func _replace_row(player: PlayerState, data: WeaponData, owned: bool) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	column.add_child(_label("Replace which gun?", 22, Color("2A1C16")))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	for i in 2:
		var slot_index := i
		var picked := data.id
		var kind := "equip" if owned else "weapon"
		var button := Button.new()
		button.text = _weapon_name(_loadout_id(player, i))
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(210, 44)
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_color_override("font_color", Color("2A1C16"))
		button.add_theme_color_override("font_hover_color", Color("2A1C16"))
		button.add_theme_stylebox_override("normal", _slot_style(Color("E7D3A1"), Color("8A4E16")))
		button.add_theme_stylebox_override("hover", _slot_style(Color("FFF1D0"), Color("C47A32")))
		button.add_theme_stylebox_override("pressed", _slot_style(Color("D9C08A"), Color("8A4E16")))
		button.pressed.connect(func() -> void:
			_emit(kind, picked, true, slot_index)
		)
		row.add_child(button)
	column.add_child(row)
	return column


func _info_block(title: String, detail: String, action: String, accent: Color, min_width: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(min_width, 0)
	panel.add_theme_stylebox_override("panel", _card_style(Color("F6E7C8"), accent))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(_label(title, 24, Color("2A1C16")))
	var body := _label(detail, 18, Color("5C4030"))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(min_width - 40.0, 0)
	box.add_child(body)
	box.add_child(_label(action, 20, Color("8A4E16")))
	return panel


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
	for id in _sim.weapon_upgrades.keys():
		var data: WeaponUpgradeData = _sim.weapon_upgrades[id]
		if data != null and data.weapon_id == player.weapon_id:
			ids.append(data.id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var left: WeaponUpgradeData = _sim.weapon_upgrades[a]
		var right: WeaponUpgradeData = _sim.weapon_upgrades[b]
		if int(left.effect) == int(right.effect):
			return a < b
		return int(left.effect) < int(right.effect)
	)
	if ids.is_empty():
		_upgrades.add_child(_label("This gun has no shop upgrades.", 20, Color("6B4A28")))
		return
	var grid := HBoxContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("separation", 12)
	var left_col := VBoxContainer.new()
	var right_col := VBoxContainer.new()
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.custom_minimum_size = Vector2(320, 0)
	right_col.custom_minimum_size = Vector2(320, 0)
	left_col.add_theme_constant_override("separation", 10)
	right_col.add_theme_constant_override("separation", 10)
	grid.add_child(left_col)
	grid.add_child(right_col)
	_upgrades.add_child(grid)
	for i in ids.size():
		var data: WeaponUpgradeData = _sim.weapon_upgrades[ids[i]]
		var have := int(player.gun_ranks.get(data.id, 0))
		var cost := Economy.upgrade_price(data, have)
		var detail := "%s\n%d / %d" % [data.effect_text, have, data.max_stacks]
		var action := "Maxed"
		var enabled := false
		if have < data.max_stacks:
			if player.coins >= cost:
				action = "Buy  %d" % cost
				enabled = true
			else:
				action = "Need %d" % cost
		var card_h := 162.0 if ids.size() > 4 else 196.0
		var button := _card(data.display_name, detail, action, enabled, Color("C47A32"), card_h, 320)
		if enabled:
			var picked := data.id
			button.pressed.connect(func() -> void:
				_emit("upgrade", picked, true)
			)
		if i % 2 == 0:
			left_col.add_child(button)
		else:
			right_col.add_child(button)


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
	var hp := _sim.defense_hp(data.id)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	var detail := data.blurb
	if owned:
		detail = "%d / %d HP" % [int(round(hp)), int(round(data.max_hp))]
	var action := "Buy  %d" % data.price
	var enabled := player.coins >= data.price
	if owned:
		action = "Holding"
		enabled = false
	elif not enabled:
		action = "Need %d" % data.price
	var button := _card(data.display_name, detail, action, enabled, Color("8A5A32") if data.id == "boards" else Color("5C6A78"), 148, 440)
	if enabled:
		var picked := data.id
		button.pressed.connect(func() -> void:
			_emit("defense", picked, true)
		)
	box.add_child(button)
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


func _survivor_card(player: PlayerState) -> Button:
	var owned := _sim.survivor_count()
	var total := SurvivorLayout.slot_count()
	var weapon: WeaponData = _sim.weapons.get(_sim.config.starting_weapon_id)
	var rate := "2.55–0.92/s"
	var reload := "2.30s"
	if weapon != null:
		var far := Gunfire.far_shots_per_second(weapon)
		rate = "%.2f–%.2f/s" % [weapon.shots_per_second, far]
		reload = "%.2fs" % weapon.reload_seconds
	var damage := 24
	var magazine := 8
	if weapon != null:
		damage = int(round(weapon.damage))
		magazine = weapon.magazine_size
	var detail := "Upper windows. Starter pistol only, %d dmg, %s, mag %d, %s reload. No pistol upgrades." % [
		damage,
		rate,
		magazine,
		reload,
	]
	detail += "\n%d / %d standing." % [owned, total]
	var action := "All windows"
	var enabled := false
	if owned < total:
		var cost := _sim.survivor_price()
		if player.coins >= cost:
			action = "Buy  %d" % cost
			enabled = true
		else:
			action = "Need %d" % cost
	var button := _card("Survivor", detail, action, enabled, Color("6E3A28"), 168, 440)
	if enabled:
		button.pressed.connect(func() -> void:
			_emit("survivor", "", true)
		)
	return button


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


func _card(title: String, detail: String, action: String, enabled: bool, accent: Color, min_height: float = 188, min_width: float = 440) -> Button:
	var button := Button.new()
	button.clip_contents = true
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = not enabled
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var fill := Color("F6E7C8")
	var border := accent
	button.add_theme_stylebox_override("normal", _card_style(fill, border))
	button.add_theme_stylebox_override("hover", _card_style(Color("FFF6E4"), Color("F0A030")))
	button.add_theme_stylebox_override("pressed", _card_style(Color("E7D3A8"), accent))
	button.add_theme_stylebox_override("disabled", _card_style(Color("E4D3B4"), Color("8A7A68")))
	button.add_theme_stylebox_override("focus", _card_style(fill, border))
	var inset_l := 16.0
	var inset_t := 12.0
	var inset_r := 14.0
	var inset_b := 16.0
	var inner_w := maxf(min_width - inset_l - inset_r, 40.0)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = inset_l
	box.offset_top = inset_t
	box.offset_right = -inset_r
	box.offset_bottom = -inset_b
	box.add_theme_constant_override("separation", 4)
	button.add_child(box)
	var name := _label(title, 24, Color("2A1C16"))
	box.add_child(name)
	var body := _label(detail, 18, Color("5C4030"))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(inner_w, 0)
	box.add_child(body)
	var price := _label(action, 20, Color("8A4E16") if enabled else Color("6B5A48"))
	box.add_child(price)
	var font := body.get_theme_font("font")
	var name_h := font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, inner_w, 24).y
	var body_h := font.get_multiline_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, inner_w, 18).y
	var price_h := font.get_multiline_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, inner_w, 20).y
	var content_h := name_h + body_h + price_h + 8.0
	button.custom_minimum_size = Vector2(min_width, maxf(min_height, content_h + inset_t + inset_b))
	return button


func _emit(action: String, id: String, full: bool, slot: int = -1) -> void:
	if on_action.is_valid():
		on_action.call(action, id, full, slot)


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


func _accent(weapon_id: String) -> Color:
	match weapon_id:
		"rifle":
			return Color("8C3A2A")
		"smg":
			return Color("2E5A86")
		_:
			return Color("C47A32")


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
