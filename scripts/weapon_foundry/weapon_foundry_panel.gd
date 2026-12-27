extends Control
class_name WeaponFoundryPanel

## Between-wave comic workbench. Spend ectoplasm souls on four visual and
## mechanical mod slots for the gun in hand, then Ready for the next wave.

signal closed
signal next_wave_requested(wave: int, stats: Dictionary)
signal mod_fitted(weapon_id: String, slot_id: String, rank: int)

const Catalog := preload("res://scripts/weapon_foundry/weapon_foundry_catalog.gd")
const StoreScript := preload("res://scripts/weapon_foundry/weapon_foundry_store.gd")
const Ink := preload("res://scripts/weapon_foundry/weapon_foundry_ink.gd")
const Math := preload("res://scripts/weapon_foundry/weapon_foundry_math.gd")
const Wave := preload("res://scripts/weapon_foundry/weapon_foundry_wave.gd")
const PreviewScript := preload("res://scripts/weapon_foundry/weapon_foundry_preview.gd")
const StatCardScript := preload("res://scripts/weapon_foundry/weapon_foundry_stat_card.gd")
const SfxScript := preload("res://scripts/weapon_foundry/weapon_foundry_sfx.gd")

const TEST_STORE := "user://weapon_foundry.json"

var store: WeaponFoundryStore
var selected_slot := Catalog.SLOT_BAYONET

var _souls_label: Label
var _banner_label: Label
var _status_label: Label
var _weapon_label: Label
var _slot_title: Label
var _slot_blurb: Label
var _slot_rank: Label
var _fit_btn: Button
var _ready_btn: Button
var _sizzle_btn: Button
var _preview: WeaponFoundryPreview
var _stat_card: WeaponFoundryStatCard
var _sfx: WeaponFoundrySfx
var _stamp: Label
var _stamp_timer := 0.0
var _weapon_buttons: Dictionary = {}
var _slot_cards: Dictionary = {}
var _qa_shot := ""


func _ready() -> void:
	Ink.fill_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	store = StoreScript.new(TEST_STORE)
	store.load_from_disk()
	if not store.between_wave:
		Wave.open_after_wave(store, maxi(store.wave, 1))
	_parse_cli()
	_build()
	_refresh()
	if _qa_shot != "":
		call_deferred("_run_qa_shot")


func _process(delta: float) -> void:
	if _stamp_timer <= 0.0:
		return
	_stamp_timer -= delta
	if _stamp_timer <= 0.0 and _stamp != null:
		_stamp.visible = false
		_stamp.scale = Vector2.ONE


func open_store(next_store: WeaponFoundryStore) -> void:
	if next_store != null:
		store = next_store
	_refresh()


func selected_weapon() -> String:
	return store.equipped if store != null else Catalog.STARTING_WEAPON


func select_weapon(weapon_id: String) -> void:
	if store == null:
		return
	if not store.owned.has(weapon_id):
		store.own_weapon(weapon_id)
	store.equip_weapon(weapon_id)
	_refresh()


func select_slot(slot_id: String) -> void:
	if not Catalog.has_mod(slot_id):
		return
	selected_slot = slot_id
	_refresh()


func fit_selected() -> bool:
	if store == null:
		return false
	var ok := store.buy_equipped(selected_slot)
	if ok:
		store.save()
		_juice_purchase()
		mod_fitted.emit(store.equipped, selected_slot, store.rank_of(store.equipped, selected_slot))
	else:
		if _sfx != null:
			_sfx.play_deny()
		_status_label.text = store.last_error.capitalize()
	_refresh()
	return ok


func ready_next_wave() -> Dictionary:
	if store == null:
		return {}
	if not store.between_wave:
		Wave.open_after_wave(store, maxi(store.wave, 1))
	var result := Wave.ready_for_next_wave(store)
	store.save()
	if _sfx != null:
		_sfx.play_ready()
	next_wave_requested.emit(int(result.get("wave", store.wave)), store.stats_of(store.equipped))
	_refresh()
	return result


