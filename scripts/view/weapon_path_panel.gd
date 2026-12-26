extends RefCounted
class_name WeaponPathPanel

## Both upgrade paths for a gun, in the Armory and on the Weapons page.
## The Armory uses ShopCards. The Weapons page keeps the plain write-up.


const _SUMMARIES := {
	"tesla_a1_welder": "One more chain hop",
	"tesla_a2_capacitor": "Hold 1s, spend 2 charge",
	"tesla_a3_fork_conductive": "Charged foes",
	"tesla_a4_super": "Full damage, every 5th arc",
	"tesla_b1_hair": "Zaps freeze the target",
	"tesla_b2_ball": "Every 5th arc drops a ball",
	"tesla_b3_frank": "Some kills stand back up",
	"tesla_b4_alive": "Recharge calls a sky bolt",
	"censer_a1_coals": "Flame hits harder",
	"censer_a2_chain": "Reaches further down the hill",
	"censer_a3_thurible": "More fuel in the bowl",
	"censer_a4_holy": "The burn bites harder",
	"censer_b1_haze": "Smoke slows the porch",
	"censer_b2_embers": "A death lights the next one",
	"censer_b3_swing": "The stream sweeps",
	"censer_b4_souls": "Ghosts walk the hill",
	"pumpkin_a1_gourds": "The burst hits harder",
	"pumpkin_a2_burst": "A wider splash",
	"pumpkin_a3_rack": "Two more pumpkins",
	"pumpkin_a4_cluster": "Three mini bursts",
	"pumpkin_b1_grin": "The grin slows them",
	"pumpkin_b2_bounce": "One bounce, then the burst",
	"pumpkin_b3_seeds": "Seeds follow the burst",
	"pumpkin_b4_great": "Every 4th shot rolls",
	"organ_a1_pipes": "The wave hits harder",
	"organ_a2_bass": "The wave shoves harder",
	"organ_a3_bellows": "Three more notes",
	"organ_a4_finale": "The wave hits harder and shoves further",
	"organ_b1_offkey": "Hits stagger sideways",
	"organ_b2_choir": "Every 3rd note slows",
	"organ_b3_dance": "Skeletons dance",
	"organ_b4_toccata": "The last note shoves everyone",
	"chandelier_r1": "Puddle coats and slows harder",
	"chandelier_r2": "Orbs bounce downhill",
	"chandelier_r3": "Wax takes extra burn",
	"chandelier_r4": "Two orbs, longer puddles",
	"chandelier_r5": "Every 4th shot shatters",
	"phonograph_r1": "Two ricochets",
	"phonograph_r2": "Each bounce hits harder",
	"phonograph_r3": "Bounces stagger and interrupt",
	"phonograph_r4": "Four fast cyan discs",
	"phonograph_r5": "Final bounce shatters",
	"toaster_r1": "Hotter DING-pop",
	"toaster_r2": "Pops knock light bodies back",
	"toaster_r3": "Pops break gate swarms",
	"toaster_r4": "Two staggered toast-slugs",
	"toaster_r5": "Pop kills eject crust shards",
}
const _STATS := {
	"tesla_a1_welder": ["Chain targets 2 → 3", "Jump range 140 → 182"],
	"tesla_a2_capacitor": ["Bolt damage 52 → 130", "Charge spent 1 → 2"],
	"tesla_a3_fork_conductive": ["Charged 2s, +8% from other defenders"],
	"tesla_a4_super": ["Chain falloff 50% → 100%", "Overload every 5 arcs"],
	"tesla_b1_hair": ["Zap pause 0s → 0.2s"],
	"tesla_b2_ball": ["Ball damage 0 → 10/s", "Drops every 5 arcs"],
	"tesla_b3_frank": ["Rising kills 0% → 20%"],
	"tesla_b4_alive": ["Sky bolt 0 → 60"],
	"censer_a1_coals": ["Flame damage 12 → 13.2"],
	"censer_a2_chain": ["Hill reach 260 → 300"],
	"censer_a3_thurible": ["Fuel 60 → 80"],
	"censer_a4_holy": ["Burn 4/s for 2s → 8/s for 3s"],
	"censer_b1_haze": ["Smoke slow 0% → 15%", "Smoke lasts 1.5s"],
	"censer_b2_embers": ["Ember on a burning death"],
	"censer_b3_swing": ["Stream sweep 6° → 32°"],
	"censer_b4_souls": ["Ghost every 3 burning deaths", "Ghost burn 6/s"],
	"pumpkin_a1_gourds": ["Splash damage 150 → 168"],
	"pumpkin_a2_burst": ["Splash radius 120 → 135"],
	"pumpkin_a3_rack": ["Pumpkins 3 → 5", "Reload 1.75s → 1.58s"],
	"pumpkin_a4_cluster": ["Mini pumpkins 0 → 3", "Mini damage 20"],
	"pumpkin_b1_grin": ["Grin slow 0% → 20%", "Grin lasts 2s"],
	"pumpkin_b2_bounce": ["Bounces 0 → 1"],
	"pumpkin_b3_seeds": ["Seeds 0 → 5", "Seed damage 8"],
	"pumpkin_b4_great": ["Giant every 4 shots", "Squash 30, radius 140"],
	"organ_a1_pipes": ["Wave damage 55 → 61.6"],
	"organ_a2_bass": ["Push 36 → 52"],
	"organ_a3_bellows": ["Notes 5 → 8", "Reload 2.5s → 2.25s"],
	"organ_a4_finale": ["Wave damage ×1.5", "Extra push 24 px"],
	"organ_b1_offkey": ["Wobble 0s → 1s"],
	"organ_b2_choir": ["Choir slow 0% → 30%", "Every 3rd note"],
	"organ_b3_dance": ["Skeleton dance 0s → 0.8s"],
	"organ_b4_toccata": ["Screen push 64 px", "Stun 0.6s, cooldown 8s"],
}


