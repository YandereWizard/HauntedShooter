extends SceneTree

## Killstreak tracker medals, combo decay, overlay queue, and preview hotkeys.
##   godot --headless --path . -s res://tests/killstreak_announcer_test.gd

const TrackerScript := preload("res://scripts/announcer/killstreak_tracker.gd")
const OverlayScene := preload("res://scenes/announcer/killstreak_overlay.tscn")
const PreviewScene := preload("res://scenes/announcer/killstreak_preview.tscn")
const FanfareScript := preload("res://scripts/announcer/announcer_fanfare.gd")
const InkScript := preload("res://scripts/announcer/announcer_ink.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var checks := [
		["catalog", _check_catalog()],
		["combo", _check_combo()],
		["window", _check_window()],
		["streak", _check_streak()],
		["specials", _check_specials()],
		["multiplier", _check_multiplier()],
		["signals", _check_signals()],
		["summary", _check_summary()],
		["ink", _check_ink()],
		["fanfare", _check_fanfare()],
		["overlay", await _check_overlay()],
		["preview", await _check_preview()],
	]
	var failed := false
	for row in checks:
		var message := str(row[1])
		if message != "":
			push_error(message)
			print("FAIL ", row[0], ": ", message)
			failed = true
		else:
			print("PASS ", row[0])
	if failed:
		quit(1)
		return
	print("KILLSTREAK ANNOUNCER PASS")
	quit(0)


func _check_catalog() -> String:
	var ids := TrackerScript.medal_ids()
	if ids.size() != 8:
		return "expected 8 medals, got %d" % ids.size()
	var titles := {
		"double_tap": "DOUBLE TAP!",
		"triple_spook": "TRIPLE SPOOK!",
		"crypt_sweep": "CRYPT SWEEP!",
		"bone_collector": "BONE COLLECTOR",
		"graveyard_shift": "GRAVEYARD SHIFT",
		"undead_legend": "UNDEAD LEGEND",
		"boss_buster": "BOSS BUSTER",
		"close_shave": "CLOSE SHAVE",
	}
	for medal_id in ids:
		if TrackerScript.medal_title(medal_id) != str(titles[medal_id]):
			return "%s title mismatch" % medal_id
		if TrackerScript.medal_color(medal_id).a <= 0.0:
			return "%s color missing" % medal_id
	return ""


func _check_combo() -> String:
	var tracker: KillstreakTracker = TrackerScript.new()
	tracker.record_kill()
	if tracker.combo_count != 1:
		return "first kill should start a combo"
	tracker.record_kill()
	if tracker.combo_count != 2:
		return "second rapid kill should raise combo to 2"
	if int(tracker.get_medal_summary()["double_tap"]) != 1:
		return "DOUBLE TAP should award on the second rapid kill"
	tracker.record_kill()
	if int(tracker.get_medal_summary()["triple_spook"]) != 1:
		return "TRIPLE SPOOK should award on the third rapid kill"
	tracker.record_kill()
	tracker.record_kill()
	if tracker.combo_count != 5:
		return "five rapid kills should read combo 5"
	if int(tracker.get_medal_summary()["crypt_sweep"]) != 1:
		return "CRYPT SWEEP should award on the fifth rapid kill"
	tracker.record_kill()
	if int(tracker.get_medal_summary()["crypt_sweep"]) != 1:
		return "CRYPT SWEEP should award once per combo chain"
	return ""


func _check_window() -> String:
	var tracker: KillstreakTracker = TrackerScript.new()
	tracker.combo_window = 3.0
	tracker.record_kill()
	tracker.record_kill()
	tracker.tick(1.5)
	if tracker.combo_count != 2:
		return "combo should survive inside the 3s window"
	if tracker.combo_time_ratio() >= 0.6:
		return "combo timer should have decayed after 1.5s"
	tracker.tick(1.6)
	if tracker.combo_count != 0:
		return "combo should expire after the window"
	tracker.record_kill()
	if tracker.combo_count != 1:
		return "a kill after expiry should start a fresh combo"
	tracker.combo_window = 0.4
	tracker.record_kill()
	tracker.tick(0.5)
	if tracker.combo_count != 0:
		return "configurable combo window was ignored"
	return ""


