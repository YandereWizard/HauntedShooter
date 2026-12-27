extends CanvasLayer

var _house_bar: ProgressBar
var _shield_bar: ProgressBar
var _shield_meter: ProgressBar
var _house_label: Label
var _shield_label: Label
var _ammo_label: Label
var _reload_bar: ProgressBar
var _reload_label: Label
var _reload_tint := ""
var _shown_weapon := ""
var _swap_flash := 0.0
var _wave_label: Label
var _left_label: Label
var _progress: ProgressBar
var _kills_label: Label
var _banner: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _hint: Label
var _dim: ColorRect
var _end_panel: PanelContainer
var _end_box: VBoxContainer
var _play_again: Button
var _end_key := ""
var _level_root: Control
var _wisps = null
var banked_xp := 0.0
var pulse := 0.0
var flash := 0.0
var hold_full := false
var flourish := 0
var swirl_left := 0.0

const _OfferCard := preload("res://scripts/view/shop_card.gd")
const _OfferCopy := preload("res://scripts/view/armory_offers.gd")
const FLOURISH_IDLE := 0
const FLOURISH_WAIT := 1
const FLOURISH_FLASH := 2
const FLOURISH_SWIRL := 3
const FLOURISH_CARDS := 4
var _level_title: Label
var _level_sub: Label
var _card_row: HBoxContainer
var _reroll: Button
var _offer_key := ""
var _sim: GameSimulation
var local_player_id: int = 1
var on_choose: Callable = Callable()
var on_reroll: Callable = Callable()
var on_retry: Callable = Callable()
var on_menu: Callable = Callable()
var on_ledger: Callable = Callable()
var on_continue_endless: Callable = Callable()
var sfx = null
var _meta_award_key := ""
var _meta_award: Dictionary = {}
var on_resume: Callable = Callable()
var on_gear: Callable = Callable()
var on_settings: Callable = Callable()
var overlay_mode := ""
var _pause_root: Control
var _pause_title: Label
var _pause_body: Label
var _pause_resume: Button
var _waiting: Label
var _speed_badge: PanelContainer
var _speed_label: Label
var _hint_speed: Label
var _testing_toast: Label
var _fps_label: Label
var _gear: Button
var _hud_left: VBoxContainer
var _hud_right: VBoxContainer
var _left_plate: PanelContainer
var _right_plate: PanelContainer
var _moon_strip: HudChrome.MoonStrip
var _calling_badge: PanelContainer
var _calling_label: Label
var _hp_ratio := 1.0
var _low_hp := false
var _reloading := false
var _hud_clock := 0.0
var _streak_banner: PanelContainer
var _streak_title: Label
var _streak_sub: Label
var _streak_left := 0.0
var _streak_life := 1.45
var _streak_text := ""
var _menu_open := false
var _pause_page: VBoxContainer
var _settings_page: VBoxContainer
var _pause_panel: PanelContainer
var _remote_root: Control
var _remote_title: Label
var _shown_speed := 1
var _coins_label: Label
var _trap_label: Label
var _curse_label: Label
var _level_label: Label
var _xp_line: Control
var _xp_ratio := 0.0
var _xp_glow := 0.0
var _ability_meter: AbilityMeter
var shop_panel
var ability_picker
var _art = null
var _badge_row: HBoxContainer
var _badge_caption: Label
var _quiet_banner: PanelContainer
var _quiet_title: Label
var _quiet_row: HBoxContainer
var _badge_key := ""
var _mutator_row: HBoxContainer
var _mutator_key := ""

func build() -> void:
	_build_top_bar()
	_build_streak_banner()
	_build_banner()
	_build_end_panel()
	_build_level_up()
	shop_panel = preload("res://scripts/view/shop_panel.gd").new()
	shop_panel.name = "Shop"
	add_child(shop_panel)
	ability_picker = preload("res://scripts/view/ability_picker.gd").new()
	ability_picker.name = "AbilityPicker"
	add_child(ability_picker)
	_build_pause()
	_build_chrome()

func bind_wisps(wisps) -> void:
	_wisps = wisps

func bind_art(art) -> void:
	_art = art
	if shop_panel != null:
		shop_panel.bind_art(art)

func visible_badge_ids() -> PackedStringArray:
	var row: HBoxContainer = null
	if _quiet_banner != null and _quiet_banner.visible:
		row = _quiet_row
	elif _badge_row != null and _badge_row.visible:
		row = _badge_row
	var out := PackedStringArray()
	if row == null:
		return out
	for child in row.get_children():
		if child is EnemyBadge:
			out.append((child as EnemyBadge).enemy_id)
	return out

func refresh(sim: GameSimulation) -> void:
	_sim = sim
	var max_hp := maxf(sim.house_max(), 1.0)
	var ratio := clampf(sim.house_hp / max_hp, 0.0, 1.0)
	_house_bar.max_value = max_hp
	_house_bar.value = sim.house_hp
	var house_name := "House"
	var stage := Net.current_stage()
	if stage != null and str(stage.health_label) != "":
		house_name = str(stage.health_label)
	_house_label.text = "%s  %d / %d" % [house_name, int(round(sim.house_hp)), int(round(max_hp))]
	_hp_ratio = ratio
	_low_hp = ratio <= 0.3
	var hp_color := HudChrome.HOUSE_OK
	if ratio <= 0.3:
		hp_color = HudChrome.CRIMSON
	elif ratio <= 0.6:
		hp_color = HudChrome.HOUSE_MID
	_paint_bar(_house_bar, hp_color, _low_hp)
	if _left_plate != null:
		_left_plate.add_theme_stylebox_override("panel", HudChrome.plate_style(_low_hp))
	var shielded := sim.house_shield_on()
	if _shield_bar != null:
		_shield_bar.visible = shielded
		_shield_bar.max_value = max_hp
		_shield_bar.value = minf(sim.house_hp + sim.house_shield, max_hp) if shielded else 0.0
	if _shield_meter != null:
		_shield_meter.visible = shielded
		_shield_meter.max_value = maxf(sim.house_shield_max, 1.0)
		_shield_meter.value = sim.house_shield if shielded else 0.0
	if _shield_label != null:
		_shield_label.visible = shielded
		if shielded:
			_shield_label.text = "Shield  %d    %.1fs" % [int(round(sim.house_shield)), sim.house_shield_left]

	_wave_label.text = EndlessMode.hud_caption(sim)
	var total := maxi(sim.wave_size, 1)
	_progress.max_value = total
	_progress.value = sim.wave_killed if sim.phase == GameSimulation.Phase.COMBAT else 0
	if sim.phase == GameSimulation.Phase.COMBAT:
		_left_label.text = "%d left" % sim.enemies_remaining()
	elif sim.phase == GameSimulation.Phase.PREP:
		_left_label.text = "Get ready"
		_progress.value = 0
	elif sim.phase == GameSimulation.Phase.LEVEL_UP:
		_left_label.text = "Level up"
	elif sim.phase == GameSimulation.Phase.SHOP:
		_left_label.text = "Shop"
	elif sim.phase == GameSimulation.Phase.PICK:
		_left_label.text = "Ability"
	elif sim.phase == GameSimulation.Phase.WON:
		_left_label.text = "Clear"
	else:
		_left_label.text = "Fallen"
	_kills_label.text = "Kills  %d" % sim.kills
	_refresh_moon_strip(sim)
	_refresh_mutators(sim)
	if _level_label != null:
		var xp := xp_view()
		_level_label.text = "%s    %s" % [str(xp["badge"]), str(xp["text"])]
		if _xp_line != null:
			_xp_ratio = float(xp["ratio"])
			_xp_glow = clampf(float(xp["pulse"]) / 0.22, 0.0, 1.0) + float(xp["flash"]) * 0.35
			_xp_line.queue_redraw()
	_note_phase(sim)
	var shooter := _local_defender()
	if shooter == null and not sim.players.is_empty():
		shooter = sim.players[0]
	if shooter == null:
		_ammo_label.text = "0 / ∞"
		_show_reload(false, 0.0, "")
		_coins_label.text = "Coins  0"
		_set_calling_badge("No Calling")
		if _trap_label != null:
			_trap_label.visible = false
			_trap_label.text = ""
		if _curse_label != null:
			_curse_label.visible = false
			_curse_label.text = ""
	else:
		var gun: WeaponData = sim.weapons.get(shooter.weapon_id)
		var gun_name := gun.display_name if gun != null else "Gun"
		_ammo_label.text = _ammo_line(sim, shooter, gun, gun_name)
		_show_reload_for(shooter)
		if shooter.weapon_id != _shown_weapon:
			if _shown_weapon != "":
				_swap_flash = 0.34
			_shown_weapon = shooter.weapon_id
		_paint_ammo_flash()
		var calling := Callings.title(shooter.calling) if shooter.calling != "" else "No Calling"
		var tithe := ""
		if sim.reached_wave() >= 26:
			tithe = "   Tithe %d/%d" % [int(round(sim.tithe_healed)), RunRules.tithe_cap(sim.players.size())]
		_coins_label.text = "Coins  %d%s" % [shooter.coins, tithe]
		_set_calling_badge(calling)
		if _trap_label != null:
			var holding := shooter.trap_id != "" and shooter.trap_charges > 0
			_trap_label.visible = holding
			_trap_label.text = "[T] %s (x%d)" % [Traps.display_name(shooter.trap_id), shooter.trap_charges] if holding else ""
		if _curse_label != null:
			var bits: PackedStringArray = PackedStringArray()
			var curse := DevilsBargain.active_curse(sim)
			if curse != "":
				bits.append(DevilsBargain.curse_name(curse))
			var machine := AtticContraption.owned(sim)
			if machine != "":
				bits.append(AtticContraption.display_name(machine))
			_curse_label.visible = not bits.is_empty()
			_curse_label.text = "  ·  ".join(bits)
	_refresh_ability(sim, shooter)
	_refresh_level_up(sim)
	if shop_panel != null:
		shop_panel.refresh(sim, local_player_id)
	if ability_picker != null:
		ability_picker.refresh(sim, local_player_id)
	var shopping := sim.phase == GameSimulation.Phase.SHOP or sim.phase == GameSimulation.Phase.PICK
	if _hint_speed != null and not _menu_open:
		var over := _sim.phase == GameSimulation.Phase.WON or _sim.phase == GameSimulation.Phase.LOST
		_hint_speed.visible = ShotStyle.testing() and not shopping and not over

	var show_banner := sim.phase == GameSimulation.Phase.PREP
	_banner.visible = show_banner
	_hint.visible = show_banner and sim.wave_index == 0
	if show_banner:
		_banner_title.text = "Wave %d" % (sim.wave_index + 1)
		var remaining := maxf(sim.config.prep_seconds - sim.phase_time, 0.0)
		_banner_sub.text = "Starts in %d" % maxi(ceili(remaining), 1) if remaining > 0.05 else "Starting"
		_refresh_badges(_badge_row, _badge_caption, sim)
		_fit_banner()
	elif _badge_row != null:
		_badge_row.visible = false
		if _badge_caption != null:
			_badge_caption.visible = false
	_refresh_quiet(sim)

	_refresh_end(sim)