static func _path_accent(path_id: String) -> Color:
	if path_id == "overcharge" or path_id == "consecrated" or path_id == "demolition" or path_id == "fortissimo":
		return Color("1F7A45")
	return Color("2E5A86")


static func shop_block(player: PlayerState, weapon: WeaponData, catalog: Dictionary, on_action: Callable) -> Control:
	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 4)
	root.add_child(_label("Rank 1 locks this gun", 18, Color("2A1C16")))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	root.add_child(row)
	for path_id in WeaponPaths.path_ids(catalog, weapon.id):
		row.add_child(_shop_path(player, weapon, catalog, path_id, on_action))
	return root


static func respec_card(player: PlayerState, weapon: WeaponData, catalog: Dictionary, on_action: Callable) -> ShopCard:
	return _respec_card(player, weapon, catalog, on_action)


static func _shop_path(player: PlayerState, weapon: WeaponData, catalog: Dictionary, path_id: String, on_action: Callable) -> Control:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	var accent := _path_accent(path_id)
	column.add_child(_label(WeaponPaths.path_name(catalog, weapon.id, path_id), 20, Color("2A1C16")))
	var length := WeaponPaths.ranks(catalog, weapon.id, path_id).size()
	var owned_rank := 0
	for rank_row in WeaponPaths.ranks(catalog, weapon.id, path_id):
		for data in rank_row:
			if int(player.gun_ranks.get(data.id, 0)) > 0:
				owned_rank = maxi(owned_rank, data.path_rank)
	for rank_row in WeaponPaths.ranks(catalog, weapon.id, path_id):
		var entries: Array = rank_row
		if entries.is_empty():
			continue
		if entries.size() == 1:
			column.add_child(_shop_card(player, entries[0], catalog, accent, on_action, length, owned_rank, Vector2(320, 0)))
		else:
			column.add_child(ShopCard.choice_pair(
				_shop_card(player, entries[0], catalog, accent, on_action, length, owned_rank, Vector2(156, 0), true),
				_shop_card(player, entries[1], catalog, accent, on_action, length, owned_rank, Vector2(156, 0), true)
			))
	return column


