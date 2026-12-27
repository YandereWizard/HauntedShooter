extends Control
class_name TrapWorkshopScene

## Bold cartoon-comic workbench: trap cards, tier stars, stat bars, and a
## live test-trigger sandbox. Persistence lives in TrapWorkshopStore.

const Catalog := preload("res://scripts/traps_workshop/trap_workshop_catalog.gd")
const StoreScript := preload("res://scripts/traps_workshop/trap_workshop_store.gd")
const Ink := preload("res://scripts/traps_workshop/trap_workshop_ink.gd")
const Art := preload("res://scripts/traps_workshop/trap_workshop_art.gd")
const SandboxScript := preload("res://scripts/traps_workshop/trap_workshop_sandbox.gd")
const Trigger := preload("res://scripts/traps_workshop/trap_workshop_trigger.gd")

const TEST_STORE := "user://trap_workshop.json"

var store: TrapWorkshopStore
var selected_id := Catalog.SPRING_COFFIN
var last_trigger: Dictionary = {}

var _scrap_label: Label
var _status_label: Label
var _title_label: Label
var _role_label: Label
var _blurb_label: Label
var _stars_label: Label
var _tier_label: Label
var _flavor_label: Label
var _upgrade_btn: Button
var _refund_btn: Button
var _trigger_btn: Button
var _cards: Dictionary = {}
var _stat_rows: Dictionary = {}
var _sandbox: TrapWorkshopSandbox
var _icon_well: Control
var _qa_shot := ""


func _ready() -> void:
	Ink.fill_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	store = StoreScript.new(TEST_STORE)
	store.load_from_disk()
	_parse_cli()
	_build()
	_refresh()
	if _qa_shot != "":
		call_deferred("_run_qa_shot")


func selected_trap() -> String:
	return selected_id


func select_trap(trap_id: String) -> void:
	if not Catalog.has_trap(trap_id):
		return
	selected_id = trap_id
	_refresh()


func upgrade_selected() -> bool:
	var ok := store.upgrade(selected_id)
	if ok:
		store.save()
	_refresh()
	return ok


func refund_selected() -> bool:
	var ok := store.refund(selected_id)
	if ok:
		store.save()
	_refresh()
	return ok


func test_trigger() -> Dictionary:
	if _sandbox == null:
		last_trigger = Trigger.fire_from_store(store, selected_id)
	else:
		_sandbox.configure(selected_id, store.tier_of(selected_id))
		last_trigger = _sandbox.test_trigger()
	_refresh_status()
	return last_trigger


func card_count() -> int:
	return _cards.size()