func _check_streak() -> String:
	var tracker: KillstreakTracker = TrackerScript.new()
	for _i in 10:
		tracker.record_kill()
		tracker.tick(0.2)
	if tracker.streak_count != 10:
		return "ten kills without a hit should read streak 10"
	if int(tracker.get_medal_summary()["bone_collector"]) != 1:
		return "BONE COLLECTOR should award at streak 10"
	for _i in 15:
		tracker.record_kill()
		tracker.tick(0.2)
	if int(tracker.get_medal_summary()["graveyard_shift"]) != 1:
		return "GRAVEYARD SHIFT should award at streak 25"
	for _i in 25:
		tracker.record_kill()
		tracker.tick(0.2)
	if tracker.streak_count != 50:
		return "fifty clean kills should read streak 50"
	if int(tracker.get_medal_summary()["undead_legend"]) != 1:
		return "UNDEAD LEGEND should award at streak 50"
	tracker.record_hit()
	if tracker.streak_count != 0:
		return "taking damage should break the streak"
	tracker.record_kill()
	if tracker.streak_count != 1:
		return "kills after a hit should start a new streak"
	return ""


func _check_specials() -> String:
	var tracker: KillstreakTracker = TrackerScript.new()
	tracker.record_kill(true, 1.0)
	if int(tracker.get_medal_summary()["boss_buster"]) != 1:
		return "boss kill should award BOSS BUSTER"
	tracker.record_kill(false, 0.19)
	if int(tracker.get_medal_summary()["close_shave"]) != 1:
		return "kill under 20% HP should award CLOSE SHAVE"
	tracker.record_kill(false, 0.20)
	if int(tracker.get_medal_summary()["close_shave"]) != 1:
		return "exactly 20% HP should not award CLOSE SHAVE"
	tracker.record_kill(true, 0.10)
	if int(tracker.get_medal_summary()["boss_buster"]) != 2:
		return "each boss kill should award BOSS BUSTER"
	if int(tracker.get_medal_summary()["close_shave"]) != 2:
		return "a low-HP boss kill should also award CLOSE SHAVE"
	return ""


func _check_multiplier() -> String:
	var tracker: KillstreakTracker = TrackerScript.new()
	if absf(tracker.get_multiplier() - 1.0) > 0.001:
		return "fresh run should start at 1.0x"
	tracker.record_kill()
	tracker.record_kill()
	if tracker.get_multiplier() < 1.5:
		return "double kill should raise the multiplier"
	for _i in 6:
		tracker.record_kill()
	if tracker.get_multiplier() < 3.0:
		return "a five-plus combo should reach at least 3.0x"
	for _i in 50:
		tracker.record_kill()
		tracker.tick(0.05)
	if absf(tracker.get_multiplier() - 4.0) > 0.001:
		return "legend streak should cap at 4.0x, got %.2f" % tracker.get_multiplier()
	if tracker.get_multiplier() > 4.0:
		return "multiplier must never exceed 4.0x"
	return ""


func _check_signals() -> String:
	var tracker: KillstreakTracker = TrackerScript.new()
	var medals: Array[String] = []
	var combos: Array[int] = []
	var broken: Array[int] = []
	tracker.medal_earned.connect(func(medal_id: String, title: String, color: Color) -> void:
		medals.append("%s|%s" % [medal_id, title])
		if color.a <= 0.0:
			medals.append("bad-color")
	)
	tracker.combo_changed.connect(func(count: int, multiplier: float, time_ratio: float) -> void:
		combos.append(count)
		if multiplier < 1.0 or multiplier > 4.0:
			combos.append(-1)
		if time_ratio < 0.0 or time_ratio > 1.0:
			combos.append(-2)
	)
	tracker.streak_broken.connect(func(final_streak: int) -> void:
		broken.append(final_streak)
	)
	tracker.record_kill()
	tracker.record_kill()
	tracker.record_hit()
	if medals.is_empty() or not str(medals[0]).begins_with("double_tap|DOUBLE TAP!"):
		return "medal_earned should fire for DOUBLE TAP"
	if combos.is_empty() or combos.back() < 0:
		return "combo_changed payload was out of range"
	if broken != [2]:
		return "streak_broken should report the snapped streak, got %s" % str(broken)
	return ""