func preview_sizzle() -> Dictionary:
	var stats := store.stats_of(store.equipped)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17 + store.rank_of(store.equipped, Catalog.SLOT_SALT) * 13
	var roll := Math.roll_sizzle(stats, rng)
	if bool(roll.get("proc", false)):
		_preview.pop_shout("SIZZLE!")
		if _sfx != null:
			_sfx.play_fit("salt")
		_status_label.text = "Holy salt proc! SIZZLE! +%d" % int(roll.get("bonus", 0))
	else:
		_status_label.text = "Salt fizzled. Fit more Holy Salt Shells for a louder SIZZLE!"
		if _sfx != null:
			_sfx.play_deny()
	return roll


func slot_card_count() -> int:
	return _slot_cards.size()


func _parse_cli() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-shot="):
			_qa_shot = arg.substr("--qa-shot=".length())
		elif arg == "--qa-shot":
			_qa_shot = "/opt/cursor/artifacts/weapon_foundry_qa.png"


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Ink.NIGHT
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ink.fill_rect(bg)
	add_child(bg)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 16.0
	sheet.offset_top = 12.0
	sheet.offset_right = -16.0
	sheet.offset_bottom = -12.0
	sheet.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 8, 20))
	add_child(sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	sheet.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 12)
	column.add_child(header)
	var titles := VBoxContainer.new()
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	titles.add_child(Ink.shout_label("WEAPON FOUNDRY", 34, Ink.CHERRY))
	_banner_label = Ink.ink_label("WAVE 1 CLEARED  ·  FIT THE GUN BEFORE WAVE 2", 16, Ink.MUTED)
	titles.add_child(_banner_label)
	_souls_label = Ink.shout_label("ECTOPLASM 36", 26, Ink.GOLD)
	_souls_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_souls_label)

	var guns := HBoxContainer.new()
	guns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guns.add_theme_constant_override("separation", 6)
	column.add_child(guns)
	for weapon_id in Catalog.WEAPON_IDS:
		var btn := Ink.ink_button(str(Catalog.weapon_row(weapon_id).get("short", weapon_id)), func() -> void:
			select_weapon(weapon_id)
		, Catalog.weapon_row(weapon_id).get("paper", Ink.CARD), 118, 40)
		guns.add_child(btn)
		_weapon_buttons[weapon_id] = btn

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	column.add_child(body)

	_preview = PreviewScript.new()
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.size_flags_stretch_ratio = 1.05
	_preview.custom_minimum_size = Vector2(380, 360)
	body.add_child(_preview)

	var mid := VBoxContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_stretch_ratio = 1.0
	mid.add_theme_constant_override("separation", 8)
	body.add_child(mid)

	_weapon_label = Ink.ink_label("Pistol", 24, Ink.INK)
	mid.add_child(_weapon_label)

	var slots := GridContainer.new()
	slots.columns = 2
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots.add_theme_constant_override("h_separation", 8)
	slots.add_theme_constant_override("v_separation", 8)
	slots.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(slots)
	for slot_id in Catalog.SLOT_IDS:
		var card := _make_slot_card(slot_id)
		slots.add_child(card)
		_slot_cards[slot_id] = card

	var detail := PanelContainer.new()
	detail.mouse_filter = Control.MOUSE_FILTER_STOP
	detail.add_theme_stylebox_override("panel", Ink.card_style(Ink.CREAM, true))
	mid.add_child(detail)
	var detail_col := VBoxContainer.new()
	detail_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_col.add_theme_constant_override("separation", 4)
	detail.add_child(detail_col)
	_slot_title = Ink.shout_label("Silver Bayonet", 22, Ink.INK)
	detail_col.add_child(_slot_title)
	_slot_rank = Ink.ink_label("Rank 0 / 3", 15, Ink.MUTED)
	detail_col.add_child(_slot_rank)
	_slot_blurb = Ink.wrap_label("", 14, Ink.INK)
	detail_col.add_child(_slot_blurb)
	var actions := HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 8)
	detail_col.add_child(actions)
	_fit_btn = Ink.ink_button("Fit Mod", fit_selected, Ink.MOSS, 140, 44)
	_sizzle_btn = Ink.ink_button("Test SIZZLE!", preview_sizzle, Ink.GOLD, 150, 44)
	_ready_btn = Ink.ink_button("Ready · Next Wave", ready_next_wave, Ink.CHERRY, 190, 44)
	_ready_btn.add_theme_color_override("font_color", Ink.CREAM)
	_ready_btn.add_theme_color_override("font_hover_color", Ink.CREAM)
	_ready_btn.add_theme_color_override("font_pressed_color", Ink.CREAM)
	actions.add_child(_fit_btn)
	actions.add_child(_sizzle_btn)
	actions.add_child(_ready_btn)
	_status_label = Ink.wrap_label("Spend ectoplasm souls on the gun in hand, then Ready.", 14, Ink.MUTED)
	detail_col.add_child(_status_label)

	_stat_card = StatCardScript.new()
	_stat_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stat_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stat_card.size_flags_stretch_ratio = 0.95
	_stat_card.custom_minimum_size = Vector2(320, 360)
	body.add_child(_stat_card)

	_stamp = Ink.shout_label("FITTED!", 42, Ink.GOLD)
	_stamp.visible = false
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp.set_anchors_preset(Control.PRESET_CENTER)
	_stamp.offset_left = -160
	_stamp.offset_right = 160
	_stamp.offset_top = -30
	_stamp.offset_bottom = 30
	add_child(_stamp)

	_sfx = SfxScript.new()
	add_child(_sfx)