func _parse_cli() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-shot="):
			_qa_shot = arg.substr("--qa-shot=".length())
		elif arg == "--qa-shot":
			_qa_shot = "/opt/cursor/artifacts/trap_workshop_qa.png"


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Ink.NAVY
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ink.fill_rect(bg)
	add_child(bg)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 18.0
	sheet.offset_top = 14.0
	sheet.offset_right = -18.0
	sheet.offset_bottom = -14.0
	sheet.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 8, 20))
	add_child(sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	sheet.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 12)
	column.add_child(header)
	var titles := VBoxContainer.new()
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	titles.add_child(Ink.shout_label("YARD TRAP BLUEPRINT WORKSHOP", 34, Ink.CHERRY))
	titles.add_child(Ink.ink_label("Draft, upgrade, and test-fire cartoon contraptions before they hit the hill.", 16, Ink.MUTED))
	_scrap_label = Ink.shout_label("SCRAP 40", 28, Ink.GOLD)
	_scrap_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_scrap_label)

	var cards := HBoxContainer.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.add_theme_constant_override("separation", 10)
	cards.custom_minimum_size = Vector2(0, 168)
	column.add_child(cards)
	for trap_id in Catalog.IDS:
		var card := _make_card(trap_id)
		cards.add_child(card)
		_cards[trap_id] = card

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	column.add_child(body)

	var detail := PanelContainer.new()
	detail.mouse_filter = Control.MOUSE_FILTER_STOP
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_stretch_ratio = 1.05
	detail.add_theme_stylebox_override("panel", Ink.card_style(Ink.CREAM, false))
	body.add_child(detail)
	var detail_col := VBoxContainer.new()
	detail_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_col.add_theme_constant_override("separation", 8)
	detail.add_child(detail_col)

	var detail_head := HBoxContainer.new()
	detail_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_head.add_theme_constant_override("separation", 12)
	detail_col.add_child(detail_head)
	_icon_well = Control.new()
	_icon_well.custom_minimum_size = Vector2(120, 120)
	_icon_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_well.draw.connect(_draw_icon_well)
	detail_head.add_child(_icon_well)
	var names := VBoxContainer.new()
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_head.add_child(names)
	_title_label = Ink.shout_label("Spring-Loaded Coffin", 28, Ink.INK)
	names.add_child(_title_label)
	_role_label = Ink.ink_label("Contact launcher", 16, Ink.MUTED)
	names.add_child(_role_label)
	_stars_label = Ink.shout_label("★☆☆", 26, Ink.GOLD)
	names.add_child(_stars_label)
	_tier_label = Ink.ink_label("Tier 1 · Lid Popper", 16, Ink.INK)
	names.add_child(_tier_label)
	_blurb_label = Ink.wrap_label("", 16, Ink.INK)
	detail_col.add_child(_blurb_label)

	for key in ["damage", "radius", "cooldown"]:
		var row := _make_stat_row(key)
		detail_col.add_child(row)
		_stat_rows[key] = row
	_flavor_label = Ink.wrap_label("", 16, Ink.INK)
	detail_col.add_child(_flavor_label)

	var actions := HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 10)
	detail_col.add_child(actions)
	_upgrade_btn = Ink.ink_button("Upgrade", upgrade_selected, Ink.MOSS, 160, 50)
	_refund_btn = Ink.ink_button("Refund", refund_selected, Ink.PUMPKIN, 150, 50)
	_trigger_btn = Ink.ink_button("Test Trigger", test_trigger, Ink.CHERRY, 190, 50)
	_trigger_btn.add_theme_color_override("font_color", Ink.CREAM)
	_trigger_btn.add_theme_color_override("font_hover_color", Ink.CREAM)
	_trigger_btn.add_theme_color_override("font_pressed_color", Ink.CREAM)
	actions.add_child(_upgrade_btn)
	actions.add_child(_refund_btn)
	actions.add_child(_trigger_btn)
	_status_label = Ink.wrap_label("Pick a blueprint, spend scrap, then Test Trigger the dummy.", 15, Ink.MUTED)
	detail_col.add_child(_status_label)

	var yard_panel := PanelContainer.new()
	yard_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	yard_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yard_panel.size_flags_stretch_ratio = 0.95
	yard_panel.add_theme_stylebox_override("panel", Ink.navy_style())
	body.add_child(yard_panel)
	_sandbox = SandboxScript.new()
	_sandbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sandbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sandbox.custom_minimum_size = Vector2(420, 280)
	yard_panel.add_child(_sandbox)


func _make_card(trap_id: String) -> PanelContainer:
	var trap := Catalog.trap_row(trap_id)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(180, 160)
	card.add_theme_stylebox_override("panel", Ink.card_style(trap.get("paper", Ink.CARD), trap_id == selected_id))
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			select_trap(trap_id)
	)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(0, 78)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_meta("trap_id", trap_id)
	icon.draw.connect(func() -> void:
		Art.draw_trap_icon(icon, trap_id, icon.size * 0.5 + Vector2(0, 6), 1.05)
	)
	box.add_child(icon)
	var name := Ink.ink_label(str(trap.get("short", trap_id)), 18, Ink.INK)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name)
	var stars := Ink.shout_label("★☆☆", 22, Ink.GOLD)
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars.name = "Stars"
	box.add_child(stars)
	card.set_meta("trap_id", trap_id)
	card.set_meta("stars", stars)
	card.set_meta("icon", icon)
	return card


