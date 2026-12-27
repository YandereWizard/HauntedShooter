extends Control

## Night Watch hub: Endless leaderboard, Daily/Weekly challenge cards,
## achievement badges, and defender palette previews.

signal back_pressed
signal play_endless
signal play_daily
signal play_weekly

var _page := "endless"
var _body: VBoxContainer
var _title: Label
var _tabs: HBoxContainer
var preview_root: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	show_page("endless")


func open() -> void:
	visible = true
	show_page(_page)


func show_page(page: String) -> void:
	_page = page
	_refresh()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.06, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := UiKit.panel()
	panel.position = Vector2(160, 70)
	panel.size = Vector2(1600, 940)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	UiKit.decorate_gothic_panel(panel)
	var wrap := VBoxContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_theme_constant_override("separation", 14)
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.offset_left = 28
	wrap.offset_right = -28
	wrap.offset_top = 22
	wrap.offset_bottom = -22
	panel.add_child(wrap)
	_title = UiKit.label("Night Watch", 40, Color("F0C975"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrap.add_child(_title)
	_tabs = HBoxContainer.new()
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override("separation", 10)
	_tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(_tabs)
	for pair in [["endless", "Endless"], ["daily", "Daily"], ["weekly", "Weekly"], ["badges", "Badges"], ["palettes", "Palettes"]]:
		var page_id := str(pair[0])
		var button := UiKit.utility_button(str(pair[1]), func() -> void: show_page(page_id), 180, 46)
		_tabs.add_child(button)
	_body = VBoxContainer.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	wrap.add_child(_body)
	preview_root = _body
	var back := UiKit.ghost_button("Back", func() -> void: back_pressed.emit(), 180, 48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.add_child(back)


func _refresh() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.free()
	match _page:
		"daily":
			_title.text = "Daily Challenge"
			_fill_challenge(ChallengeRuns.daily_card(), true)
		"weekly":
			_title.text = "Weekly Challenge"
			_fill_challenge(ChallengeRuns.weekly_card(), false)
		"badges":
			_title.text = "Achievement Badges"
			_fill_badges()
		"palettes":
			_title.text = "Defender Palettes"
			_fill_palettes()
		_:
			_title.text = "Endless Survival"
			_fill_endless()


func _fill_endless() -> void:
	var blurb := UiKit.label("Hold the hill past wave 30. Mini-bosses every five waves, dual bosses every ten. Top local runs stay on this machine.", 20, Color("F5E9D3"))
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(blurb)
	var play := UiKit.primary_button("Start Endless", func() -> void: play_endless.emit(), 360, 60)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(play)
	var board := EndlessMode.load_board()
	var head := UiKit.label("Local leaderboard", 24, Color("F0C975"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(head)
	var runs: Array = board.get("runs", [])
	if runs.is_empty():
		var empty := UiKit.label("No Endless runs recorded yet.", 20, Color("A89BB3"))
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_body.add_child(empty)
		return
	var rank := 1
	for row in runs:
		var line := UiKit.label("%d.  Wave %d    Score %d    Kills %d    %s  ·  %s    %s" % [
			rank,
			int(row.get("wave", 0)),
			int(row.get("score", 0)),
			int(row.get("kills", 0)),
			str(row.get("defender", "Defender")),
			str(row.get("weapon", "")),
			str(row.get("date", "")),
		], 20, Color("F5E9D3"))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_body.add_child(line)
		rank += 1


func _fill_challenge(card: Dictionary, daily: bool) -> void:
	var seed_line := UiKit.label("%s    Seed %d" % [str(card.get("key", "")), int(card.get("seed", 0))], 22, Color("F0C975"))
	seed_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_line.name = "ChallengeSeed"
	_body.add_child(seed_line)
	var pills := HBoxContainer.new()
	pills.alignment = BoxContainer.ALIGNMENT_CENTER
	pills.add_theme_constant_override("separation", 10)
	pills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pills.name = "ChallengeMutators"
	_body.add_child(pills)
	for id in card.get("mutators", []):
		pills.add_child(_pill(ChallengeRuns.display_name(str(id))))
	var hint := UiKit.label("Same seed for every defender on this date. Personal bests save locally.", 18, Color("A89BB3"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(hint)
	var best := ChallengeRuns.best_for(ChallengeRuns.DAILY if daily else ChallengeRuns.WEEKLY, str(card.get("key", "")))
	var best_text := "No personal best yet."
	if int(best.get("score", 0)) > 0 or bool(best.get("won", false)):
		best_text = "Personal best  ·  Wave %d    Score %d    Kills %d%s" % [
			int(best.get("wave", 0)),
			int(best.get("score", 0)),
			int(best.get("kills", 0)),
			"    Cleared" if bool(best.get("won", false)) else "",
		]
	var best_label := UiKit.label(best_text, 20, Color("E7D3A1"))
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(best_label)
	var play := UiKit.primary_button("Start Daily" if daily else "Start Weekly", func() -> void:
		if daily:
			play_daily.emit()
		else:
			play_weekly.emit()
	, 360, 60)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(play)


func _fill_badges() -> void:
	var unlocked := Achievements.unlocked_ids()
	var tally := UiKit.label("%d / %d badges earned" % [unlocked.size(), Achievements.catalog().size()], 20, Color("E7D3A1"))
	tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(tally)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.name = "BadgeGrid"
	_body.add_child(grid)
	for row in Achievements.catalog():
		grid.add_child(_badge_card(row, unlocked.has(str(row["id"]))))


func _fill_palettes() -> void:
	DefenderPalettes.sync_unlocks_from_achievements()
	var hint := UiKit.label("Unlock comic palettes with badges. Equip one look per defender.", 18, Color("A89BB3"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.name = "PaletteGrid"
	_body.add_child(grid)
	for row in DefenderPalettes.catalog():
		grid.add_child(_palette_card(row))


func _badge_card(row: Dictionary, earned: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 92)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241C2B") if earned else Color("16121C")
	style.border_color = Color("F0C975") if earned else Color("5A4A58")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	var name := UiKit.label(str(row.get("name", "")), 20, Color("F0C975") if earned else Color("8A7A88"))
	box.add_child(name)
	var blurb := UiKit.label(str(row.get("blurb", "")), 15, Color("F5E9D3") if earned else Color("6E6274"))
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(blurb)
	return card


func _palette_card(row: Dictionary) -> PanelContainer:
	var unlocked := DefenderPalettes.is_unlocked(str(row["id"]))
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(480, 78)
	var style := StyleBoxFlat.new()
	var tint: Color = row.get("tint", Color.WHITE)
	style.bg_color = Color(tint.r, tint.g, tint.b, 0.22) if unlocked else Color("16121C")
	style.border_color = tint if unlocked else Color("5A4A58")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", style)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var swatch := ColorRect.new()
	swatch.color = tint if unlocked else Color("3A3040")
	swatch.custom_minimum_size = Vector2(36, 36)
	box.add_child(swatch)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(text)
	text.add_child(UiKit.label("%s  ·  %s" % [str(row.get("name", "")), str(row.get("defender", ""))], 18, Color("F5E9D3") if unlocked else Color("8A7A88")))
	var need := Achievements.display_name(str(row.get("achievement", "")))
	text.add_child(UiKit.label("Unlocked" if unlocked else "Earn  %s" % need, 15, Color("E7D3A1") if unlocked else Color("6E6274")))
	if unlocked:
		var defender := str(row.get("defender", ""))
		var palette_id := str(row.get("id", ""))
		var equipped := DefenderPalettes.equipped_for(defender) == palette_id
		var button := UiKit.utility_button("Equipped" if equipped else "Equip", func() -> void:
			DefenderPalettes.equip(defender, palette_id)
			show_page("palettes")
		, 120, 40)
		box.add_child(button)
	return card


func _pill(text: String) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", UiKit.pill_style(Color("3A1820"), Color("C45A4A"), 12))
	var label := UiKit.label(text, 16, Color("FFD0C8"))
	pill.add_child(label)
	return pill