func _make_slot_card(slot_id: String) -> PanelContainer:
	var mod := Catalog.mod_row(slot_id)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(180, 108)
	card.add_theme_stylebox_override("panel", Ink.card_style(mod.get("paper", Ink.CARD), slot_id == selected_slot))
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_slot(slot_id)
	)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var name := Ink.ink_label(str(mod.get("short", slot_id)), 16, Ink.INK)
	box.add_child(name)
	var stars := Ink.shout_label("☆☆☆", 20, Ink.GOLD)
	stars.name = "Stars"
	box.add_child(stars)
	var cost := Ink.ink_label("8 souls", 13, Ink.MUTED)
	cost.name = "Cost"
	box.add_child(cost)
	card.set_meta("slot_id", slot_id)
	card.set_meta("stars", stars)
	card.set_meta("cost", cost)
	return card


func _refresh() -> void:
	if store == null:
		return
	_souls_label.text = "ECTOPLASM  %d" % store.souls
	_banner_label.text = Wave.banner_text(store.wave)
	_weapon_label.text = Catalog.display_name(store.equipped)
	_preview.show_loadout(store.equipped, store.mods_of(store.equipped))
	var before := store.stats_of(store.equipped)
	var after := store.preview_of(store.equipped, selected_slot)
	_stat_card.show_compare(before, after)
	var rank := store.rank_of(store.equipped, selected_slot)
	var mod := Catalog.mod_row(selected_slot)
	_slot_title.text = str(mod.get("name", selected_slot))
	_slot_rank.text = "Rank %d / %d" % [rank, Catalog.MAX_RANK]
	if rank >= Catalog.MAX_RANK:
		_slot_blurb.text = "%s  ·  MAXED" % str(mod.get("blurb", ""))
		_fit_btn.disabled = true
		_fit_btn.text = "Maxed"
	else:
		var next := Catalog.rank_row(selected_slot, rank + 1)
		_slot_blurb.text = "%s Next: %s." % [str(mod.get("blurb", "")), str(next.get("label", ""))]
		_fit_btn.disabled = not store.can_upgrade(store.equipped, selected_slot)
		_fit_btn.text = "Fit · %d souls" % store.upgrade_cost(store.equipped, selected_slot)
	for weapon_id in _weapon_buttons.keys():
		var btn: Button = _weapon_buttons[weapon_id]
		var paper: Color = Catalog.weapon_row(weapon_id).get("paper", Ink.CARD)
		var selected: bool = weapon_id == store.equipped
		btn.add_theme_stylebox_override("normal", Ink.card_style(paper, selected))
		btn.add_theme_stylebox_override("hover", Ink.card_style(paper.lightened(0.08), selected))
		btn.add_theme_stylebox_override("pressed", Ink.card_style(paper.darkened(0.08), selected))
		btn.add_theme_stylebox_override("focus", Ink.card_style(paper.lightened(0.08), selected))
	for slot_id in _slot_cards.keys():
		var card: PanelContainer = _slot_cards[slot_id]
		var slot_rank := store.rank_of(store.equipped, slot_id)
		card.add_theme_stylebox_override("panel", Ink.card_style(Catalog.mod_row(slot_id).get("paper", Ink.CARD), slot_id == selected_slot))
		var stars: Label = card.get_meta("stars")
		stars.text = _stars(slot_rank)
		var cost: Label = card.get_meta("cost")
		if slot_rank >= Catalog.MAX_RANK:
			cost.text = "MAXED"
		else:
			cost.text = "%d souls" % store.upgrade_cost(store.equipped, slot_id)
	if store.last_error == "" and _status_label.text.begins_with("Spend"):
		_status_label.text = "Spend ectoplasm souls on the gun in hand, then Ready."