func _make_stat_row(key: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	var caption := Ink.ink_label(key.capitalize(), 15, Ink.MUTED)
	caption.name = "Caption"
	box.add_child(caption)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 18)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.name = "Bar"
	bar.set_meta("key", key)
	bar.draw.connect(func() -> void:
		_draw_stat_bar(bar, key)
	)
	box.add_child(bar)
	box.set_meta("caption", caption)
	box.set_meta("bar", bar)
	return box


func _draw_icon_well() -> void:
	if _icon_well == null:
		return
	_icon_well.draw_rect(Rect2(Vector2.ZERO, _icon_well.size), Ink.PAPER_DEEP, true)
	_icon_well.draw_rect(Rect2(Vector2.ZERO, _icon_well.size), Ink.INK, false, 4.0)
	Art.draw_trap_icon(_icon_well, selected_id, _icon_well.size * 0.5 + Vector2(0, 8), 1.35)


func _draw_stat_bar(bar: Control, key: String) -> void:
	var stats := store.stats_of(selected_id)
	var nxt := store.next_stats(selected_id)
	var cap := Catalog.stat_cap(selected_id, key)
	if key == "cooldown":
		cap = maxf(float(Catalog.tier_row(selected_id, 1).get("cooldown", 1.0)), 0.01)
	var current := float(stats.get(key, 0.0))
	var upcoming := float(nxt.get(key, current))
	var fill_now := current / cap
	var fill_next := upcoming / cap
	if key == "cooldown":
		fill_now = 1.0 - (current / cap) * 0.55
		fill_next = 1.0 - (upcoming / cap) * 0.55
	bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Ink.INK, true)
	bar.draw_rect(Rect2(Vector2(3, 3), Vector2(maxf(bar.size.x - 6.0, 0.0) * clampf(fill_next, 0.0, 1.0), bar.size.y - 6.0)), Color("C9B48A"), true)
	bar.draw_rect(Rect2(Vector2(3, 3), Vector2(maxf(bar.size.x - 6.0, 0.0) * clampf(fill_now, 0.0, 1.0), bar.size.y - 6.0)), Catalog.trap_row(selected_id).get("accent", Ink.GOLD), true)


func _refresh() -> void:
	if store == null:
		return
	_scrap_label.text = "SCRAP  %d" % store.scrap
	var trap := Catalog.trap_row(selected_id)
	var stats := store.stats_of(selected_id)
	var tier := store.tier_of(selected_id)
	_title_label.text = str(trap.get("name", selected_id))
	_role_label.text = str(trap.get("role", ""))
	_blurb_label.text = str(trap.get("blurb", ""))
	_stars_label.text = Ink.stars_text(tier)
	_tier_label.text = "Tier %d · %s" % [tier, str(stats.get("label", ""))]
	_flavor_label.text = _flavor_text(selected_id, stats)
	_upgrade_btn.disabled = not store.can_upgrade(selected_id)
	_refund_btn.disabled = not store.can_refund(selected_id)
	if store.tier_of(selected_id) >= Catalog.MAX_TIER:
		_upgrade_btn.text = "Maxed"
	else:
		_upgrade_btn.text = "Upgrade  %d" % store.upgrade_cost(selected_id)
	if store.can_refund(selected_id):
		_refund_btn.text = "Refund  %d" % store.refund_amount(selected_id)
	else:
		_refund_btn.text = "Refund"
	for trap_id in _cards.keys():
		var card: PanelContainer = _cards[trap_id]
		var selected := str(trap_id) == selected_id
		var paper: Color = Catalog.trap_row(str(trap_id)).get("paper", Ink.CARD)
		card.add_theme_stylebox_override("panel", Ink.card_style(paper, selected))
		var stars: Label = card.get_meta("stars")
		stars.text = Ink.stars_text(store.tier_of(str(trap_id)))
		var icon: Control = card.get_meta("icon")
		icon.queue_redraw()
	for key in _stat_rows.keys():
		var row: VBoxContainer = _stat_rows[key]
		var caption: Label = row.get_meta("caption")
		var bar: Control = row.get_meta("bar")
		var now := float(stats.get(key, 0.0))
		var nxt_stats := store.next_stats(selected_id)
		if nxt_stats.is_empty():
			caption.text = "%s  %s" % [str(key).capitalize(), _fmt_stat(str(key), now)]
		else:
			caption.text = "%s  %s  →  %s" % [str(key).capitalize(), _fmt_stat(str(key), now), _fmt_stat(str(key), float(nxt_stats.get(key, now)))]
		bar.queue_redraw()
	if _icon_well != null:
		_icon_well.queue_redraw()
	if _sandbox != null:
		_sandbox.configure(selected_id, tier)
	_refresh_status()


