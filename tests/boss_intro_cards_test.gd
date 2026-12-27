extends SceneTree

## Boss intro splash cards and wave milestone banners.
##   godot --headless --path . -s res://tests/boss_intro_cards_test.gd

const OverlayScript := preload("res://scripts/cinematics/boss_intro_card_overlay.gd")
const BannerScript := preload("res://scripts/cinematics/wave_milestone_banner.gd")
const PREVIEW := "res://scenes/cinematics/boss_intro_preview.tscn"


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	root.size = Vector2i(1920, 1080)
	var checks := [
		["catalog", _check_catalog()],
		["generic", _check_generic()],
		["overlay", await _check_overlay()],
		["skip", await _check_skip()],
		["reduced", await _check_reduced_motion()],
		["slowmo", await _check_slow_mo()],
		["nonblocking", await _check_nonblocking()],
		["waves", _check_wave_catalog()],
		["banner", await _check_banner()],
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
	print("BOSS INTRO CARDS PASS")
	quit(0)


func _check_catalog() -> String:
	var bishop := BossIntroCatalog.card_for("choirless_bishop")
	var rind := BossIntroCatalog.card_for("rindwalker")
	if str(bishop.get("title", "")) != "THE CHOIRLESS BISHOP":
		return "bishop title was %s" % str(bishop.get("title", ""))
	if str(rind.get("title", "")) != "THE RINDWALKER":
		return "rindwalker title was %s" % str(rind.get("title", ""))
	if str(bishop.get("tagline", "")) == "" or str(rind.get("tagline", "")) == "":
		return "featured cards need taglines"
	if str(bishop.get("tagline", "")) == str(rind.get("tagline", "")):
		return "bishop and rindwalker taglines should differ"
	if str(bishop.get("badge", "")) == str(rind.get("badge", "")):
		return "comic threat badges should be distinct"
	if str(bishop.get("threat", "")) != "BOSS":
		return "bishop threat badge missing"
	if str(rind.get("badge", "")) != "LIT BURST":
		return "rindwalker comic badge was %s" % str(rind.get("badge", ""))
	if Color(bishop.get("fill")) == Color(rind.get("fill")):
		return "featured cards should use distinct palettes"
	if BossIntroCatalog.portrait_path("choirless_bishop") == "":
		return "bishop portrait path missing"
	if BossIntroCatalog.portrait_path("rindwalker") == "":
		return "rindwalker portrait path missing"
	return ""


func _check_generic() -> String:
	var generic := BossIntroCatalog.card_for("generic")
	if str(generic.get("title", "")) != "HAUNTED BOSS":
		return "generic title was %s" % str(generic.get("title", ""))
	if str(generic.get("tagline", "")) == "":
		return "generic template needs a tagline"
	var custom := BossIntroCatalog.card_for("generic", {"tagline": "The porch light just died.", "badge": "CUSTOM"})
	if str(custom.get("tagline", "")) != "The porch light just died.":
		return "custom tagline did not apply"
	if str(custom.get("badge", "")) != "CUSTOM":
		return "custom badge did not apply"
	var colossus := BossIntroCatalog.card_for("grave_colossus")
	if str(colossus.get("title", "")) != "GRAVE COLOSSUS":
		return "colossus should ride the haunted-boss template, got %s" % str(colossus.get("title", ""))
	if str(colossus.get("kicker", "")) == "":
		return "colossus card lost the template kicker"
	var unknown := BossIntroCatalog.card_for("attic_wraith")
	if str(unknown.get("title", "")) != "ATTIC WRAITH":
		return "unknown boss should title-case onto the generic template"
	return ""


func _check_overlay() -> String:
	var overlay: BossIntroCardOverlay = OverlayScript.new()
	root.add_child(overlay)
	await process_frame
	overlay.size = Vector2(1920, 1080)
	overlay.show_boss("choirless_bishop")
	if not overlay.is_showing():
		overlay.queue_free()
		return "bishop card did not show"
	if str(overlay.current_card().get("title", "")) != "THE CHOIRLESS BISHOP":
		overlay.queue_free()
		return "overlay did not bind the bishop card"
	if overlay.slash_progress() > 0.05:
		overlay.queue_free()
		return "slash-in should start closed"
	overlay.advance(0.30)
	if overlay.slash_progress() < 0.99:
		overlay.queue_free()
		return "halftone slash-in did not finish"
	overlay.advance(1.30)
	if overlay.is_showing():
		overlay.queue_free()
		return "card should dismiss after 1.5s"
	if absf(BossIntroCardOverlay.DURATION - 1.5) > 0.001:
		overlay.queue_free()
		return "duration drifted from 1.5s"
	overlay.queue_free()
	return ""


func _check_skip() -> String:
	var overlay: BossIntroCardOverlay = OverlayScript.new()
	root.add_child(overlay)
	await process_frame
	var finished := {"hit": false, "skipped": false}
	overlay.intro_finished.connect(func(_id: String, skipped: bool) -> void:
		finished["hit"] = true
		finished["skipped"] = skipped
	)
	overlay.show_boss("rindwalker")
	overlay.advance(0.20)
	overlay.skip()
	if overlay.is_showing():
		overlay.queue_free()
		return "skip did not dismiss the rindwalker card"
	if not bool(finished["hit"]) or not bool(finished["skipped"]):
		overlay.queue_free()
		return "skip did not emit intro_finished"
	overlay.queue_free()
	return ""


func _check_reduced_motion() -> String:
	var overlay: BossIntroCardOverlay = OverlayScript.new()
	root.add_child(overlay)
	await process_frame
	overlay.reduced_motion = true
	overlay.show_boss("choirless_bishop")
	if overlay.slash_progress() < 0.99:
		overlay.queue_free()
		return "reduced motion should skip the slash-in"
	overlay.advance(0.40)
	if not overlay.is_showing():
		overlay.queue_free()
		return "reduced motion still holds the 1.5s card"
	overlay.advance(1.20)
	if overlay.is_showing():
		overlay.queue_free()
		return "reduced motion card did not finish"
	overlay.queue_free()
	return ""


func _check_slow_mo() -> String:
	var overlay: BossIntroCardOverlay = OverlayScript.new()
	root.add_child(overlay)
	await process_frame
	var scales: Array[float] = []
	overlay.slow_mo_hook.connect(func(scale: float) -> void:
		scales.append(scale)
	)
	overlay.dramatic_slow_mo = true
	overlay.show_boss("grave_colossus")
	overlay.advance(1.60)
	if scales.size() < 2:
		overlay.queue_free()
		return "slow-mo hook did not fire start and restore"
	if absf(scales[0] - BossIntroCardOverlay.SLOW_MO_SCALE) > 0.001:
		overlay.queue_free()
		return "slow-mo start scale was %s" % str(scales[0])
	if absf(scales[scales.size() - 1] - 1.0) > 0.001:
		overlay.queue_free()
		return "slow-mo did not restore 1.0"
	overlay.queue_free()
	return ""


func _check_nonblocking() -> String:
	paused = false
	var overlay: BossIntroCardOverlay = OverlayScript.new()
	root.add_child(overlay)
	await process_frame
	overlay.show_boss("choirless_bishop")
	overlay.advance(0.25)
	if paused:
		overlay.queue_free()
		return "boss intro paused the tree"
	if overlay.process_mode != Node.PROCESS_MODE_ALWAYS:
		overlay.queue_free()
		return "overlay should keep ticking if the host pauses later"
	overlay.queue_free()
	return ""


func _check_wave_catalog() -> String:
	var wave1 := WaveMilestoneCatalog.milestone_for(1)
	var wave5 := WaveMilestoneCatalog.milestone_for(5)
	var finale := WaveMilestoneCatalog.milestone_for(30)
	var moon := WaveMilestoneCatalog.milestone_for(1, true)
	if str(wave1.get("title", "")) != "WAVE 1 — LOCK & LOAD!":
		return "wave 1 banner was %s" % str(wave1.get("title", ""))
	if str(wave5.get("title", "")) != "WAVE 5 — HALFWAY TO DAWN!":
		return "wave 5 banner was %s" % str(wave5.get("title", ""))
	if str(moon.get("title", "")) != "BLOOD MOON RISING!":
		return "blood moon banner was %s" % str(moon.get("title", ""))
	if str(finale.get("title", "")) != "FINAL WAVE — HOLD THE PORCH!":
		return "final wave banner was %s" % str(finale.get("title", ""))
	if not WaveMilestoneCatalog.milestone_for(2).is_empty():
		return "wave 2 should not raise a milestone banner"
	if str(WaveMilestoneCatalog.milestone_for(30, true).get("title", "")) != "FINAL WAVE — HOLD THE PORCH!":
		return "blood moon on the finale should keep the final-wave banner"
	return ""


func _check_banner() -> String:
	var banner: WaveMilestoneBanner = BannerScript.new()
	root.add_child(banner)
	await process_frame
	banner.size = Vector2(1920, 168)
	if not banner.show_for_wave(1):
		banner.queue_free()
		return "wave 1 banner did not show"
	if str(banner.current_card().get("title", "")) != "WAVE 1 — LOCK & LOAD!":
		banner.queue_free()
		return "wave 1 banner bound the wrong copy"
	banner.advance(0.40)
	if not banner.is_showing():
		banner.queue_free()
		return "banner dismissed too early"
	banner.skip()
	if banner.is_showing():
		banner.queue_free()
		return "banner skip failed"
	banner.reduced_motion = true
	banner.show_milestone("blood_moon")
	banner.advance(0.10)
	if not banner.is_showing():
		banner.queue_free()
		return "reduced-motion banner should still show"
	banner.advance(2.20)
	if banner.is_showing():
		banner.queue_free()
		return "banner should finish after its duration"
	if banner.show_for_wave(3):
		banner.queue_free()
		return "wave 3 should stay quiet"
	banner.queue_free()
	return ""


func _check_preview() -> String:
	var packed := load(PREVIEW) as PackedScene
	if packed == null:
		return "preview scene did not load"
	var preview = packed.instantiate()
	root.add_child(preview)
	await process_frame
	await process_frame
	if preview.get("overlay") == null:
		preview.queue_free()
		return "preview is missing BossIntroCardOverlay"
	if preview.get("banner") == null:
		preview.queue_free()
		return "preview is missing WaveMilestoneBanner"
	preview.call("_play_boss", "choirless_bishop")
	var overlay: BossIntroCardOverlay = preview.get("overlay")
	if overlay == null or not overlay.is_showing():
		preview.queue_free()
		return "preview did not play the bishop card"
	preview.queue_free()
	return ""
