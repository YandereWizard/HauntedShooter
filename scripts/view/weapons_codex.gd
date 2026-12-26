extends Control

## Main-menu gun book. Every number is read from the weapon and upgrade resources.

signal back_pressed

var _db: ContentDB
var _weapon_id := ""
var _list: VBoxContainer
var _detail: VBoxContainer
var _buttons: Array[Button] = []
var _back: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func open(db: ContentDB) -> void:
	_db = db
	visible = true
	_weapon_id = ""
	_fill_list()
	var first := _first_id()
	if first != "":
		_select(first)


func select_weapon(weapon_id: String) -> void:
	if _db == null or not _db.weapons.has(weapon_id):
		return
	_select(weapon_id)


func focus_current() -> void:
	for button in _buttons:
		if str(button.get_meta("weapon_id", "")) == _weapon_id:
			button.grab_focus()
			return
	if _back != null:
		_back.grab_focus()


func _build() -> void:
	var panel := PanelContainer.new()
	panel.offset_left = 36.0
	panel.offset_top = 16.0
	panel.offset_right = 1884.0
	panel.offset_bottom = 1064.0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	var title := _label("Weapons", 44, Color("2A1C16"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_back = Button.new()
	_back.text = "Back"
	_back.focus_mode = Control.FOCUS_ALL
	_back.custom_minimum_size = Vector2(220, 56)
	_back.add_theme_font_size_override("font_size", 26)
	_style_button(_back, false, true)
	_back.pressed.connect(func() -> void:
		back_pressed.emit()
	)
	header.add_child(_back)
	var note := _label("You carry one gun. Each shop offers three guns you are not holding. Buying or equipping a gun replaces the one in hand. Bought guns stay owned, so you can switch back in a later shop. Weapon paths are chosen when you level up.", 20, Color("6B4A28"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	column.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(380, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(360, 0)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_theme_constant_override("separation", 6)
	body.add_child(_detail)


func _fill_list() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	for id in _weapon_ids():
		var data: WeaponData = _db.weapons[id]
		var button := Button.new()
		button.focus_mode = Control.FOCUS_ALL
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(340, 118)
		button.set_meta("weapon_id", data.id)
		button.add_theme_font_size_override("font_size", 26)
		var picked := data.id
		button.pressed.connect(func() -> void:
			_select(picked)
		)
		button.focus_entered.connect(func() -> void:
			if _weapon_id != picked:
				_select(picked)
		)
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 14.0
		box.offset_top = 10.0
		box.offset_right = -12.0
		box.offset_bottom = -10.0
		box.add_theme_constant_override("separation", 2)
		button.add_child(box)
		box.add_child(_label(data.display_name, 30, Color("2A1C16")))
		var blurb := Gunfire.rate_blurb(data)
		if data.unlock_wave > 0:
			blurb = "Unlocks wave %d · %d coins" % [data.unlock_wave, data.shop_price]
		var need := MetaProgression.weapon_unlock_level(data.id)
		var profile := MetaProgression.load_profile()
		if not MetaProgression.weapon_open(data.id, int(profile.get("account_level", 1))):
			blurb = "Account Level %d · locked" % need
		var sub := _label(blurb, 20, Color("5C4030"))
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(sub)
		_list.add_child(button)
		_buttons.append(button)
	_wire_focus()
	_paint_selection()


func _wire_focus() -> void:
	var chain: Array[Button] = []
	for button in _buttons:
		chain.append(button)
	if _back != null:
		chain.append(_back)
	for i in chain.size():
		var button := chain[i]
		var prev := chain[(i - 1 + chain.size()) % chain.size()]
		var nxt := chain[(i + 1) % chain.size()]
		button.focus_neighbor_top = button.get_path_to(prev)
		button.focus_neighbor_bottom = button.get_path_to(nxt)
		button.focus_neighbor_left = button.get_path()
		button.focus_neighbor_right = button.get_path()


func _select(weapon_id: String) -> void:
	_weapon_id = weapon_id
	_fill_detail()
	_paint_selection()


func _fill_detail() -> void:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	var data: WeaponData = _db.weapons.get(_weapon_id)
	if data == null:
		return
	var name := _label(data.display_name, 36, Color("2A1C16"))
	_detail.add_child(name)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 3)
	_detail.add_child(grid)
	_pair(grid, "Damage", "%.0f" % data.damage)
	_pair(grid, "Fire rate", Gunfire.rate_blurb(data))
	_pair(grid, "Magazine", "%d" % data.magazine_size)
	_pair(grid, "Reload", "%.2fs" % data.reload_seconds)
	_pair(grid, "Pierce", "%d" % data.base_pierce)
	if data.id == "blunderbuss" or data.id == "shotgun":
		_pair(grid, "Range", "Any range, falloff down the hill")
	else:
		_pair(grid, "Range", "%.0f" % data.max_range)
	if data.id == "censer":
		_pair(grid, "Hill reach", "%.0f px past the porch" % data.max_range)
		_pair(grid, "Burn", "4/s for 2s")
	elif data.id == "pumpkin":
		_pair(grid, "Splash", "%.0f px" % HordeGuns.SPLASH_RADIUS)
	elif data.id == "organ":
		_pair(grid, "Push", "%.0f px down the hill" % HordeGuns.ORGAN_PUSH)
	_pair(grid, "Bullet speed", "Hitscan" if data.projectile_speed <= 0.0 else "%.0f" % data.projectile_speed)
	var cost := "Starter" if data.shop_price <= 0 else "%d coins" % data.shop_price
	if data.unlock_wave > 0:
		cost += " · wave %d" % data.unlock_wave
	_pair(grid, "Cost", cost)
	var need := MetaProgression.weapon_unlock_level(data.id)
	var have := int(MetaProgression.load_profile().get("account_level", 1))
	if not MetaProgression.weapon_open(data.id, have):
		_pair(grid, "Account", "Unlocks at Level %d" % need)
	elif MetaProgression.sandbox_on() and have < need:
		_pair(grid, "Account", "Unlocked · Sandbox Mode")
	else:
		_pair(grid, "Account", "Unlocked at Level %d" % need)
	if data.id == "smg":
		_pair(grid, "Spread", "%.2f° near, %.2f° far" % [data.spread_degrees, _far_cone(data)])
	else:
		_pair(grid, "Close cone", "±%.2f°" % data.spread_degrees)
		_pair(grid, "Far cone", "±%.2f°" % _far_cone(data))
	_pair(grid, "Bloom", "+%.2f° per shot" % data.bloom_per_shot)
	_pair(grid, "Bloom cap", "+%.2f°" % data.bloom_max)
	_pair(grid, "Recovery", "%.2f°/s" % data.bloom_recover)
	_pair(grid, "At range", Gunfire.range_blurb(data))
	var heading := _label("Upgrades", 28, Color("2A1C16"))
	_detail.add_child(heading)
	if data.tagline != "":
		var line := _label(data.tagline, 22, Color("5C4030"))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(line)
	var tracks := _tracks(data.id)
	var flat: Array[WeaponUpgradeData] = []
	var pathed := false
	for track in tracks:
		if track.path_id != "":
			pathed = true
		else:
			flat.append(track)
	if flat.is_empty() and not pathed:
		_detail.add_child(_label("This gun has no level-up paths.", 22, Color("6B4A28")))
		return
	if pathed:
		_detail.add_child(WeaponPathPanel.codex_block(data, _db.weapon_upgrades))
	if flat.is_empty():
		return
	tracks = flat
	var pending: WeaponUpgradeData = null
	for track in tracks:
		if track.max_stacks >= 4:
			if pending != null:
				_detail.add_child(_track_pair(pending, null))
				pending = null
			_detail.add_child(_track_row(track))
		elif pending == null:
			pending = track
		else:
			_detail.add_child(_track_pair(pending, track))
			pending = null
	if pending != null:
		_detail.add_child(_track_row(pending))


func _track_pair(left: WeaponUpgradeData, right: WeaponUpgradeData) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	var first := _track_row(left)
	first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(first)
	if right != null:
		var second := _track_row(right)
		second.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(second)
	else:
		var spacer := Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	return row


func _track_row(data: WeaponUpgradeData) -> Control:
	var row := VBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 4)
	var title := _label("%s  ·  %s" % [data.display_name, data.effect_text], 23, Color("2A1C16"))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	var ranks := HBoxContainer.new()
	ranks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ranks.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ranks.add_theme_constant_override("separation", 10)
	row.add_child(ranks)
	for index in data.max_stacks:
		var chip := PanelContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.size_flags_vertical = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 72)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", _chip_style())
		var text := _label(Gunfire.upgrade_rank_text(data, index), 20, Color("3A291C"))
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.size_flags_vertical = Control.SIZE_EXPAND_FILL
		chip.add_child(text)
		ranks.add_child(chip)
	return row


func _pair(grid: GridContainer, key: String, value: String) -> void:
	var name := _label(key, 23, Color("6B4A28"))
	name.custom_minimum_size = Vector2(176, 0)
	grid.add_child(name)
	var number := _label(value, 23, Color("2A1C16"))
	number.custom_minimum_size = Vector2(430, 0)
	number.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grid.add_child(number)


func _paint_selection() -> void:
	for button in _buttons:
		var selected := str(button.get_meta("weapon_id", "")) == _weapon_id
		_style_button(button, selected, false)


func _style_button(button: Button, selected: bool, back: bool) -> void:
	var fill := Color("F6E7C8")
	var border := Color("8A4E16")
	var font := Color("2A1C16")
	if selected:
		fill = Color("F0C36A")
		border = Color("8A3A12")
	elif back:
		fill = Color("E7D3A1")
	var focus_fill := fill.lightened(0.12)
	button.add_theme_color_override("font_color", font)
	button.add_theme_color_override("font_hover_color", font)
	button.add_theme_color_override("font_focus_color", font)
	button.add_theme_color_override("font_pressed_color", font)
	button.add_theme_stylebox_override("normal", _card_style(fill, border))
	button.add_theme_stylebox_override("hover", _card_style(fill.lightened(0.08), Color("C47A32")))
	button.add_theme_stylebox_override("pressed", _card_style(fill.darkened(0.06), border))
	button.add_theme_stylebox_override("focus", _card_style(focus_fill, Color("F0A030")))


func _weapon_ids() -> Array[String]:
	var ids: Array[String] = []
	for id in _db.weapons.keys():
		var data: WeaponData = _db.weapons[id]
		if data.slot <= 0 and data.shop_price <= 0 and id != _db.config.starting_weapon_id:
			continue
		ids.append(data.id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var left: WeaponData = _db.weapons[a]
		var right: WeaponData = _db.weapons[b]
		if left.slot == right.slot:
			return a < b
		return left.slot < right.slot
	)
	return ids


func _first_id() -> String:
	var ids := _weapon_ids()
	if ids.is_empty():
		return ""
	return ids[0]


func _tracks(weapon_id: String) -> Array[WeaponUpgradeData]:
	var tracks: Array[WeaponUpgradeData] = []
	for id in _db.weapon_upgrades.keys():
		var data: WeaponUpgradeData = _db.weapon_upgrades[id]
		if data != null and data.weapon_id == weapon_id:
			tracks.append(data)
	tracks.sort_custom(func(a: WeaponUpgradeData, b: WeaponUpgradeData) -> bool:
		if int(a.effect) == int(b.effect):
			return a.id < b.id
		return int(a.effect) < int(b.effect)
	)
	return tracks


func _far_cone(data: WeaponData) -> float:
	if data.spread_far_degrees > 0.0:
		return data.spread_far_degrees
	return data.spread_degrees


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


func _card_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(12)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _chip_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("F8EDD4")
	style.border_color = Color("C4A574")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
