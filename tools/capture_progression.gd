extends Node

## Night Watch QA still: challenge card, badges, and palette preview.
##   godot --path . --resolution 1920x1080 res://tools/capture_progression.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const DOCS := "res://docs/screenshots"
const ENDLESS_STORE := "user://endless_leaderboard_capture.json"
const CHALLENGE_STORE := "user://challenge_records_capture.json"
const BADGE_STORE := "user://achievements_capture.json"
const PALETTE_STORE := "user://defender_palettes_capture.json"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOCS))
	_seed_preview_state()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("120E18")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var title := UiKit.label("Night Watch  ·  Endless, Challenges, Badges, Palettes", 36, Color("F0C975"))
	title.position = Vector2(80, 28)
	title.size = Vector2(1760, 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)
	root.add_child(_challenge_card())
	root.add_child(_badge_panel())
	root.add_child(_palette_panel())
	await _settle()
	await _save("endless_mutators_achievements_qa")
	print("PROGRESSION_CAPTURE_DONE")
	get_tree().quit(0)


func _seed_preview_state() -> void:
	EndlessMode.store_path = ENDLESS_STORE
	ChallengeRuns.store_path = CHALLENGE_STORE
	Achievements.store_path = BADGE_STORE
	DefenderPalettes.store_path = PALETTE_STORE
	ChallengeRuns.pinned_date = {"year": 2026, "month": 12, "day": 27}
	EndlessMode.clear_board()
	ChallengeRuns.clear_records()
	Achievements.clear()
	DefenderPalettes.clear()
	EndlessMode.record_run({"wave": 44, "score": 8120, "kills": 902, "defender": "Sister Agnes", "weapon": "chandelier", "date": "2026-12-26"})
	var daily := ChallengeRuns.daily_card()
	ChallengeRuns.record_run(ChallengeRuns.DAILY, str(daily["key"]), {"score": 2460, "wave": 30, "kills": 410, "won": true, "seed": int(daily["seed"])})
	for id in ["first_blood", "hundred_graves", "headhunter", "colossus_down", "wax_museum", "past_the_gate", "blood_moon_rising", "gourd_season", "daily_devotee"]:
		Achievements.unlock(id)
	DefenderPalettes.sync_unlocks_from_achievements()
	DefenderPalettes.equip("p1", "p1_crimson_choir")
	DefenderPalettes.equip("p5_agnes", "p5_spectral_mint")


func _challenge_card() -> PanelContainer:
	var card := ChallengeRuns.daily_card()
	var panel := _panel(Vector2(48, 100), Vector2(560, 920))
	var box := _box(panel)
	box.add_child(_label("DAILY CHALLENGE", 18, Color("FF8A7A")))
	box.add_child(_label(str(card.get("title", "Daily")), 30, Color("F0C975")))
	var seed := _label("%s    Seed %d" % [str(card.get("key", "")), int(card.get("seed", 0))], 20, Color("E7D3A1"))
	seed.name = "ChallengeSeed"
	box.add_child(seed)
	for id in card.get("mutators", []):
		box.add_child(_label("•  %s" % ChallengeRuns.display_name(str(id)), 22, Color("F5E9D3")))
		var row := ChallengeRuns.catalog()
		for entry in row:
			if str(entry["id"]) == str(id):
				box.add_child(_label("    %s  ·  %s" % [str(entry.get("risk", "")), str(entry.get("reward", ""))], 16, Color("A89BB3")))
	var best := ChallengeRuns.best_for(ChallengeRuns.DAILY, str(card.get("key", "")))
	box.add_child(_label("Personal best  Wave %d   Score %d" % [int(best.get("wave", 0)), int(best.get("score", 0))], 18, Color("F0C975")))
	box.add_child(_label("Weekly seed  %d" % int(ChallengeRuns.weekly_card().get("seed", 0)), 18, Color("A89BB3")))
	var board := EndlessMode.load_board()
	box.add_child(_label("Endless board", 22, Color("F0C975")))
	for run in board.get("runs", []):
		box.add_child(_label("Wave %d   %d   %s" % [int(run.get("wave", 0)), int(run.get("score", 0)), str(run.get("defender", ""))], 18, Color("F5E9D3")))
	return panel


func _badge_panel() -> PanelContainer:
	var panel := _panel(Vector2(632, 100), Vector2(620, 920))
	var box := _box(panel)
	box.add_child(_label("ACHIEVEMENT BADGES", 18, Color("FF8A7A")))
	var unlocked := Achievements.unlocked_ids()
	box.add_child(_label("%d / %d earned" % [unlocked.size(), Achievements.catalog().size()], 20, Color("E7D3A1")))
	for row in Achievements.catalog():
		var earned := unlocked.has(str(row["id"]))
		box.add_child(_label("%s  %s" % ["◆" if earned else "◇", str(row.get("name", ""))], 18, Color("F0C975") if earned else Color("6E6274")))
	return panel


func _palette_panel() -> PanelContainer:
	var panel := _panel(Vector2(1276, 100), Vector2(596, 920))
	var box := _box(panel)
	box.add_child(_label("DEFENDER PALETTES", 18, Color("FF8A7A")))
	box.add_child(_label("Comic tints for modular IK rigs", 18, Color("A89BB3")))
	for row in DefenderPalettes.catalog():
		var unlocked := DefenderPalettes.is_unlocked(str(row["id"]))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.custom_minimum_size = Vector2(540, 28)
		var swatch := ColorRect.new()
		var tint: Color = row.get("tint", Color.WHITE)
		swatch.color = tint if unlocked else Color("3A3040")
		swatch.custom_minimum_size = Vector2(22, 22)
		line.add_child(swatch)
		var caption := _label("%s  ·  %s" % [str(row.get("name", "")), str(row.get("defender", ""))], 16, Color("F5E9D3") if unlocked else Color("6E6274"))
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(caption)
		box.add_child(line)
	return panel


func _panel(at: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.size = size
	panel.custom_minimum_size = size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.094, 0.071, 0.118, 0.96)
	style.border_color = Color("C89B54")
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _box(panel: PanelContainer) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	return box


func _label(text: String, size: int, color: Color) -> Label:
	var label := UiKit.label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _settle() -> void:
	for _i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("capture image missing")
		get_tree().quit(1)
		return
	var artifact := ARTIFACTS.path_join("%s.png" % name)
	var docs := ProjectSettings.globalize_path(DOCS.path_join("%s.png" % name))
	image.save_png(artifact)
	image.save_png(docs)
	print("shot ", name, " ", image.get_width(), "x", image.get_height())