func _refresh_ability(sim: GameSimulation, shooter: PlayerState) -> void:
	if _ability_meter == null:
		return
	if shooter == null or shooter.ability_id == "":
		_ability_meter.visible = false
		return
	_ability_meter.visible = true
	var stats := AbilityRules.stats_for(sim, shooter)
	var cost := maxi(int(stats.get("cost", 1)), 1)
	var charge := mini(shooter.ability_charge, cost)
	var ready := shooter.ability_charge >= cost and sim.phase == GameSimulation.Phase.COMBAT
	_ability_meter.ratio = float(charge) / float(cost)
	_ability_meter.meter_ready = ready
	var short_name := str(stats.get("short", "Ability"))
	_ability_meter.show_key = ready
	if ready:
		_ability_meter.caption = "%s  READY" % short_name
	elif shooter.ability_left > 0.05:
		_ability_meter.caption = "%s   %.1fs" % [short_name, shooter.ability_left]
	else:
		_ability_meter.caption = "%s   %d / %d" % [short_name, shooter.ability_charge, cost]
	_ability_meter.tooltip_text = _ability_tooltip(sim, shooter, stats)
	_ability_meter.queue_redraw()


func _ability_tooltip(sim: GameSimulation, shooter: PlayerState, stats: Dictionary) -> String:
	var data: AbilityData = sim.abilities.get(shooter.ability_id)
	var blurb := data.blurb if data != null else ""
	var name := str(stats.get("name", "Ability"))
	if blurb == "":
		return name
	return "%s\n%s" % [name, blurb]


## Parents the meter into AbilityGap, under the ammo and level lines.
## The meter does not know about the rest of the HUD.
func _mount_ability_meter(slot: Control) -> void:
	_ability_meter = preload("res://scripts/view/ability_meter.gd").new()
	_ability_meter.name = "AbilityMeter"
	slot.add_child(_ability_meter)


func _build_top_bar() -> void:
	# Compact comic plates sit in the corners so the moon, hill, and roof stay clear.
	_left_plate = PanelContainer.new()
	_left_plate.name = "HudLeftPlate"
	_left_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_plate.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_left_plate.offset_left = 12.0
	_left_plate.offset_top = 10.0
	_left_plate.offset_right = 348.0
	_left_plate.offset_bottom = 292.0
	_left_plate.add_theme_stylebox_override("panel", HudChrome.plate_style())
	add_child(_left_plate)
	_hud_left = VBoxContainer.new()
	var left := _hud_left
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", 3)
	_left_plate.add_child(left)
	_house_label = _label("House", 24)
	left.add_child(_house_label)
	var house_wrap := Control.new()
	house_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	house_wrap.custom_minimum_size = Vector2(248, 18)
	left.add_child(house_wrap)
	_house_bar = _bar(HudChrome.HOUSE_OK)
	_house_bar.custom_minimum_size = Vector2(248, 16)
	_house_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_house_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	house_wrap.add_child(_house_bar)
	_shield_bar = _bar(Color("F0D060"))
	_shield_bar.custom_minimum_size = Vector2(248, 16)
	_shield_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shield_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shield_bar.visible = false
	_paint_bar(_shield_bar, Color(0.96, 0.82, 0.32, 0.55))
	house_wrap.add_child(_shield_bar)
	_shield_meter = _bar(Color("F0D060"))
	_shield_meter.custom_minimum_size = Vector2(248, 10)
	_shield_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shield_meter.visible = false
	_paint_bar(_shield_meter, Color("F0D060"))
	left.add_child(_shield_meter)
	_shield_label = _label("", 18, Color("F6E08A"))
	_shield_label.visible = false
	left.add_child(_shield_label)
	_ammo_label = _label("8 / 8", 20)
	_ammo_label.add_theme_color_override("font_color", Color("F0D48A"))
	left.add_child(_ammo_label)
	_reload_bar = _bar(Color("7EE0FF"))
	_paint_reload_bar(true)
	_reload_bar.custom_minimum_size = Vector2(248, 16)
	_reload_bar.max_value = 100.0
	_reload_bar.value = 0.0
	_reload_bar.visible = false
	_reload_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(_reload_bar)
	_reload_label = _label("", 18, Color("D6F4FF"))
	_reload_label.visible = false
	left.add_child(_reload_label)
	_level_label = _label("Lv 1    0 / 45", 20, Color("F6E7C8"))
	left.add_child(_level_label)
	# The climb starts at the bottom edge, so this meter stays under the level text.
	_xp_line = Control.new()
	_xp_line.custom_minimum_size = Vector2(248, 12)
	_xp_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_line.draw.connect(_draw_xp_line)
	left.add_child(_xp_line)
	# Slot under the ammo and level lines. The meter fills this and nothing else.
	var ability_gap := Control.new()
	ability_gap.name = "AbilityGap"
	ability_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ability_gap.custom_minimum_size = Vector2(248, 40)
	left.add_child(ability_gap)
	_mount_ability_meter(ability_gap)

	_right_plate = PanelContainer.new()
	_right_plate.name = "HudRightPlate"
	_right_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_plate.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_right_plate.offset_left = -392.0
	_right_plate.offset_top = 10.0
	_right_plate.offset_right = -68.0
	_right_plate.offset_bottom = 268.0
	_right_plate.add_theme_stylebox_override("panel", HudChrome.plate_style())
	add_child(_right_plate)
	_hud_right = VBoxContainer.new()
	var right := _hud_right
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 3)
	_right_plate.add_child(right)
	var wave_head := HBoxContainer.new()
	wave_head.alignment = BoxContainer.ALIGNMENT_END
	wave_head.size_flags_horizontal = Control.SIZE_SHRINK_END
	wave_head.add_theme_constant_override("separation", 8)
	wave_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(wave_head)
	_wave_label = _label("Wave 1 / 30", 24)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wave_head.add_child(_wave_label)
	_speed_badge = PanelContainer.new()
	_speed_badge.visible = false
	_speed_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_badge.add_theme_stylebox_override("panel", HudChrome.pill_style(Color("3A2418"), Color("F0D48A")))
	_speed_label = _label("2x", 18, Color("F0D48A"))
	_speed_badge.add_child(_speed_label)
	wave_head.add_child(_speed_badge)
	_progress = _bar(Color("F0D48A"))
	_progress.custom_minimum_size = Vector2(196, 12)
	_progress.size_flags_horizontal = Control.SIZE_SHRINK_END
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_progress)
	_moon_strip = HudChrome.MoonStrip.new()
	_moon_strip.name = "MoonStrip"
	_moon_strip.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(_moon_strip)
	_left_label = _label("Get ready", 18)
	_left_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(_left_label)
	_kills_label = _label("Kills  0", 20)
	_kills_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(_kills_label)
	_coins_label = _label("Coins  0", 20)
	_coins_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_coins_label.add_theme_color_override("font_color", Color("F0C14A"))
	right.add_child(_coins_label)
	_calling_badge = PanelContainer.new()
	_calling_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calling_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	_calling_badge.add_theme_stylebox_override("panel", HudChrome.pill_style(Color("3A2418"), Color("F0C14A")))
	_calling_label = _label("No Calling", 16, Color("F6E7C8"))
	_calling_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_calling_badge.add_child(_calling_label)
	right.add_child(_calling_badge)
	_trap_label = _label("", 18, Color("F6E7C8"))
	_trap_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	_trap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_trap_label.visible = false
	right.add_child(_trap_label)
	_curse_label = _label("", 16, Color("F5B951"))
	_curse_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	_curse_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_curse_label.visible = false
	right.add_child(_curse_label)
	_mutator_row = HBoxContainer.new()
	_mutator_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mutator_row.alignment = BoxContainer.ALIGNMENT_END
	_mutator_row.add_theme_constant_override("separation", 6)
	_mutator_row.visible = false
	right.add_child(_mutator_row)
	_hint_speed = _label("F2: speed", 16, Color("E7D3A1"))
	_hint_speed.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(_hint_speed)