func _refresh_status() -> void:
	if _status_label == null:
		return
	if last_trigger.is_empty():
		if store.last_error != "":
			_status_label.text = store.last_error.capitalize()
		else:
			_status_label.text = "Pick a blueprint, spend scrap, then Test Trigger the dummy."
		return
	var bits: PackedStringArray = []
	bits.append("%s hit for %.0f" % [str(last_trigger.get("burst", "POW!")), float(last_trigger.get("damage", 0.0))])
	if bool(last_trigger.get("launched", false)):
		bits.append("dummy launched")
	if float(last_trigger.get("pushed", 0.0)) > 0.0:
		bits.append("pushed %.0f" % float(last_trigger.get("pushed", 0.0)))
	if bool(last_trigger.get("weakened", false)):
		bits.append("weaken %.0f%%" % (float(last_trigger.get("weaken", 0.0)) * 100.0))
	if int(last_trigger.get("chained", 0)) > 1:
		bits.append("chained x%d" % int(last_trigger.get("chained", 0)))
	if bool(last_trigger.get("slowed", false)):
		bits.append("slowed, fire x%.0f" % float(last_trigger.get("fire_mult", 2.0)))
	_status_label.text = " · ".join(bits)


func _flavor_text(trap_id: String, stats: Dictionary) -> String:
	match trap_id:
		Catalog.SPRING_COFFIN:
			return "Launch force  %.0f   ·   contact lid pop" % float(stats.get("launch", 0.0))
		Catalog.GARLIC_FAN:
			return "Cone  %.0f°   ·   Push  %.0f   ·   Weaken  %.0f%% vs vampires/ghosts" % [
				float(stats.get("cone_deg", 0.0)),
				float(stats.get("push", 0.0)),
				float(stats.get("weaken", 0.0)) * 100.0,
			]
		Catalog.PUMPKIN_COIL:
			return "Chain hops  %d   ·   comic lightning haircut" % int(stats.get("chains", 0))
		Catalog.MOLASSES_PIT:
			return "Slow  %.0f%%   ·   %.1fs   ·   Fire/explosion  x%.0f" % [
				float(stats.get("slow", 0.0)) * 100.0,
				float(stats.get("duration", 0.0)),
				float(stats.get("fire_mult", 2.0)),
			]
		_:
			return ""


func _fmt_stat(key: String, value: float) -> String:
	if key == "cooldown":
		return "%.1fs" % value
	if key == "radius":
		return "%.0f" % value
	return "%.0f" % value


func _run_qa_shot() -> void:
	store.reset_defaults()
	store.grant_scrap(80)
	store.upgrade(Catalog.SPRING_COFFIN)
	store.upgrade(Catalog.GARLIC_FAN)
	store.upgrade(Catalog.PUMPKIN_COIL)
	store.upgrade(Catalog.PUMPKIN_COIL)
	store.upgrade(Catalog.MOLASSES_PIT)
	select_trap(Catalog.PUMPKIN_COIL)
	await get_tree().process_frame
	await get_tree().process_frame
	test_trigger()
	for _i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.get_width() != 1280 or image.get_height() != 720:
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(_qa_shot.get_base_dir())
	var err := image.save_png(_qa_shot)
	print("TRAP_WORKSHOP_QA ", image.get_width(), "x", image.get_height(), " err=", err, " path=", _qa_shot)
	get_tree().quit(0 if err == OK else 1)