func _stars(rank: int) -> String:
	var text := ""
	for i in Catalog.MAX_RANK:
		text += "★" if i < rank else "☆"
	return text


func _juice_purchase() -> void:
	var burst := str(store.last_purchase.get("burst", "FITTED!"))
	_stamp.text = burst
	_stamp.visible = true
	_stamp.scale = Vector2(1.25, 1.25)
	_stamp_timer = 0.7
	_preview.pop_shout(burst)
	_stat_card.bump()
	if _sfx != null:
		var kind := "fit"
		match selected_slot:
			Catalog.SLOT_BAYONET:
				kind = "bayonet"
			Catalog.SLOT_SALT:
				kind = "salt"
			Catalog.SLOT_SCOPE:
				kind = "scope"
			Catalog.SLOT_DRUM:
				kind = "drum"
		_sfx.play_fit(kind)
	_status_label.text = "%s fitted on %s. Souls left: %d" % [
		Catalog.mod_name(selected_slot),
		Catalog.display_name(store.equipped),
		store.souls,
	]
	var tween := create_tween()
	tween.tween_property(_stamp, "scale", Vector2.ONE, 0.18)


func _run_qa_shot() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_window().size = Vector2i(1280, 720)
	store.reset_defaults()
	store.grant_souls(80)
	for weapon_id in Catalog.WEAPON_IDS:
		store.own_weapon(weapon_id)
	store.equip_weapon(Catalog.RIFLE)
	store.buy_mod(Catalog.RIFLE, Catalog.SLOT_BAYONET)
	store.buy_mod(Catalog.RIFLE, Catalog.SLOT_BAYONET)
	store.buy_mod(Catalog.RIFLE, Catalog.SLOT_SALT)
	store.buy_mod(Catalog.RIFLE, Catalog.SLOT_SCOPE)
	store.buy_mod(Catalog.RIFLE, Catalog.SLOT_DRUM)
	select_slot(Catalog.SLOT_SALT)
	_refresh()
	_preview.pop_shout("SIZZLE!")
	for _i in 16:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	if image != null:
		image.save_png(_qa_shot)
		print("saved ", _qa_shot)
	get_tree().quit(0)