func _build_streak_banner() -> void:
	_streak_banner = PanelContainer.new()
	_streak_banner.name = "KillStreakBanner"
	_streak_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_streak_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_banner.visible = false
	_streak_banner.add_theme_stylebox_override("panel", HudChrome.plate_style(true))
	add_child(_streak_banner)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	_streak_banner.add_child(box)
	_streak_title = _label("Double Kill", 36, Color("FFE14A"))
	_streak_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_streak_title)
	_streak_sub = _label("", 16, Color("F6EBD4"))
	_streak_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_streak_sub)
	_fit_streak()


func note_kill_streak(streak: int) -> void:
	var title := HudChrome.streak_title(streak)
	if title == "":
		return
	_streak_text = title
	_streak_left = _streak_life
	if _streak_title != null:
		_streak_title.text = title
	if _streak_sub != null:
		_streak_sub.text = "%d in a row" % streak
	if _streak_banner != null:
		_streak_banner.visible = true
		_streak_banner.modulate = Color.WHITE
		_streak_banner.scale = Vector2(1.18, 1.18)
		_fit_streak()


func streak_banner_text() -> String:
	if _streak_banner == null or not _streak_banner.visible:
		return ""
	return _streak_text


func tick_streak(delta: float) -> void:
	if _streak_left <= 0.0:
		_hide_streak()
		return
	_streak_left = maxf(_streak_left - delta, 0.0)
	if _streak_banner == null:
		return
	var t := 1.0 - clampf(_streak_left / _streak_life, 0.0, 1.0)
	var pop := 1.0
	if t < 0.16:
		pop = lerpf(1.18, 1.0, t / 0.16)
	_streak_banner.scale = Vector2(pop, pop)
	_streak_banner.pivot_offset = _streak_banner.size * 0.5
	var fade := 1.0 if t < 0.7 else 1.0 - (t - 0.7) / 0.3
	_streak_banner.modulate = Color(1, 1, 1, clampf(fade, 0.0, 1.0))
	if _streak_left <= 0.0:
		_hide_streak()


func low_hp_pulsing() -> bool:
	return _low_hp


func reload_pulsing() -> bool:
	return _reloading


func layout_bounds() -> Dictionary:
	return {
		"left": _plate_rect(_left_plate, Rect2(12, 10, 336, 282)),
		"right": _plate_rect(_right_plate, Rect2(1528, 10, 324, 258)),
		"streak": _plate_rect(_streak_banner, Rect2(760, 16, 400, 72)),
	}


func _plate_rect(node: Control, fallback: Rect2) -> Rect2:
	if node == null:
		return fallback
	var rect := node.get_global_rect()
	if rect.size.x < 8.0 or rect.size.y < 8.0:
		return fallback
	return rect


func _hide_streak() -> void:
	_streak_left = 0.0
	_streak_text = ""
	if _streak_banner != null:
		_streak_banner.visible = false
		_streak_banner.modulate = Color.WHITE
		_streak_banner.scale = Vector2.ONE


func _fit_streak() -> void:
	if _streak_banner == null:
		return
	var min_size := _streak_banner.get_combined_minimum_size()
	var width := maxf(min_size.x, 280.0)
	var height := maxf(min_size.y, 64.0)
	_streak_banner.offset_left = -width * 0.5
	_streak_banner.offset_right = width * 0.5
	_streak_banner.offset_top = 16.0
	_streak_banner.offset_bottom = 16.0 + height


func _set_calling_badge(calling: String) -> void:
	if _calling_label == null:
		return
	_calling_label.text = calling if calling != "" else "No Calling"
	if _calling_badge != null:
		var hot := calling != "" and calling != "No Calling"
		_calling_badge.add_theme_stylebox_override("panel", HudChrome.pill_style(Color("3A2418"), Color("FF6A4A") if hot else Color("F0C14A")))


func _refresh_moon_strip(sim: GameSimulation) -> void:
	if _moon_strip == null:
		return
	var combat := sim.phase == GameSimulation.Phase.COMBAT
	var total := maxi(sim.wave_size, 1)
	_moon_strip.wave_ratio = float(sim.wave_killed) / float(total) if combat else 0.0
	_moon_strip.moon_ratio = HudChrome.moon_cycle_ratio(sim.wave_index, sim.wave_killed, sim.wave_size, combat)
	_moon_strip.hot = sim.enemies_remaining() <= 3 and combat
	_moon_strip.queue_redraw()


func _pulse_hud() -> void:
	var beat := 0.5 + 0.5 * sin(_hud_clock * 8.0)
	if _house_bar != null and _low_hp:
		_house_bar.modulate = Color(1.0, 0.72 + 0.28 * beat, 0.72 + 0.28 * beat, 1.0)
	elif _house_bar != null:
		_house_bar.modulate = Color.WHITE
	if _reload_bar != null and _reloading:
		_reload_bar.modulate = Color(1.0, 0.86 + 0.14 * beat, 0.62 + 0.28 * beat, 1.0)
		if _reload_label != null:
			_reload_label.modulate = Color(1.0, 0.92 + 0.08 * beat, 0.78 + 0.18 * beat, 1.0)
	elif _reload_bar != null:
		_reload_bar.modulate = Color.WHITE
		if _reload_label != null:
			_reload_label.modulate = Color.WHITE


func coin_home() -> Vector2:
	if _coins_label == null:
		return Vector2(1680, 90)
	return _coins_label.get_global_rect().get_center()

func _build_banner() -> void:
	_banner = PanelContainer.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.07, 0.86)
	style.border_color = Color("E7D3A1")
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.content_margin_left = 36.0
	style.content_margin_right = 36.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 18.0
	_banner.add_theme_stylebox_override("panel", style)
	add_child(_banner)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner.add_child(box)
	_banner_title = _label("Wave 1", 58)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_banner_title)
	_banner_sub = _label("Starts in 4", 32)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_banner_sub)
	_hint = _label("Click a monster to focus fire.", 24)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)
	_badge_caption = _label("Coming up the hill", 18, Color("E7D3A1"))
	_badge_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_caption.visible = false
	box.add_child(_badge_caption)
	_badge_row = HBoxContainer.new()
	_badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_badge_row.add_theme_constant_override("separation", 8)
	_badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_row.visible = false
	box.add_child(_badge_row)
	_build_quiet_banner()


func _build_quiet_banner() -> void:
	_quiet_banner = PanelContainer.new()
	_quiet_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_quiet_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quiet_banner.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.07, 0.86)
	style.border_color = Color("F0C14A")
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	_quiet_banner.add_theme_stylebox_override("panel", style)
	add_child(_quiet_banner)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_quiet_banner.add_child(box)
	_quiet_title = _label("The hill goes quiet", 26, Color("F0D48A"))
	_quiet_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_quiet_title)
	_quiet_row = HBoxContainer.new()
	_quiet_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_quiet_row.add_theme_constant_override("separation", 8)
	_quiet_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_quiet_row)


func _refresh_quiet(sim: GameSimulation) -> void:
	if _quiet_banner == null:
		return
	var show := WaveTelegraph.boss_quiet(sim)
	_quiet_banner.visible = show
	if not show:
		return
	_quiet_title.text = WaveTelegraph.caption(sim)
	_refresh_badges(_quiet_row, null, sim)
	_fit_quiet()