static func _shop_card(player: PlayerState, data: WeaponUpgradeData, catalog: Dictionary, accent: Color, on_action: Callable, length: int, owned_rank: int, min_size: Vector2, tight: bool = false) -> ShopCard:
	var have := int(player.gun_ranks.get(data.id, 0))
	var cost := Economy.upgrade_price(data, have)
	var reason := WeaponPaths.block_reason(player, data, catalog)
	var state := "buy"
	var action := "Buy"
	var price := str(cost)
	if have > 0:
		state = "owned"
		action = "Owned"
		price = ""
	elif reason != "":
		state = "locked"
		action = reason
		price = ""
	elif player.coins < cost:
		state = "broke"
		action = "Can't afford"
	var last := data.path_rank >= length and length >= 3
	var card := ShopCard.new()
	card.configure({
		"title": data.display_name,
		"summary": str(_SUMMARIES.get(data.id, data.effect_text.get_slice(".", 0))),
		"action": action,
		"price": price,
		"rank": owned_rank,
		"max_rank": length,
		"capstone": last and (state == "buy" or state == "broke"),
		"state": state,
		"accent": accent,
		"stats": PackedStringArray(_STATS.get(data.id, PackedStringArray([data.effect_text]))),
		"min_size": min_size,
		"title_size": 16 if tight else 18,
		"summary_size": 16 if tight else 18,
		"action_size": 16 if tight else 18,
		"compact": true,
		"inline_pips": not tight,
	})
	if state == "buy" and on_action.is_valid():
		card.chosen.connect(func() -> void:
			on_action.call("upgrade", data.id, true)
		)
	return card


static func _respec_card(player: PlayerState, weapon: WeaponData, catalog: Dictionary, on_action: Callable) -> ShopCard:
	var locked := WeaponPaths.locked_path(player, weapon.id, catalog)
	var spent := WeaponPaths.coins_spent(player, weapon.id, catalog)
	var refund := int(spent / WeaponPaths.REFUND_DIVISOR)
	var summary := "No path chosen."
	if locked != "":
		summary = "Clears %s. Refunds %d of %d spent." % [WeaponPaths.path_name(catalog, weapon.id, locked), refund, spent]
	var state := "locked"
	var action := "No path"
	var price := ""
	if locked != "" and player.coins >= weapon.respec_price:
		state = "buy"
		action = "Respec"
		price = str(weapon.respec_price)
	elif locked != "":
		state = "broke"
		action = "Need %d" % weapon.respec_price
		price = str(weapon.respec_price)
	var card := ShopCard.new()
	card.configure({
		"title": "Respec",
		"summary": summary,
		"action": action,
		"price": price,
		"state": state,
		"accent": Color("8A5A28"),
		"stats": PackedStringArray(["Clears the path lock", "Refunds half the coins spent"]),
		"min_size": Vector2(430, 0),
		"title_size": 20,
		"summary_size": 18,
		"action_size": 18,
		"compact": true,
	})
	if state == "buy" and on_action.is_valid():
		card.chosen.connect(func() -> void:
			on_action.call("respec", weapon.id, true)
		)
	return card


