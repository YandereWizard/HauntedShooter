extends SceneTree

## Comic-cover title screen: button routing, keyboard navigation,
## lightning animation state, and credits strip toggle.
##   godot --headless --path . -s res://tests/comic_title_screen_test.gd

const TitleScene := preload("res://scenes/comic_title_screen/comic_title_screen.tscn")
const CreditsScene := preload("res://scenes/comic_title_screen/comic_credits_strip.tscn")
const CoverScript := preload("res://scripts/comic_title_screen/comic_cover_art.gd")
const ButtonScript := preload("res://scripts/comic_title_screen/comic_panel_button.gd")
const Ink := preload("res://scripts/comic_title_screen/comic_title_ink.gd")

const REQUIRED: Array[String] = [
	"PLAY",
	"DAILY CHALLENGE",
	"BOSS RUSH",
	"WEAPON FOUNDRY",
	"MONSTER CODEX",
	"PHOTO MODE",
	"CREDITS",
]


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var checks := [
		["scripts compile", _check_scripts()],
		["cover chrome", await _check_cover_chrome()],
		["button routing", await _check_button_routing()],
		["keyboard navigation", await _check_keyboard()],
		["lightning state", _check_lightning()],
		["credits toggle", await _check_credits()],
		["hover pop", await _check_hover()],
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
	print("COMIC TITLE SCREEN PASS")
	quit(0)


func _check_scripts() -> String:
	var paths := [
		"res://scripts/comic_title_screen/comic_title_ink.gd",
		"res://scripts/comic_title_screen/comic_cover_art.gd",
		"res://scripts/comic_title_screen/comic_panel_button.gd",
		"res://scripts/comic_title_screen/comic_credits_strip.gd",
		"res://scripts/comic_title_screen/comic_title_screen.gd",
		"res://scripts/comic_title_screen/comic_title_qa_capture.gd",
		"res://scenes/comic_title_screen/comic_title_screen.tscn",
		"res://scenes/comic_title_screen/comic_credits_strip.tscn",
		"res://scenes/comic_title_screen/comic_title_qa_capture.tscn",
	]
	for path in paths:
		if not ResourceLoader.exists(path):
			return "missing %s" % path
		if load(path) == null:
			return "could not load %s" % path
	var script: GDScript = load("res://scripts/comic_title_screen/comic_title_screen.gd")
	if script == null or not script.can_instantiate():
		return "ComicTitleScreen did not compile"
	if Ink.MODES.size() != 7:
		return "expected 7 mode buttons"
	if Ink.HUNTERS.size() != 4:
		return "expected 4 hunter silhouettes"
	return ""


func _spawn() -> ComicTitleScreen:
	root.size = Vector2i(1920, 1080)
	var screen := TitleScene.instantiate() as ComicTitleScreen
	root.add_child(screen)
	return screen


func _check_cover_chrome() -> String:
	var screen := _spawn()
	await process_frame
	await process_frame
	if screen.cover == null:
		screen.queue_free()
		return "cover art is missing"
	var title := screen.find_child("CoverTitle", true, false) as Label
	if title == null or title.text.find("HAUNTED SHOOTER") < 0 or title.text.find("ISSUE #1") < 0:
		screen.queue_free()
		return "cover title HAUNTED SHOOTER — ISSUE #1 is missing"
	var price := screen.find_child("PriceLabel", true, false) as Label
	if price == null or price.text != "$0.75 · ISSUE #1 · OCT":
		screen.queue_free()
		return "price corner box copy is missing"
	for caption in REQUIRED:
		var button := screen.button_for(caption)
		if button == null:
			screen.queue_free()
			return "%s button is missing" % caption
		var rect := button.get_global_rect()
		if rect.size.x < 20.0 or rect.size.y < 20.0:
			screen.queue_free()
			return "%s has no clickable size" % caption
	screen.queue_free()
	await process_frame
	return ""


func _check_button_routing() -> String:
	var screen := _spawn()
	await process_frame
	var seen: Array[String] = []
	screen.mode_requested.connect(func(mode: String) -> void:
		seen.append(mode)
	)
	for row in Ink.MODES:
		var caption := str(row["caption"])
		var mode_id := str(row["id"])
		var button := screen.button_for(caption)
		if button == null:
			screen.queue_free()
			return "%s button is missing for routing" % caption
		button.pressed.emit()
		if seen.is_empty() or seen.back() != mode_id:
			screen.queue_free()
			return "%s did not route to %s" % [caption, mode_id]
		if screen.last_mode != mode_id:
			screen.queue_free()
			return "last_mode should be %s" % mode_id
		if mode_id == "credits":
			if not screen.credits_visible():
				screen.queue_free()
				return "CREDITS should open the closing strip"
			screen.close_credits()
			await process_frame
	if seen.size() != REQUIRED.size():
		screen.queue_free()
		return "expected %d routed modes, got %d" % [REQUIRED.size(), seen.size()]
	screen.queue_free()
	await process_frame
	return ""


func _check_keyboard() -> String:
	var screen := _spawn()
	await process_frame
	await process_frame
	if screen.current_caption() != "PLAY":
		screen.queue_free()
		return "keyboard focus should start on PLAY"
	if not _tap(screen, KEY_DOWN):
		screen.queue_free()
		return "DOWN should be handled"
	if screen.current_caption() != "DAILY CHALLENGE":
		screen.queue_free()
		return "DOWN should move to DAILY CHALLENGE, got %s" % screen.current_caption()
	_tap(screen, KEY_DOWN)
	if screen.current_caption() != "BOSS RUSH":
		screen.queue_free()
		return "second DOWN should land on BOSS RUSH"
	_tap(screen, KEY_UP)
	if screen.current_caption() != "DAILY CHALLENGE":
		screen.queue_free()
		return "UP should return to DAILY CHALLENGE"
	_tap(screen, KEY_TAB)
	if screen.current_caption() != "BOSS RUSH":
		screen.queue_free()
		return "TAB should advance keyboard focus"
	var seen: Array[String] = []
	screen.mode_requested.connect(func(mode: String) -> void:
		seen.append(mode)
	)
	_tap(screen, KEY_ENTER)
	if seen != ["boss_rush"]:
		screen.queue_free()
		return "ENTER should activate the focused BOSS RUSH button"
	screen.navigate(-1)
	screen.navigate(-1)
	if screen.current_caption() != "PLAY":
		screen.queue_free()
		return "navigate() should wrap keyboard focus back to PLAY"
	_tap(screen, KEY_UP)
	if screen.current_caption() != "CREDITS":
		screen.queue_free()
		return "UP from PLAY should wrap to CREDITS"
	_tap(screen, KEY_ENTER)
	if not screen.credits_visible():
		screen.queue_free()
		return "ENTER on CREDITS should open the strip"
	_tap(screen, KEY_ESCAPE)
	if screen.credits_visible():
		screen.queue_free()
		return "ESCAPE should close the credits strip"
	screen.queue_free()
	await process_frame
	return ""


func _check_lightning() -> String:
	var cover: ComicCoverArt = CoverScript.new()
	cover.auto_strike = false
	root.add_child(cover)
	var idle := cover.lightning_state()
	if float(idle.get("flash", -1.0)) != 0.0:
		cover.queue_free()
		return "lightning flash should start at 0"
	if int(idle.get("strike_count", -1)) != 0:
		cover.queue_free()
		return "strike_count should start at 0"
	cover.tick(0.25)
	var ticked := cover.lightning_state()
	if float(ticked.get("clock", 0.0)) < 0.24:
		cover.queue_free()
		return "tick() should advance the lightning clock"
	cover.cue_lightning(1.0)
	var struck := cover.lightning_state()
	if int(struck.get("strike_count", 0)) != 1:
		cover.queue_free()
		return "cue_lightning should increment strike_count"
	if float(struck.get("flash", 0.0)) < 0.9:
		cover.queue_free()
		return "cue_lightning should raise flash"
	if not bool(struck.get("bolt_visible", false)):
		cover.queue_free()
		return "a fresh strike should mark the bolt visible"
	if not cover.is_flashing():
		cover.queue_free()
		return "is_flashing should be true after a strike"
	for _i in 40:
		cover.tick(1.0 / 60.0)
	var faded := cover.lightning_state()
	if float(faded.get("flash", 1.0)) >= float(struck.get("flash", 0.0)):
		cover.queue_free()
		return "flash should decay after the strike"
	cover.auto_strike = true
	cover.next_strike = 0.01
	cover.tick(0.02)
	if int(cover.lightning_state().get("strike_count", 0)) < 2:
		cover.queue_free()
		return "auto_strike should fire when next_strike elapses"
	cover.queue_free()
	return ""


func _check_credits() -> String:
	var screen := _spawn()
	await process_frame
	if screen.credits_visible():
		screen.queue_free()
		return "credits should start closed"
	var opened := [false]
	var closed := [false]
	screen.credits_opened.connect(func() -> void:
		opened[0] = true
	)
	screen.credits_closed.connect(func() -> void:
		closed[0] = true
	)
	screen.open_credits()
	await process_frame
	if not opened[0] or not screen.credits_visible():
		screen.queue_free()
		return "open_credits should show the strip"
	if screen.credits.panel_count() != 4:
		screen.queue_free()
		return "credits strip should have 4 panels"
	var back := screen.credits.back_button()
	if back == null or back.text != "BACK":
		screen.queue_free()
		return "credits Back button is missing"
	back.pressed.emit()
	await process_frame
	if screen.credits_visible() or not closed[0]:
		screen.queue_free()
		return "Back should close the credits strip"
	screen.button_for("CREDITS").pressed.emit()
	await process_frame
	if not screen.credits_visible():
		screen.queue_free()
		return "CREDITS button should toggle the strip open"
	screen.close_credits()
	await process_frame
	if screen.credits_visible():
		screen.queue_free()
		return "close_credits should hide the strip"
	var standalone := CreditsScene.instantiate() as ComicCreditsStrip
	root.add_child(standalone)
	await process_frame
	standalone.open()
	if not standalone.is_open() or standalone.panel_count() != 4:
		standalone.queue_free()
		screen.queue_free()
		return "standalone credits scene should open 4 panels"
	standalone.close()
	standalone.queue_free()
	screen.queue_free()
	await process_frame
	return ""


func _check_hover() -> String:
	var button: ComicPanelButton = ButtonScript.new()
	root.add_child(button)
	button.setup("PLAY", Ink.GOLD, 1.0)
	await process_frame
	button.grab_focus()
	for _i in 12:
		button._process(1.0 / 60.0)
		await process_frame
	if not button.is_popped():
		button.queue_free()
		return "focused comic button should pop out"
	if absf(button.hover_tilt()) < 0.02:
		button.queue_free()
		return "focused comic button should tilt"
	if button.shadow_offset().x < 10.0:
		button.queue_free()
		return "focused comic button should throw a longer ink shadow"
	button.queue_free()
	await process_frame
	return ""


func _tap(screen: ComicTitleScreen, keycode: Key) -> bool:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = keycode
	event.physical_keycode = keycode
	return screen.handle_key(event)