func _refresh_badges(row: HBoxContainer, caption: Label, sim: GameSimulation) -> void:
	if row == null:
		return
	var rows: Array = WaveTelegraph.badges(sim)
	var key := "%d:%s" % [sim.wave_index, str(rows)]
	if caption != null:
		caption.visible = not rows.is_empty()
		caption.text = WaveTelegraph.caption(sim)
	row.visible = not rows.is_empty()
	if key == _badge_key and row.get_child_count() == rows.size():
		return
	_badge_key = key
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for entry in rows:
		var badge := EnemyBadge.new()
		var tex: Texture2D = null
		if _art != null and _art.has_method("portrait"):
			tex = _art.portrait(str(entry.get("id", "")))
		badge.setup(entry, tex)
		row.add_child(badge)


func _fit_quiet() -> void:
	if _quiet_banner == null:
		return
	var min_size := _quiet_banner.get_combined_minimum_size()
	var width := maxf(min_size.x, 420.0)
	var top := 728.0
	_quiet_banner.offset_left = -width * 0.5
	_quiet_banner.offset_right = width * 0.5
	_quiet_banner.offset_top = top
	_quiet_banner.offset_bottom = top + min_size.y

func _build_end_panel() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.012, 0.03, 0.78)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_panel.offset_left = 28.0
	_end_panel.offset_top = 16.0
	_end_panel.offset_right = -28.0
	_end_panel.offset_bottom = -16.0
	_end_panel.visible = false
	_end_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var end_style := UiKit.panel_style()
	end_style.bg_color = Color(0.094, 0.071, 0.118, 0.94)
	end_style.border_color = Color("C89B54")
	end_style.set_border_width_all(3)
	end_style.set_corner_radius_all(18)
	end_style.content_margin_left = 28.0
	end_style.content_margin_right = 28.0
	end_style.content_margin_top = 18.0
	end_style.content_margin_bottom = 18.0
	_end_panel.add_theme_stylebox_override("panel", end_style)
	call_deferred("_decorate_end_panel")
	add_child(_end_panel)
	_end_box = VBoxContainer.new()
	_end_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_box.add_theme_constant_override("separation", 4)
	_end_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_panel.add_child(_end_box)


func _decorate_end_panel() -> void:
	if _end_panel != null:
		UiKit.decorate_gothic_panel(_end_panel)


func _refresh_end(sim: GameSimulation) -> void:
	var ended := sim.phase == GameSimulation.Phase.WON or sim.phase == GameSimulation.Phase.LOST
	_dim.visible = ended
	_end_panel.visible = ended
	if _left_plate != null:
		_left_plate.visible = not ended
	elif _hud_left != null:
		_hud_left.visible = not ended
	if _right_plate != null:
		_right_plate.visible = not ended
	elif _hud_right != null:
		_hud_right.visible = not ended
	if ended:
		_hide_streak()
	if not ended:
		_end_key = ""
		return
	var key := "%d:%d:%d" % [int(sim.phase), sim.players.size(), sim.wave_index]
	if key == _end_key:
		_dim.move_to_front()
		_end_panel.move_to_front()
		return
	_end_key = key
	_fill_end(sim)
	_dim.move_to_front()
	_end_panel.move_to_front()