func _check_summary() -> String:
	var tracker: KillstreakTracker = TrackerScript.new()
	tracker.record_kill()
	tracker.record_kill()
	tracker.record_kill(true, 0.1)
	var summary := tracker.get_medal_summary()
	if int(summary.get("double_tap", 0)) != 1:
		return "summary missed DOUBLE TAP"
	if int(summary.get("triple_spook", 0)) != 1:
		return "summary missed TRIPLE SPOOK"
	if int(summary.get("boss_buster", 0)) != 1:
		return "summary missed BOSS BUSTER"
	if int(summary.get("close_shave", 0)) != 1:
		return "summary missed CLOSE SHAVE"
	if int(summary.get("total", 0)) < 4:
		return "summary total should count every medal"
	tracker.reset_run()
	if int(tracker.get_medal_summary().get("total", -1)) != 0:
		return "reset_run should clear medal counts"
	return ""


func _check_ink() -> String:
	if InkScript.INK.a <= 0.0:
		return "AnnouncerInk is missing the ink color"
	var pts: PackedVector2Array = InkScript.star_points(Vector2.ZERO, 20.0, 8.0, 8)
	if pts.size() != 16:
		return "starburst should emit two points per spike"
	if InkScript.medal_color("crypt_sweep") != InkScript.PUMPKIN:
		return "CRYPT SWEEP should use the pumpkin accent"
	return ""


func _check_fanfare() -> String:
	var fanfare: AnnouncerFanfare = FanfareScript.new()
	var pcm: PackedFloat32Array = fanfare.preview_pcm("crypt_sweep", 1024)
	fanfare.free()
	if pcm.size() != 1024:
		return "fanfare preview should return the requested PCM length"
	var energy := 0.0
	for sample in pcm:
		energy += absf(sample)
	if energy <= 1.0:
		return "fanfare PCM was silent"
	return ""


func _check_overlay() -> String:
	root.size = Vector2i(1280, 720)
	var overlay := OverlayScene.instantiate() as KillstreakOverlay
	if overlay == null:
		return "overlay scene did not instantiate"
	root.add_child(overlay)
	await process_frame
	if overlay.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		overlay.queue_free()
		return "overlay must stay non-blocking"
	var tracker: KillstreakTracker = TrackerScript.new()
	overlay.bind_tracker(tracker)
	overlay.set_reduced_motion(true)
	if not overlay.reduced_motion:
		overlay.queue_free()
		return "reduced-motion toggle did not stick"
	tracker.record_kill()
	tracker.record_kill()
	await process_frame
	await process_frame
	if overlay.current_title() != "DOUBLE TAP!":
		overlay.queue_free()
		return "overlay should pop DOUBLE TAP, got %s" % overlay.current_title()
	if overlay.combo_meter_ratio() <= 0.0:
		overlay.queue_free()
		return "combo meter should show remaining window"
	overlay.present_medal("crypt_sweep")
	if overlay.queued_count() < 2:
		overlay.queue_free()
		return "medal queue should hold the follow-up badge"
	overlay.show_gallery()
	if not overlay.is_gallery_visible():
		overlay.queue_free()
		return "gallery mode did not open"
	overlay.hide_gallery()
	overlay.clear_queue()
	if overlay.queued_count() != 0:
		overlay.queue_free()
		return "clear_queue should empty the medal stack"
	overlay.queue_free()
	await process_frame
	return ""


func _check_preview() -> String:
	root.size = Vector2i(1280, 720)
	var preview := PreviewScene.instantiate() as Control
	if preview == null:
		return "preview scene did not instantiate"
	root.add_child(preview)
	await process_frame
	await process_frame
	if preview.tracker == null or preview.overlay == null:
		preview.queue_free()
		return "preview should host a tracker and overlay"
	preview.trigger_medal_hotkey(3)
	await process_frame
	await process_frame
	if int(preview.tracker.get_medal_summary()["crypt_sweep"]) != 1:
		preview.queue_free()
		return "hotkey 3 should award CRYPT SWEEP"
	preview.rapid_kill()
	preview.rapid_kill()
	if preview.tracker.combo_count < 2:
		preview.queue_free()
		return "Space/rapid kill should raise the combo"
	preview.take_hit()
	if preview.tracker.streak_count != 0:
		preview.queue_free()
		return "X/take hit should break the streak"
	preview.toggle_reduced_motion()
	if not preview.overlay.reduced_motion:
		preview.queue_free()
		return "R should enable reduced motion"
	preview.queue_free()
	await process_frame
	return ""