static func codex_block(weapon: WeaponData, catalog: Dictionary) -> Control:
	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 8)
	var note := _label("Rank 1 locks the path. Later ranks show up on the level-up screen.", 20, Color("6B4A28"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(note)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	root.add_child(row)
	for path_id in WeaponPaths.path_ids(catalog, weapon.id):
		var column := _path_column(null, weapon, catalog, path_id, false, Callable())
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(column)
	return root


static func _path_column(player: PlayerState, weapon: WeaponData, catalog: Dictionary, path_id: String, shop: bool, on_action: Callable) -> Control:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.custom_minimum_size = Vector2(330 if shop else 460, 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	var title := WeaponPaths.path_name(catalog, weapon.id, path_id)
	var accent := _path_accent(path_id)
	column.add_child(_label(title, 22, Color("2A1C16")))
	var locked := ""
	if player != null:
		locked = WeaponPaths.locked_path(player, weapon.id, catalog)
	for rank_row in WeaponPaths.ranks(catalog, weapon.id, path_id):
		var entries: Array = rank_row
		if entries.is_empty():
			continue
		if entries.size() == 1:
			column.add_child(_rank_card(player, weapon, entries[0], catalog, locked, shop, accent, on_action))
		else:
			var fork := _label("Pick one", 15, accent)
			column.add_child(fork)
			var side := HBoxContainer.new()
			side.mouse_filter = Control.MOUSE_FILTER_IGNORE
			side.add_theme_constant_override("separation", 6)
			column.add_child(side)
			for data in entries:
				var card := _rank_card(player, weapon, data, catalog, locked, shop, accent, on_action)
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				side.add_child(card)
	if locked != "" and locked != path_id:
		column.modulate = Color(0.72, 0.72, 0.72, 1.0)
	return column


static func _rank_card(player: PlayerState, weapon: WeaponData, data: WeaponUpgradeData, catalog: Dictionary, locked: String, shop: bool, accent: Color, on_action: Callable) -> Button:
	var have := 0
	if player != null:
		have = int(player.gun_ranks.get(data.id, 0))
	var cost := Economy.upgrade_price(data, have)
	var reason := ""
	if player != null:
		reason = WeaponPaths.block_reason(player, data, catalog)
	var action := "%d coins" % data.price
	var enabled := false
	if not shop:
		action = "Rank %d · %d coins" % [data.path_rank, data.price]
		if data.fork_id != "":
			action = "Fork · %d coins" % data.price
	elif have > 0:
		action = "Owned"
	elif reason != "":
		action = reason
	elif player != null and player.coins >= cost:
		action = "Buy  %d" % cost
		enabled = true
	else:
		action = "Need %d" % cost
	var detail := data.effect_text
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = not enabled
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_contents = true
	var fill := Color("F6E7C8")
	button.add_theme_stylebox_override("normal", _style(fill, accent))
	button.add_theme_stylebox_override("hover", _style(Color("FFF6E4"), Color("F0A030")))
	button.add_theme_stylebox_override("pressed", _style(Color("E7D3A8"), accent))
	button.add_theme_stylebox_override("disabled", _style(Color("E4D3B4"), Color("8A7A68")))
	button.add_theme_stylebox_override("focus", _style(fill, accent))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 10.0
	box.offset_top = 6.0
	box.offset_right = -8.0
	box.offset_bottom = -6.0
	box.add_theme_constant_override("separation", 2)
	button.add_child(box)
	var name_size := 18 if shop else 22
	var body_size := 14 if shop else 18
	box.add_child(_label(data.display_name, name_size, Color("2A1C16")))
	var body := _label(detail, body_size, Color("5C4030"))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	box.add_child(_label(action, body_size + 1, Color("8A4E16") if enabled else Color("6B5A48")))
	button.custom_minimum_size = Vector2(150 if data.fork_id != "" else 300, 86 if shop else 108)
	if enabled:
		var picked := data.id
		button.pressed.connect(func() -> void:
			if on_action.is_valid():
				on_action.call("upgrade", picked, true)
		)
	return button


static func _respec_button(player: PlayerState, weapon: WeaponData, catalog: Dictionary, on_action: Callable) -> Button:
	var locked := WeaponPaths.locked_path(player, weapon.id, catalog)
	var spent := WeaponPaths.coins_spent(player, weapon.id, catalog)
	var refund := int(spent / WeaponPaths.REFUND_DIVISOR)
	var detail := "No path chosen."
	if locked != "":
		detail = "Clears %s. Refunds %d of %d spent." % [WeaponPaths.path_name(catalog, weapon.id, locked), refund, spent]
	var enabled := locked != "" and player.coins >= weapon.respec_price
	var action := "Respec  %d" % weapon.respec_price
	if locked == "":
		action = "No path"
	elif not enabled:
		action = "Need %d" % weapon.respec_price
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = not enabled
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_contents = true
	var accent := Color("8A4E16")
	button.add_theme_stylebox_override("normal", _style(Color("F6E7C8"), accent))
	button.add_theme_stylebox_override("hover", _style(Color("FFF6E4"), Color("F0A030")))
	button.add_theme_stylebox_override("pressed", _style(Color("E7D3A8"), accent))
	button.add_theme_stylebox_override("disabled", _style(Color("E4D3B4"), Color("8A7A68")))
	button.add_theme_stylebox_override("focus", _style(Color("F6E7C8"), accent))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12.0
	box.offset_top = 6.0
	box.offset_right = -10.0
	box.offset_bottom = -6.0
	box.add_theme_constant_override("separation", 2)
	button.add_child(box)
	box.add_child(_label("Respec", 18, Color("2A1C16")))
	var body := _label(detail, 14, Color("5C4030"))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	box.add_child(_label(action, 16, Color("8A4E16") if enabled else Color("6B5A48")))
	button.custom_minimum_size = Vector2(660, 78)
	if enabled:
		var picked := weapon.id
		button.pressed.connect(func() -> void:
			if on_action.is_valid():
				on_action.call("respec", picked, true)
		)
	return button


static func _label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return node


static func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style