func _fill_end(sim: GameSimulation) -> void:
	for child in _end_box.get_children():
		_end_box.remove_child(child)
		child.free()
	var won := sim.phase == GameSimulation.Phase.WON
	var total := EndlessMode.authored_count(sim)
	var reached := total if won else sim.wave_reached()
	var stage := StageCatalog.by_id(sim.stage_id)
	var house_name := "House"
	if stage != null and str(stage.health_label) != "":
		house_name = str(stage.health_label)
	var fallen := "The %s fell" % house_name.to_lower()
	var title := _label("Victory" if won else fallen, 42, Color("F0C975") if won else Color("FF9A8A"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_box.add_child(title)
	var stage_name := stage.display_name if stage != null else "Northgate Mansion"
	var endless := EndlessMode.is_active(sim)
	var clear_text := "Reached Endless wave %d" % reached if endless else ("Cleared wave %d of %d" % [total, total] if won else "Fell on wave %d of %d" % [reached, total])
	var sub_text := "%s   ·   %s" % [stage_name, clear_text]
	var sub := _label(sub_text, 22, Color("F5E9D3"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_box.add_child(sub)
	_end_box.add_child(_mutator_pills(sim.mutators, true))
	var me := _local_defender()
	var summary := _run_summary(sim, me)
	var record := MatchRecords.consider_run(summary)
	var award_key := "%d:%d:%d:%d" % [int(sim.phase), sim.wave_index, sim.kills, int(sim.match_time * 10.0)]
	if award_key != _meta_award_key:
		_meta_award_key = award_key
		_meta_award = MetaProgression.award_run(MetaProgression.summarize_run(sim, me))
		if sfx != null and sfx.has_method("play"):
			if not (_meta_award.get("new_unlocks", []) as Array).is_empty() or bool(_meta_award.get("leveled", false)):
				sfx.play("meta_unlock")
			else:
				sfx.play("meta_buy")
	var count := sim.players.size()
	var fonts := _end_fonts(count)
	if count <= 1 and not sim.players.is_empty():
		var split := HBoxContainer.new()
		split.mouse_filter = Control.MOUSE_FILTER_IGNORE
		split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.add_theme_constant_override("separation", 18)
		split.alignment = BoxContainer.ALIGNMENT_CENTER
		var card := _stats_card(sim, summary, record, 2)
		card.custom_minimum_size = Vector2(760, 0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.add_child(card)
		var column := _player_column(sim, sim.players[0], fonts)
		column.custom_minimum_size = Vector2(640, 0)
		split.add_child(column)
		_end_box.add_child(split)
	else:
		_end_box.add_child(_stats_card(sim, summary, record, 4))
	if bool(record["improved"]):
		var banner := _label("NEW BEST", 22, Color("F0C975"))
		banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_end_box.add_child(banner)
	if count > 1:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 20)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		# Two or three columns stay a readable width and sit in the middle.
		# Four fill the row so the names still fit on one line.
		var column_width := 640.0 if count == 2 else (500.0 if count == 3 else 0.0)
		if column_width > 0.0:
			var center := CenterContainer.new()
			center.mouse_filter = Control.MOUSE_FILTER_IGNORE
			center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			center.add_child(row)
			_end_box.add_child(center)
		else:
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_end_box.add_child(row)
		for player in sim.players:
			var column := _player_column(sim, player, fonts)
			if column_width > 0.0:
				column.custom_minimum_size = Vector2(column_width, 0)
			else:
				column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(column)
	var max_hp := int(round(sim.house_max()))
	var left := int(round(sim.house_hp))
	var lost := int(round(sim.damage_to_house))
	_end_box.add_child(_team_line([
		"Waves cleared  %d" % sim.waves_cleared(),
		"%s  %d / %d" % [house_name, left, max_hp],
		"HP lost  %d" % lost,
	], 22))
	_end_box.add_child(_team_line([
		"Survivor kills  %d" % sim.survivor_kills,
		"Defenses bought  %d" % sim.defenses_bought,
		"Time  %s" % _clock(sim.match_time),
	], 22))
	var best := _label("Best wave %d     Most kills %d     Best headshots %d     Best score %d" % [int(record["wave"]), int(record["kills"]), int(record["crits"]), int(record.get("score", 0))], 20, Color("E7D3A1"))
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_box.add_child(best)
	_end_box.add_child(_meta_strip())
	var buttons := HBoxContainer.new()
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_theme_constant_override("separation", 24)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_play_again = _end_button("Play again", func() -> void:
		if on_retry.is_valid():
			on_retry.call()
		else:
			get_tree().reload_current_scene()
	, true, 240.0)
	var ledger := _end_button("Estate Ledger", func() -> void:
		if on_ledger.is_valid():
			on_ledger.call()
		elif on_menu.is_valid():
			Net.open_ledger = true
			on_menu.call()
		else:
			Net.open_ledger = true
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	, true, 240.0)
	var menu := _end_button("Main menu", func() -> void:
		if on_menu.is_valid():
			on_menu.call()
		else:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	, true, 240.0)
	buttons.add_child(_play_again)
	if won and not EndlessMode.is_active(sim) and on_continue_endless.is_valid():
		buttons.add_child(_end_button("Hold the Hill", func() -> void:
			on_continue_endless.call()
		, true, 240.0))
	buttons.add_child(ledger)
	buttons.add_child(menu)
	_end_box.add_child(buttons)
	_play_again.focus_neighbor_left = _play_again.get_path()
	_play_again.focus_neighbor_right = ledger.get_path() if not (won and not EndlessMode.is_active(sim) and on_continue_endless.is_valid()) else _play_again.get_path()
	_play_again.focus_neighbor_top = _play_again.get_path()
	_play_again.focus_neighbor_bottom = _play_again.get_path()
	ledger.focus_neighbor_left = _play_again.get_path()
	ledger.focus_neighbor_right = menu.get_path()
	ledger.focus_neighbor_top = ledger.get_path()
	ledger.focus_neighbor_bottom = ledger.get_path()
	menu.focus_neighbor_left = ledger.get_path()
	menu.focus_neighbor_right = menu.get_path()
	menu.focus_neighbor_top = menu.get_path()
	menu.focus_neighbor_bottom = menu.get_path()
	_play_again.grab_focus()


func _meta_strip() -> Control:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("120E18")
	style.border_color = Color("F5B951")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var award := _meta_award
	var profile: Dictionary = award.get("profile", MetaProgression.load_profile())
	var bar: Dictionary = award.get("xp_bar", MetaProgression.xp_into_level(int(profile.get("account_xp", 0))))
	var line := _label("Gold earned  %d     Account XP  +%d     Level %d" % [
		int(award.get("gold_gain", 0)),
		int(award.get("xp_gain", 0)),
		int(award.get("level_after", profile.get("account_level", 1))),
	], 20, Color("F5B951"))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(line)
	var xp_bar := ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.max_value = 1.0
	xp_bar.value = float(bar.get("ratio", 0.0))
	xp_bar.custom_minimum_size = Vector2(0, 12)
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color("241C2B")
	back.set_corner_radius_all(6)
	var front := StyleBoxFlat.new()
	front.bg_color = Color("F5B951")
	front.set_corner_radius_all(6)
	xp_bar.add_theme_stylebox_override("background", back)
	xp_bar.add_theme_stylebox_override("fill", front)
	box.add_child(xp_bar)
	var unlocks: Array = award.get("new_unlocks", [])
	var unlock_text := "No new weapons this night."
	if bool(award.get("leveled", false)):
		unlock_text = "Account Level %d." % int(award.get("level_after", 1))
	if not unlocks.is_empty():
		var names: PackedStringArray = PackedStringArray()
		var db := ContentDB.load_default()
		for id in unlocks:
			var data: WeaponData = db.weapons.get(str(id))
			names.append(data.display_name if data != null else str(id))
		unlock_text = "Unlocked  %s" % ", ".join(names)
	var unlock_line := _label(unlock_text, 18, Color("F5E9D3"))
	unlock_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(unlock_line)
	return card


func _refresh_mutators(sim: GameSimulation) -> void:
	if _mutator_row == null:
		return
	var ids := BloodMoon.sanitize(sim.mutators)
	for extra_id in ChallengeRuns.sanitize(sim.challenge_mutators):
		ids.append(extra_id)
	var key := ",".join(ids)
	if ChallengeRuns.is_mode(sim.run_mode):
		key += "|%s|%d" % [sim.challenge_key, sim.challenge_seed]
	var shown := ids.size() + (1 if ChallengeRuns.is_mode(sim.run_mode) else 0)
	if key == _mutator_key and _mutator_row.get_child_count() == shown:
		_mutator_row.visible = shown > 0
		return
	_mutator_key = key
	for child in _mutator_row.get_children():
		_mutator_row.remove_child(child)
		child.free()
	_mutator_row.visible = shown > 0
	if ChallengeRuns.is_mode(sim.run_mode):
		_mutator_row.add_child(_mutator_pill("%s %d" % [sim.challenge_key, sim.challenge_seed]))
	for id in ids:
		var short := ChallengeRuns.short_name(id) if ChallengeRuns.known(id) and not BloodMoon.known(id) else BloodMoon.short_name(id)
		_mutator_row.add_child(_mutator_pill(short))


func _mutator_pills(ids, centered: bool) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER if centered else BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	var clean := BloodMoon.sanitize(ids)
	if clean.is_empty():
		var none := _label("No Blood Moon mutators", 18, Color("A89BB3"))
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(none)
		return row
	var badge := _mutator_pill("BLOOD MOON")
	row.add_child(badge)
	for id in clean:
		row.add_child(_mutator_pill(BloodMoon.display_name(id)))
	return row


func _mutator_pill(text: String) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", UiKit.pill_style(Color("3A1820"), Color("C45A4A"), 12))
	var label := _label(text, 16, Color("FFD0C8"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(label)
	return pill


func _run_summary(sim: GameSimulation, me: PlayerState) -> Dictionary:
	var kills := 0
	var crits := 0
	var chains := 0
	var banshees := 0
	var coffins := 0
	var shots := 0
	var hits := 0
	var coins := 0
	var abilities := 0
	for player in sim.players:
		kills += player.stat_kills
		crits += player.stat_crits
		chains += player.stat_rind_chains
		banshees += player.stat_kills_banshee
		coffins += player.stat_kills_coffin
		shots += player.stat_shots
		hits += player.stat_hits
		coins += player.stat_coins_earned
		abilities += player.stat_abilities
	if me != null and sim.players.size() <= 1:
		kills = me.stat_kills
		crits = me.stat_crits
		chains = me.stat_rind_chains
		banshees = me.stat_kills_banshee
		coffins = me.stat_kills_coffin
		shots = me.stat_shots
		hits = me.stat_hits
		coins = me.stat_coins_earned
		abilities = me.stat_abilities
	var won := sim.phase == GameSimulation.Phase.WON
	var reached := sim.wave_reached() if EndlessMode.is_active(sim) else (EndlessMode.authored_count(sim) if won else sim.wave_reached())
	var score := BloodMoon.run_score(kills, reached, crits, sim.house_hp, sim.mutators)
	if EndlessMode.is_active(sim):
		score = EndlessMode.run_score(reached, kills, crits, sim.house_hp)
	return {
		"wave": reached,
		"kills": kills,
		"crits": crits,
		"rind_chains": chains,
		"banshees": banshees,
		"coffins": coffins,
		"shots": shots,
		"hits": hits,
		"coins": coins,
		"abilities": abilities,
		"score": score,
	}


func _stats_card(sim: GameSimulation, summary: Dictionary, record: Dictionary, columns: int = 4) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color("120E18")
	style.border_color = Color("C89B54")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", style)
	var wrap := VBoxContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_theme_constant_override("separation", 8)
	card.add_child(wrap)
	var heading := _label("Run tally", 22, Color("F0C975"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrap.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = maxi(columns, 2)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	var shots := int(summary["shots"])
	var hits := int(summary["hits"])
	var accuracy := "—" if shots <= 0 else "%d%%" % int(round(100.0 * float(hits) / float(shots)))
	_add_stat_cell(grid, "Kills", str(int(summary["kills"])), bool(record.get("new_kills", false)))
	_add_stat_cell(grid, "Headshots", str(int(summary["crits"])), bool(record.get("new_crits", false)))
	_add_stat_cell(grid, "Rind chains", str(int(summary["rind_chains"])), bool(record.get("new_rind_chains", false)))
	_add_stat_cell(grid, "Banshees / Coffins", "%d / %d" % [int(summary["banshees"]), int(summary["coffins"])], false)
	_add_stat_cell(grid, "Shots", str(shots), false)
	_add_stat_cell(grid, "Accuracy", accuracy, false)
	_add_stat_cell(grid, "Coins earned", str(int(summary["coins"])), bool(record.get("new_coins", false)))
	_add_stat_cell(grid, "Abilities cast", str(int(summary["abilities"])), bool(record.get("new_abilities", false)))
	_add_stat_cell(grid, "Score", str(int(summary.get("score", 0))), bool(record.get("new_score", false)))
	wrap.add_child(grid)
	return card


func _add_stat_cell(grid: GridContainer, caption: String, value: String, new_best: bool) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	box.add_child(_label(caption, 15, Color("A89BB3")))
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 8)
	line.add_child(_label(value, 24, Color("F5E9D3")))
	if new_best:
		line.add_child(_label("NEW BEST", 14, Color("F0C975")))
	box.add_child(line)
	grid.add_child(box)


func _end_fonts(count: int) -> Dictionary:
	if count <= 1:
		return {"name": 28, "body": 20, "break": 17, "damage": 30}
	if count == 2:
		return {"name": 26, "body": 20, "break": 17, "damage": 30}
	return {"name": 24, "body": 18, "break": 16, "damage": 26}


func _player_column(sim: GameSimulation, player: PlayerState, fonts: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241C2B")
	style.border_color = _coat_color(player.coat)
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	card.add_child(box)
	var name := player.display_name if player.display_name != "" else "Defender"
	var heading := _label(name, int(fonts["name"]), _coat_color(player.coat))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.clip_text = true
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(heading)
	var body := int(fonts["body"])
	var dim := int(fonts["break"])
	var ink := Color("F6EBD4")
	var muted := Color("D7C4A4")
	box.add_child(_stat_row("Kills", str(player.stat_kills), body, ink, ink))
	box.add_child(_stat_row("Headshots", str(player.stat_crits), body, ink, ink))
	box.add_child(_stat_row("Rind chains", str(player.stat_rind_chains), dim, muted, muted))
	box.add_child(_stat_row("Banshee", str(player.stat_kills_banshee), dim, muted, muted))
	box.add_child(_stat_row("Coffin", str(player.stat_kills_coffin), dim, muted, muted))
	box.add_child(_stat_row("Rindwalker", str(player.stat_kills_rindwalker), dim, muted, muted))
	box.add_child(_stat_row("Shots", str(player.stat_shots), body, ink, ink))
	box.add_child(_stat_row("Hits", str(player.stat_hits), body, ink, ink))
	box.add_child(_stat_row("Accuracy", _accuracy_text(player), body, ink, ink))
	box.add_child(_stat_row("Damage", _grouped(int(round(player.stat_damage))), int(fonts["damage"]), Color("E7D3A1"), Color("FFE08A")))
	box.add_child(_stat_row("Coins earned", str(player.stat_coins_earned), body, ink, ink))
	box.add_child(_stat_row("Coins spent", str(player.stat_coins_spent), body, ink, ink))
	box.add_child(_stat_row("Abilities", str(player.stat_abilities), body, ink, ink))
	box.add_child(_stat_row("Favourite", _weapon_name(sim, player.favourite_weapon_id()), body, ink, ink))
	var tally := _weapon_tally(sim, player)
	if tally != "":
		box.add_child(_stat_row("Guns", tally, dim, muted, muted))
	box.add_child(_stat_row("Best streak", str(player.stat_best_streak), body, ink, ink))
	return card


func _coat_color(index: int) -> Color:
	var coats: Array[Color] = [
		Color("F0A050"),
		Color("9EC0FF"),
		Color("8EE0A0"),
		Color("E0B0FF"),
	]
	return coats[posmod(index, coats.size())]


func _accuracy_text(player: PlayerState) -> String:
	if player.stat_shots <= 0:
		return "—"
	var pct := int(round(100.0 * float(player.stat_hits) / float(player.stat_shots)))
	return "%d%%" % pct


func _weapon_tally(sim: GameSimulation, player: PlayerState) -> String:
	var rows: Array = []
	for weapon_id in player.stat_weapon_kills.keys():
		var count := int(player.stat_weapon_kills[weapon_id])
		if count <= 0:
			continue
		rows.append({"id": str(weapon_id), "n": count})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["n"]) == int(b["n"]):
			return str(a["id"]) < str(b["id"])
		return int(a["n"]) > int(b["n"])
	)
	var parts: PackedStringArray = PackedStringArray()
	for row in rows:
		parts.append("%s %d" % [_weapon_name(sim, str(row["id"])), int(row["n"])])
	return ", ".join(parts)


func _weapon_name(sim: GameSimulation, weapon_id: String) -> String:
	if weapon_id == "":
		return "—"
	var data: WeaponData = sim.weapons.get(weapon_id)
	if data == null or data.display_name == "":
		return weapon_id
	return data.display_name


func _stat_row(caption: String, value: String, size: int, color: Color, value_color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	var left := _label(caption, size, color)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := _label(value, size, value_color)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(left)
	row.add_child(right)
	return row


func _team_line(parts: PackedStringArray, size: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 36)
	for part in parts:
		row.add_child(_label(part, size, Color("F6EBD4")))
	return row


func _clock(seconds: float) -> String:
	var total := maxi(int(floor(maxf(seconds, 0.0))), 0)
	var minutes := int(total / 60.0)
	var secs := total % 60
	if minutes >= 60:
		var hours := int(minutes / 60.0)
		minutes = minutes % 60
		return "%d:%02d:%02d" % [hours, minutes, secs]
	return "%d:%02d" % [minutes, secs]


func _grouped(n: int) -> String:
	var sign := "-" if n < 0 else ""
	var text := str(absi(n))
	var out := ""
	while text.length() > 3:
		out = "," + text.substr(text.length() - 3, 3) + out
		text = text.substr(0, text.length() - 3)
	return sign + text + out


func _end_button(text: String, on_pressed: Callable, focusable: bool = false, width: float = 210.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 52.0 if focusable else 48.0)
	button.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.add_theme_font_size_override("font_size", 26 if focusable else 24)
	button.add_theme_color_override("font_color", Color("F6EBD4"))
	button.add_theme_color_override("font_hover_color", Color("FFF8E8"))
	button.add_theme_color_override("font_focus_color", Color("FFF8E8"))
	button.add_theme_stylebox_override("normal", _end_style(Color("3A2418")))
	button.add_theme_stylebox_override("hover", _end_style(Color("5A3824")))
	button.add_theme_stylebox_override("pressed", _end_style(Color("2A1A12")))
	var focus := _end_style(Color("5A3824"))
	if focusable:
		focus.border_color = Color("F0A030")
		focus.set_border_width_all(4)
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(on_pressed)
	return button

func _end_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color("E7D3A1")
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	return style

func settle_xp(total: float) -> void:
	banked_xp = total
	if _sim == null or _sim.phase != GameSimulation.Phase.LEVEL_UP:
		flourish = FLOURISH_IDLE
		hold_full = false
		flash = 0.0

func on_wisp_landed(amount: float) -> void:
	var cap := _sim.xp if _sim != null else banked_xp + amount
	banked_xp = minf(banked_xp + amount, cap)
	pulse = 0.22

func xp_home() -> Vector2:
	if _xp_line == null:
		return Vector2(120, 110)
	var rect := _xp_line.get_global_rect()
	var ratio := float(xp_view()["ratio"])
	return Vector2(rect.position.x + rect.size.x * clampf(ratio, 0.06, 0.94), rect.position.y + rect.size.y * 0.5)

func _draw_xp_line() -> void:
	if _xp_line == null:
		return
	var size := _xp_line.size
	if size.x < 2.0 or size.y < 1.0:
		return
	var ink := HudChrome.INK
	_xp_line.draw_rect(Rect2(Vector2.ZERO, size), ink)
	var inner := Rect2(Vector2(3, 3), size - Vector2(6, 6))
	var track := Color(0.18, 0.14, 0.12, 0.94)
	if _xp_glow > 0.02:
		track = track.lerp(Color("E7FFFB"), clampf(_xp_glow, 0.0, 1.0))
	_xp_line.draw_rect(inner, track)
	if _xp_ratio > 0.002:
		var fill := Color("5EEDD6").lerp(Color("E7FFFB"), clampf(_xp_glow, 0.0, 0.8))
		_xp_line.draw_rect(Rect2(inner.position, Vector2(inner.size.x * _xp_ratio, inner.size.y)), fill)

func xp_view() -> Dictionary:
	var shown := banked_xp
	var level := _visual_level(shown)
	var prev := _threshold(level)
	var nxt := _threshold(level + 1)
	var span := 1.0
	var into := 1.0
	var ratio := 1.0
	var text := "Max"
	var badge_level := level
	if hold_full and _sim != null:
		badge_level = maxi(_sim.level - 1, 1)
		prev = _threshold(badge_level)
		nxt = _threshold(badge_level + 1)
	if is_inf(nxt):
		text = "Max"
		ratio = 1.0
	else:
		span = maxf(nxt - prev, 1.0)
		into = span if hold_full else clampf(shown - prev, 0.0, span)
		ratio = clampf(into / span, 0.0, 1.0)
		text = "%d / %d" % [int(round(into)), int(round(span))]
	var fill := Color("5EEDD6").lerp(Color("E7FFFB"), clampf(pulse / 0.22, 0.0, 0.7))
	fill = fill.lerp(Color("FFFFFF"), clampf(flash / 0.34, 0.0, 0.72))
	return {
		"ratio": ratio,
		"text": text,
		"badge": "Lv %d" % badge_level,
		"pulse": pulse,
		"flash": flash,
		"fill": fill,
	}

func _threshold(level: int) -> float:
	if _sim == null or _sim.progression == null:
		return 0.0 if level <= 1 else INF
	var authored := _sim.progression.xp_to_reach(level)
	if is_inf(authored) and EndlessMode.is_active(_sim):
		return EndlessMode.xp_to_reach(_sim.progression, level, _sim.wave_players)
	return authored

func _visual_level(total: float) -> int:
	var level := 1
	var cap := 80 if _sim != null and EndlessMode.is_active(_sim) else 30
	while level < cap:
		var need := _threshold(level + 1)
		if is_inf(need) or total + 0.001 < need:
			return level
		level += 1
	return level

func _note_phase(sim: GameSimulation) -> void:
	if sim.phase == GameSimulation.Phase.LEVEL_UP and flourish == FLOURISH_IDLE:
		flourish = FLOURISH_WAIT

func _process(delta: float) -> void:
	delta *= Net.presentation_scale
	_hud_clock += delta
	_pulse_hud()
	tick_streak(delta)
	if _swap_flash > 0.0:
		_swap_flash = maxf(_swap_flash - delta, 0.0)
		_paint_ammo_flash()
	pulse = maxf(pulse - delta, 0.0)
	if _fps_label != null:
		var match_over := _sim != null and (_sim.phase == GameSimulation.Phase.WON or _sim.phase == GameSimulation.Phase.LOST)
		_fps_label.visible = Net.show_fps and not match_over
		if Net.show_fps:
			_fps_label.text = "FPS %d" % int(Engine.get_frames_per_second())
	if _sim == null:
		return
	if _sim.phase != GameSimulation.Phase.LEVEL_UP:
		if flourish != FLOURISH_IDLE:
			flourish = FLOURISH_IDLE
			hold_full = false
			flash = 0.0
		if _level_root != null:
			_level_root.visible = false
		return
	if flourish == FLOURISH_IDLE:
		flourish = FLOURISH_WAIT
	if flourish == FLOURISH_WAIT:
		var flying: bool = _wisps != null and bool(_wisps.xp_flying())
		if not flying:
			hold_full = true
			flourish = FLOURISH_SWIRL
			swirl_left = 0.4
			flash = 0.34
			pulse = 0.22
			if _wisps != null:
				_wisps.start_swirl()
	elif flourish == FLOURISH_SWIRL:
		swirl_left = maxf(swirl_left - delta, 0.0)
		flash = maxf(flash - delta, 0.0)
		if swirl_left <= 0.0:
			flourish = FLOURISH_CARDS
			hold_full = false
			flash = 0.0
	if _level_root != null:
		_level_root.visible = flourish == FLOURISH_CARDS

func _refresh_level_up(sim: GameSimulation) -> void:
	var showing := sim.phase == GameSimulation.Phase.LEVEL_UP and flourish == FLOURISH_CARDS
	_level_root.visible = showing
	if not showing:
		if sim.phase != GameSimulation.Phase.LEVEL_UP:
			_offer_key = ""
		return
	var player := _local_defender()
	if player == null:
		_level_root.visible = false
		return
	var waiting := _waiting_text(sim, player)
	var key := "%d|%s|%s|%s|%s" % [sim.level, "1" if player.reroll_available else "0", "|".join(player.offer_ids), "1" if player.choosing else "0", waiting]
	_level_title.text = "Level %d" % sim.level
	if player.choosing:
		var focus_id := player.focus_gun if player.focus_gun != "" else player.weapon_id
		var focus_gun: WeaponData = sim.weapons.get(focus_id)
		var focus_name := focus_gun.display_name if focus_gun != null else "your gun"
		_level_sub.text = "Focus: %s. Gun, tactic, then a stat. The hill waits." % focus_name
	else:
		_level_sub.text = "Your upgrade is locked in."
	_waiting.text = waiting
	_waiting.visible = waiting != ""
	_card_row.visible = player.choosing
	_reroll.visible = player.choosing
	_reroll.disabled = not player.reroll_available
	_reroll.text = "Reroll" if player.reroll_available else "Reroll used"
	if key == _offer_key:
		return
	_offer_key = key
	for child in _card_row.get_children():
		child.queue_free()
	for i in player.offer_ids.size():
		_card_row.add_child(_make_card(sim, player, player.offer_ids[i], i))

func _local_defender() -> PlayerState:
	if _sim == null:
		return null
	var player := _sim.player_by_id(local_player_id)
	if player == null and not _sim.players.is_empty():
		return _sim.players[0]
	return player

func _on_pick(index: int) -> void:
	if on_choose.is_valid():
		on_choose.call(index)
	elif _sim != null:
		_sim.command_choose(local_player_id, index)

func _on_reroll() -> void:
	if on_reroll.is_valid():
		on_reroll.call()
	elif _sim != null:
		_sim.command_reroll(local_player_id)

func _make_card(sim: GameSimulation, player: PlayerState, id: String, index: int) -> Control:
	var card = _OfferCard.new()
	card.configure(_OfferCopy.level_card(sim, player, id))
	card.chosen.connect(_on_pick.bind(index))
	return card

func _card_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 22.0
	style.content_margin_bottom = 18.0
	return style

func _build_level_up() -> void:
	_level_root = Control.new()
	_level_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_level_root.visible = false
	_level_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_level_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Sit the cards below the rooftop so the title does not cover the defenders.
	center.offset_top = 250.0
	center.offset_bottom = -36.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_root.add_child(center)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	_level_title = _label("Level 2", 48)
	_level_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_level_title)
	_level_sub = _label("Pick one upgrade. The hill waits.", 26)
	_level_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_level_sub)
	_waiting = _label("", 26)
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_waiting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_waiting.custom_minimum_size = Vector2(820, 0)
	_waiting.add_theme_color_override("font_color", Color("F0D48A"))
	_waiting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_waiting)
	_card_row = HBoxContainer.new()
	_card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_row.add_theme_constant_override("separation", 28)
	column.add_child(_card_row)
	_reroll = Button.new()
	_reroll.text = "Reroll"
	_reroll.custom_minimum_size = Vector2(240, 56)
	_reroll.focus_mode = Control.FOCUS_NONE
	_reroll.add_theme_font_size_override("font_size", 26)
	_reroll.add_theme_color_override("font_color", Color("2A1C16"))
	_reroll.add_theme_color_override("font_hover_color", Color("2A1C16"))
	_reroll.add_theme_color_override("font_disabled_color", Color("6B5A48"))
	var reroll_style := _card_style(Color("E7D3A1"), Color("8A4E16"))
	reroll_style.content_margin_top = 8.0
	reroll_style.content_margin_bottom = 8.0
	_reroll.add_theme_stylebox_override("normal", reroll_style)
	_reroll.add_theme_stylebox_override("hover", _card_style(Color("FFF1D0"), Color("C47A32")))
	_reroll.add_theme_stylebox_override("pressed", _card_style(Color("D9C08A"), Color("8A4E16")))
	_reroll.add_theme_stylebox_override("disabled", _card_style(Color("B7A98E"), Color("6B5A48")))
	_reroll.add_theme_stylebox_override("focus", reroll_style)
	_reroll.pressed.connect(_on_reroll)
	column.add_child(_reroll)

func _waiting_text(sim: GameSimulation, player: PlayerState) -> String:
	var names: Array[String] = []
	for entry in sim.choosing_names():
		if entry == player.display_name:
			continue
		names.append(entry)
	if names.is_empty():
		return ""
	if names.size() == 1:
		return "Waiting on %s" % names[0]
	if names.size() == 2:
		return "Waiting on %s and %s" % [names[0], names[1]]
	var last := names[names.size() - 1]
	var head := ""
	for i in names.size() - 1:
		if i > 0:
			head += ", "
		head += names[i]
	return "Waiting on %s, and %s" % [head, last]

func _shopping() -> bool:
	return _sim != null and _sim.phase == GameSimulation.Phase.SHOP


func set_match_chrome(menu_open: bool, banner: String, speed: int) -> void:
	_shown_speed = 2 if speed >= 2 else 1
	if _speed_badge != null:
		_speed_badge.visible = _shown_speed >= 2
	_menu_open = menu_open
	var ended := _sim != null and (_sim.phase == GameSimulation.Phase.WON or _sim.phase == GameSimulation.Phase.LOST)
	if _gear != null:
		_gear.visible = not menu_open and not ended
	if _hint_speed != null:
		_hint_speed.visible = ShotStyle.testing() and not menu_open and banner == "" and not ended and not _shopping()
	if _pause_body != null and overlay_mode != "leave":
		var body := "The hill holds still for everyone."
		if ShotStyle.testing():
			body += "\nF2: speed"
		if _pause_body.text != body:
			_pause_body.text = body
	if _pause_root != null:
		_pause_root.visible = menu_open
	if _remote_root != null:
		var show_banner_pause := banner != "" and not menu_open
		_remote_root.visible = show_banner_pause
		if show_banner_pause and _remote_title != null:
			_remote_title.text = banner
			_fit_remote()
	if menu_open and _pause_root != null:
		_pause_root.move_to_front()
		_fit_pause_panel()
	elif _remote_root != null and _remote_root.visible:
		_remote_root.move_to_front()

func show_settings_page(speed_locked: bool, shown_speed: int) -> void:
	_fill_settings(speed_locked, shown_speed)
	if _pause_page != null:
		_pause_page.visible = false
	if _settings_page != null:
		_settings_page.visible = true
	_fit_pause_panel()

func show_pause_page() -> void:
	if _pause_page != null:
		_pause_page.visible = true
	if _settings_page != null:
		_settings_page.visible = false
	_fit_pause_panel()

func set_overlay(mode: String) -> void:
	overlay_mode = mode
	if _pause_root == null:
		return
	_pause_root.visible = mode != ""
	if mode == "leave":
		_pause_title.text = "Leave this match?"
		_pause_body.text = "The fight keeps going until you leave."
		_pause_resume.text = "Keep fighting"
	else:
		_pause_title.text = "Paused"
		_pause_body.text = "The hill holds still."
		_pause_resume.text = "Resume"

func _build_chrome() -> void:
	_gear = preload("res://scripts/view/gear_button.gd").new()
	_gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_gear.offset_left = -62.0
	_gear.offset_right = -16.0
	_gear.offset_top = 14.0
	_gear.offset_bottom = 60.0
	_gear.pressed.connect(func() -> void:
		if on_gear.is_valid():
			on_gear.call()
	)
	add_child(_gear)
	_fps_label = _label("", 18, Color("F6EBD4"))
	_fps_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_fps_label.offset_left = 20.0
	_fps_label.offset_top = 300.0
	_fps_label.offset_right = 180.0
	_fps_label.offset_bottom = 330.0
	_fps_label.visible = false
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fps_label)
	_testing_toast = preload("res://scripts/view/testing_toast.gd").new()
	_testing_toast.name = "TestingToast"
	add_child(_testing_toast)


func flash_testing(on: bool) -> void:
	if _testing_toast != null:
		_testing_toast.call("flash", on)


func sync_testing_switch() -> void:
	preload("res://scripts/view/settings_form.gd").sync_testing(self)

func _build_pause() -> void:
	_pause_root = Control.new()
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.visible = false
	_pause_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_pause_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.04, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_root.add_child(dim)
	_pause_panel = PanelContainer.new()
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color("2A1C16")
	style.border_color = Color("E7D3A1")
	style.set_border_width_all(4)
	style.set_corner_radius_all(16)
	style.content_margin_left = 32.0
	style.content_margin_right = 32.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 24.0
	_pause_panel.add_theme_stylebox_override("panel", style)
	_pause_root.add_child(_pause_panel)
	_pause_page = VBoxContainer.new()
	_pause_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_page.add_theme_constant_override("separation", 12)
	_pause_page.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_panel.add_child(_pause_page)
	_pause_title = _label("Paused", 46)
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_page.add_child(_pause_title)
	_pause_body = _label("The hill holds still for everyone.", 22)
	_pause_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_body.custom_minimum_size = Vector2(440, 0)
	_pause_page.add_child(_pause_body)
	_pause_resume = _end_button("Resume", func() -> void:
		if on_resume.is_valid():
			on_resume.call()
	)
	_pause_page.add_child(_pause_resume)
	_pause_page.add_child(_end_button("Settings", func() -> void:
		if on_settings.is_valid():
			on_settings.call()
	))
	_pause_page.add_child(_end_button("Main Menu", func() -> void:
		if on_menu.is_valid():
			on_menu.call()
	))
	_settings_page = VBoxContainer.new()
	_settings_page.visible = false
	_settings_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_page.add_theme_constant_override("separation", 8)
	_pause_panel.add_child(_settings_page)
	_remote_root = Control.new()
	_remote_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_remote_root.visible = false
	_remote_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_remote_root)
	var remote_dim := ColorRect.new()
	remote_dim.color = Color(0.02, 0.015, 0.04, 0.45)
	remote_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	remote_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_remote_root.add_child(remote_dim)
	var remote_panel := PanelContainer.new()
	remote_panel.set_anchors_preset(Control.PRESET_CENTER)
	remote_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	remote_panel.add_theme_stylebox_override("panel", style)
	_remote_root.add_child(remote_panel)
	var remote_box := VBoxContainer.new()
	remote_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	remote_box.add_theme_constant_override("separation", 14)
	remote_box.alignment = BoxContainer.ALIGNMENT_CENTER
	remote_panel.add_child(remote_box)
	_remote_title = _label("Paused", 36)
	_remote_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_remote_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_remote_title.custom_minimum_size = Vector2(520, 0)
	remote_box.add_child(_remote_title)
	var remote_hint := _label("The hill holds still until every menu is closed.", 22, Color("E7D3A1"))
	remote_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	remote_box.add_child(remote_hint)
	remote_box.add_child(_end_button("Menu", func() -> void:
		if on_gear.is_valid():
			on_gear.call()
	))

func _fill_settings(speed_locked: bool, shown_speed: int) -> void:
	if _settings_page == null:
		return
	for child in _settings_page.get_children():
		_settings_page.remove_child(child)
		child.queue_free()
	var heading := _label("Settings", 40)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_page.add_child(heading)
	preload("res://scripts/view/settings_form.gd").populate(_settings_page, speed_locked, shown_speed)
	_settings_page.add_child(_end_button("Back", func() -> void:
		show_pause_page()
	))

func _fit_pause_panel() -> void:
	if _pause_panel == null:
		return
	var page := _settings_page if _settings_page != null and _settings_page.visible else _pause_page
	if page == null:
		return
	var min_size := page.get_combined_minimum_size()
	var width := clampf(min_size.x + 80.0, 520.0, 640.0)
	var height := min_size.y + 64.0
	_pause_panel.offset_left = -width * 0.5
	_pause_panel.offset_right = width * 0.5
	_pause_panel.offset_top = -height * 0.5
	_pause_panel.offset_bottom = height * 0.5

func _fit_remote() -> void:
	if _remote_root == null or _remote_root.get_child_count() < 2:
		return
	var panel := _remote_root.get_child(1) as Control
	var min_size := panel.get_combined_minimum_size()
	var width := clampf(min_size.x, 560.0, 760.0)
	var height := maxf(min_size.y, 180.0)
	panel.offset_left = -width * 0.5
	panel.offset_right = width * 0.5
	panel.offset_top = -height * 0.5
	panel.offset_bottom = height * 0.5

func _fit_banner() -> void:
	var min_size := _banner.get_combined_minimum_size()
	var width := maxf(min_size.x, 560.0)
	if _badge_row != null and _badge_row.visible:
		width = maxf(width, float(_badge_row.get_child_count()) * 86.0 + 72.0)
	var top := 728.0
	_banner.offset_left = -width * 0.5
	_banner.offset_right = width * 0.5
	_banner.offset_top = top
	_banner.offset_bottom = top + min_size.y

func _fit_center(panel: Control) -> void:
	var min_size := panel.get_combined_minimum_size()
	# Before the first layout pass a label can report a tiny width and a huge
	# wrapped height. Fall back to the card's real size in that case.
	if min_size.x < 480.0 or min_size.y < 220.0:
		min_size = Vector2(640, 320)
	elif min_size.y > 520.0:
		min_size.y = 360.0
	panel.offset_left = -min_size.x * 0.5
	panel.offset_right = min_size.x * 0.5
	panel.offset_top = -min_size.y * 0.5
	panel.offset_bottom = min_size.y * 0.5

func _ammo_line(sim: GameSimulation, shooter: PlayerState, gun: WeaponData, gun_name: String) -> String:
	var mag := sim.magazine_size(shooter, gun) if gun != null else 0
	if mag > 0:
		return "%s   %d / %d" % [gun_name, mini(shooter.ammo, mag), mag]
	return "%s   %d / ∞" % [gun_name, shooter.ammo]


func _show_reload_for(shooter: PlayerState) -> void:
	var reloading := shooter.reload_duration > 0.0 and shooter.reload_left > 0.0
	if not reloading:
		_show_reload(false, 0.0, "")
		return
	var ratio := clampf(1.0 - shooter.reload_left / shooter.reload_duration, 0.0, 1.0)
	var coil := shooter.weapon_id == "tesla"
	var tint := "tesla" if coil else "gun"
	if tint != _reload_tint and _reload_bar != null:
		_reload_tint = tint
		_paint_reload_bar(coil)
	var verb := "Recharging" if coil else "Reloading"
	_show_reload(true, ratio, "%s  %.1fs" % [verb, shooter.reload_left])


func _show_reload(showing: bool, ratio: float, caption: String) -> void:
	if _reload_bar == null or _reload_label == null:
		return
	_reloading = showing
	_reload_bar.visible = showing
	_reload_label.visible = showing
	if not showing:
		return
	_reload_bar.value = ratio * 100.0
	_reload_label.text = caption


func _paint_ammo_flash() -> void:
	if _ammo_label == null:
		return
	var flash := clampf(_swap_flash / 0.34, 0.0, 1.0)
	_ammo_label.add_theme_color_override("font_color", Color("F0D48A").lerp(Color("FFF8E0"), flash))


func _label(text: String, size: int, color: Color = Color("F6EBD4")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.02, 0.96))
	return label

func _bar(fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	_paint_bar(bar, fill)
	return bar

func _paint_reload_bar(coil: bool) -> void:
	# The night sky is the same brown as the house meter's track, so a partial
	# recharge needs a lighter track or the empty part disappears.
	_paint_bar(_reload_bar, Color("7EE0FF") if coil else Color("F0D48A"), true)


func _paint_bar(bar: ProgressBar, fill: Color, hot: bool = false) -> void:
	HudChrome.paint_bar(bar, fill, hot)
