extends SceneTree

## Gamepad support, keybind remapping, and accessibility settings.
##   godot --headless --path . -s res://tests/input_accessibility_test.gd

const STORE := "user://controls_config_input_test.json"
const PanelScene := preload("res://scenes/input/controls_accessibility_panel.tscn")
const GamepadScript := preload("res://scripts/input/gamepad_controller_support.gd")
const RemapScript := preload("res://scripts/input/keybind_remap_manager.gd")
const AccessScript := preload("res://scripts/input/accessibility_settings.gd")
const StoreScript := preload("res://scripts/input/input_config_store.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	StoreScript.path = STORE
	StoreScript.erase_file()
	var checks := [
		["deadzone", _check_deadzone()],
		["twin_stick", _check_twin_stick()],
		["aim_assist", _check_aim_assist()],
		["triggers_bumpers", _check_triggers_bumpers()],
		["glyphs", _check_glyphs()],
		["rumble", _check_rumble()],
		["defaults_unique", _check_defaults_unique()],
		["remap_conflict", _check_remap_conflict()],
		["save_load", _check_save_load()],
		["reset", _check_reset()],
		["accessibility", _check_accessibility()],
		["colorblind", _check_colorblind()],
		["panel", await _check_panel()],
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
	_cleanup()
	if failed:
		quit(1)
		return
	print("INPUT ACCESSIBILITY PASS")
	quit(0)


func _cleanup() -> void:
	StoreScript.erase_file()
	StoreScript.reset_path()


func _pad() -> GamepadControllerSupport:
	var pad: GamepadControllerSupport = GamepadScript.new()
	pad.remap = RemapScript.new()
	pad.accessibility = AccessScript.new()
	pad.use_injected = true
	return pad


func _check_deadzone() -> String:
	var pad := _pad()
	pad.set_deadzone(0.22)
	if pad.apply_deadzone(Vector2(0.10, 0.0)) != Vector2.ZERO:
		return "stick inside the deadzone should rest at zero"
	if pad.apply_deadzone(Vector2(0.0, -0.21)) != Vector2.ZERO:
		return "near-deadzone vertical stick should rest at zero"
	var live := pad.apply_deadzone(Vector2(1.0, 0.0))
	if live.distance_to(Vector2.RIGHT) > 0.001:
		return "full right stick should stay full after deadzone, got %s" % live
	var mid := pad.apply_deadzone(Vector2(0.61, 0.0))
	if mid.x <= 0.0 or mid.x >= 1.0:
		return "partial stick should rescale out of the deadzone, got %s" % mid
	pad.set_deadzone(0.40)
	if pad.deadzone < 0.39 or pad.deadzone > 0.41:
		return "deadzone setter should keep 0.40"
	if pad.apply_deadzone(Vector2(0.30, 0.0)) != Vector2.ZERO:
		return "raised deadzone should swallow a 0.30 stick"
	pad.free()
	return ""


func _check_twin_stick() -> String:
	var pad := _pad()
	pad.injected_left = Vector2(0.0, -1.0)
	pad.injected_right = Vector2(1.0, 0.0)
	var move := pad.movement_vector()
	var aim := pad.aim_vector()
	if move.y >= -0.9:
		return "left stick up should move up, got %s" % move
	if aim.x <= 0.9:
		return "right stick right should aim right, got %s" % aim
	pad.injected_left = Vector2(0.05, 0.05)
	if pad.movement_vector() != Vector2.ZERO:
		return "tiny left stick should not move"
	pad.free()
	return ""


func _check_aim_assist() -> String:
	var pad := _pad()
	pad.set_aim_assist(true)
	pad.aim_assist_strength = 0.20
	pad.aim_assist_radius = 160.0
	var origin := Vector2.ZERO
	var aim := Vector2.RIGHT
	var targets: Array = [Vector2(120.0, 18.0)]
	var pulled := pad.magnetize_aim(origin, aim, targets)
	if pulled.y <= 0.01:
		return "aim assist should tug toward a nearby off-axis target, got %s" % pulled
	if pulled.x <= 0.7:
		return "aim assist should stay subtle and keep the original heading, got %s" % pulled
	pad.set_aim_assist(false)
	var raw := pad.magnetize_aim(origin, aim, targets)
	if raw.distance_to(aim) > 0.001:
		return "disabled aim assist should leave the aim untouched"
	pad.set_aim_assist(true)
	var far := pad.magnetize_aim(origin, aim, [Vector2(400.0, 10.0)])
	if far.distance_to(aim) > 0.001:
		return "targets outside the magnet radius should not pull aim"
	pad.free()
	return ""


func _check_triggers_bumpers() -> String:
	var pad := _pad()
	pad.injected_fire = false
	pad.injected_reload = false
	if pad.wants_fire():
		return "idle triggers should not fire"
	pad.injected_fire = true
	if not pad.wants_fire():
		return "injected fire trigger should fire"
	pad.injected_reload = true
	if not pad.wants_reload():
		return "injected reload trigger should reload"
	pad.accessibility.auto_fire = true
	pad.injected_fire = false
	if not pad.wants_fire():
		return "auto-fire should fire without a held trigger"
	pad.injected_weapon_cycle = 1
	if pad.cycle_weapon_delta() != 1:
		return "bumper / next-weapon cycle should step +1"
	if pad.cycle_weapon_delta() != 0:
		return "weapon cycle should consume the injected step"
	pad.injected_trap_cycle = -1
	if pad.cycle_trap_delta() != -1:
		return "trap cycle should step -1"
	pad.free()
	return ""


func _check_glyphs() -> String:
	var pad := _pad()
	pad.note_event(_key(KEY_E))
	if pad.using_gamepad():
		return "keyboard event should keep KB+M glyphs"
	if pad.glyph_for("ability") != "[E]":
		return "ability keyboard glyph should be [E], got %s" % pad.glyph_for("ability")
	if pad.glyph_for("fire") != "[LMB]":
		return "fire keyboard glyph should be [LMB], got %s" % pad.glyph_for("fire")
	pad.note_event(_joy_button(JOY_BUTTON_X))
	if not pad.using_gamepad():
		return "joypad button should switch to gamepad glyphs"
	if pad.glyph_for("ability") != "(X)":
		return "ability gamepad glyph should be (X), got %s" % pad.glyph_for("ability")
	if pad.glyph_for("fire") != "(RT)":
		return "fire gamepad glyph should be (RT), got %s" % pad.glyph_for("fire")
	pad.note_event(_joy_button(JOY_BUTTON_A))
	if pad.glyph_for("ability") != "(X)":
		return "gamepad glyphs should stay on after another pad button"
	var mouse := InputEventMouseButton.new()
	mouse.pressed = true
	mouse.button_index = MOUSE_BUTTON_LEFT
	pad.note_event(mouse)
	if pad.using_gamepad():
		return "mouse click should switch glyphs back to KB+M"
	if pad.glyph_for("ability") != "[E]":
		return "glyphs should return to [E] after mouse, got %s" % pad.glyph_for("ability")
	pad.free()
	return ""


func _check_rumble() -> String:
	var pad := _pad()
	pad.trigger_rumble(0.25, 0.80, 0.35)
	if absf(float(pad.last_rumble.get("weak", -1.0)) - 0.25) > 0.001:
		return "rumble should record weak magnitude"
	if absf(float(pad.last_rumble.get("strong", -1.0)) - 0.80) > 0.001:
		return "rumble should record strong magnitude"
	if absf(float(pad.last_rumble.get("duration", -1.0)) - 0.35) > 0.001:
		return "rumble should record duration"
	pad.trigger_rumble(4.0, -2.0, -1.0)
	if float(pad.last_rumble.get("weak", 0.0)) != 1.0:
		return "rumble weak should clamp to 1"
	if float(pad.last_rumble.get("strong", 1.0)) != 0.0:
		return "rumble strong should clamp to 0"
	if float(pad.last_rumble.get("duration", 1.0)) != 0.0:
		return "rumble duration should clamp to 0"
	pad.free()
	return ""


func _check_defaults_unique() -> String:
	var remap: KeybindRemapManager = RemapScript.new()
	for action in KeybindRemapManager.ACTIONS:
		for device in [KeybindRemapManager.DEVICE_KEYBOARD, KeybindRemapManager.DEVICE_GAMEPAD]:
			var bind := remap.binding(action, device)
			if bind.is_empty():
				return "%s missing a %s default" % [action, device]
			var other := remap.detect_conflict(action, device, bind)
			if other != "":
				return "default %s %s conflicts with %s" % [action, device, other]
	if remap.keyboard_glyph("ability") != "[E]":
		return "default ability key should be E"
	if remap.gamepad_glyph("ability") != "(X)":
		return "default ability pad should be X"
	if remap.gamepad_glyph("fire") != "(RT)":
		return "default fire pad should be RT"
	if remap.gamepad_glyph("reload") != "(LT)":
		return "default reload pad should be LT"
	if remap.gamepad_glyph("cycle_weapon_next") != "(RB)":
		return "default next weapon should be RB"
	if remap.gamepad_glyph("cycle_weapon_prev") != "(LB)":
		return "default prev weapon should be LB"
	return ""


func _check_remap_conflict() -> String:
	var remap: KeybindRemapManager = RemapScript.new()
	var stolen := remap.rebind("reload", KeybindRemapManager.DEVICE_KEYBOARD, {"kind": "key", "code": KEY_E})
	if bool(stolen.get("ok", true)):
		return "rebinding reload onto E should conflict with ability"
	if str(stolen.get("conflict_with", "")) != "ability":
		return "conflict should name ability, got %s" % stolen
	if remap.keyboard_glyph("reload") != "[R]":
		return "rejected conflict should leave reload on R"
	var swapped := remap.rebind("reload", KeybindRemapManager.DEVICE_KEYBOARD, {"kind": "key", "code": KEY_E}, true)
	if not bool(swapped.get("ok", false)):
		return "allow_swap should accept the conflicting bind"
	if remap.keyboard_glyph("reload") != "[E]":
		return "swap should move E onto reload"
	if remap.keyboard_glyph("ability") != "[R]":
		return "swap should give ability the old reload key"
	return ""


func _check_save_load() -> String:
	StoreScript.erase_file()
	var remap: KeybindRemapManager = RemapScript.new()
	var access: AccessibilitySettings = AccessScript.new()
	var pad := _pad()
	var changed := remap.rebind("ability", KeybindRemapManager.DEVICE_KEYBOARD, {"kind": "key", "code": KEY_Q})
	if not bool(changed.get("ok", false)):
		return "ability remap to Q should succeed"
	if not remap.save():
		return "remap save failed"
	access.set_screen_shake_intensity(40.0)
	access.set_reduced_flash(true)
	access.set_auto_fire(true)
	access.set_colorblind_preset("TRITANOPIA")
	if not access.save():
		return "accessibility save failed"
	pad.set_deadzone(0.33)
	pad.set_aim_assist(false)
	if not pad.save_gamepad_section():
		return "gamepad save failed"
	if not FileAccess.file_exists(STORE):
		return "controls_config json was not written"
	var file := FileAccess.open(STORE, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return "saved controls file is not JSON object"
	var loaded_remap: KeybindRemapManager = RemapScript.new()
	if not loaded_remap.load_from_disk():
		return "remap load_from_disk returned false"
	if loaded_remap.keyboard_glyph("ability") != "[Q]":
		return "loaded ability should be [Q], got %s" % loaded_remap.keyboard_glyph("ability")
	var loaded_access: AccessibilitySettings = AccessScript.new()
	if not loaded_access.load_from_disk():
		return "accessibility load_from_disk returned false"
	if absf(loaded_access.screen_shake_intensity - 40.0) > 0.01:
		return "loaded shake intensity should be 40"
	if not loaded_access.reduced_flash or not loaded_access.auto_fire:
		return "loaded accessibility toggles did not stick"
	if loaded_access.colorblind_preset != "TRITANOPIA":
		return "loaded colorblind preset should be TRITANOPIA"
	var stored_pad := StoreScript.section("gamepad")
	if absf(float(stored_pad.get("deadzone", 0.0)) - 0.33) > 0.001:
		return "saved deadzone should be 0.33"
	if bool(stored_pad.get("aim_assist", true)):
		return "saved aim assist should be off"
	pad.free()
	return ""


func _check_reset() -> String:
	var remap: KeybindRemapManager = RemapScript.new()
	remap.rebind("fire", KeybindRemapManager.DEVICE_KEYBOARD, {"kind": "key", "code": KEY_C})
	remap.reset_to_defaults()
	if remap.keyboard_glyph("fire") != "[LMB]":
		return "reset should restore fire to LMB"
	if remap.keyboard_glyph("ability") != "[E]":
		return "reset should restore ability to E"
	var access: AccessibilitySettings = AccessScript.new()
	access.set_screen_shake_intensity(10.0)
	access.set_colorblind_preset("HIGH_CONTRAST")
	access.reset_to_defaults()
	if access.screen_shake_intensity != 100.0 or access.colorblind_preset != "DEFAULT":
		return "accessibility reset should restore defaults"
	if access.reduced_flash or access.auto_fire:
		return "accessibility reset should clear toggles"
	return ""


func _check_accessibility() -> String:
	var access: AccessibilitySettings = AccessScript.new()
	access.set_screen_shake_intensity(150.0)
	if access.screen_shake_intensity != 100.0:
		return "shake intensity should clamp to 100"
	access.set_screen_shake_intensity(-8.0)
	if access.screen_shake_intensity != 0.0 or access.shake_scale() != 0.0:
		return "shake intensity should clamp to 0"
	access.set_screen_shake_intensity(50.0)
	if absf(access.shake_scale() - 0.5) > 0.001:
		return "50% shake should scale to 0.5"
	access.set_reduced_flash(true)
	if access.lightning_enabled():
		return "reduced flash should disable lightning"
	if access.flash_scale() >= 1.0:
		return "reduced flash should lower flash scale"
	access.set_auto_fire(true)
	if not access.auto_fire:
		return "auto-fire toggle did not stick"
	access.set_colorblind_preset("not-a-preset")
	if access.colorblind_preset != "DEFAULT":
		return "unknown preset should fall back to DEFAULT"
	return ""


func _check_colorblind() -> String:
	var access: AccessibilitySettings = AccessScript.new()
	var seen := {}
	for preset in AccessibilitySettings.PRESET_NAMES:
		access.set_colorblind_preset(preset)
		if access.colorblind_preset != preset:
			return "preset %s did not apply" % preset
		var color := access.enemy_highlight("regular")
		var key := "%s-%s-%s" % [snappedf(color.r, 0.01), snappedf(color.g, 0.01), snappedf(color.b, 0.01)]
		if seen.has(key) and preset != "DEFAULT":
			return "preset %s reused another preset's regular highlight" % preset
		seen[key] = preset
		if access.enemy_highlight("boss") == Color():
			return "preset %s missing a boss highlight" % preset
	access.set_colorblind_preset("HIGH_CONTRAST")
	var high := access.enemy_highlight("regular")
	if high.r < 0.95 or high.g < 0.95 or high.b < 0.95:
		return "HIGH_CONTRAST regular highlight should be near white"
	return ""


func _check_panel() -> String:
	StoreScript.erase_file()
	root.size = Vector2i(1280, 720)
	var packed := PanelScene
	if packed == null:
		return "controls panel scene did not load"
	var panel = packed.instantiate()
	root.add_child(panel)
	await process_frame
	await process_frame
	if panel.get_node_or_null("ComicPanel") == null:
		panel.queue_free()
		return "comic panel root is missing"
	var reset := panel.find_child("ResetDefaults", true, false) as Button
	if reset == null or reset.text.find("Reset") < 0:
		panel.queue_free()
		return "one-click reset button is missing"
	var ability := panel.find_child("BindKb_ability", true, false) as Button
	if ability == null or ability.text != "[E]":
		panel.queue_free()
		return "ability keyboard chip should read [E]"
	var pad_ability := panel.find_child("BindPad_ability", true, false) as Button
	if pad_ability == null or pad_ability.text != "(X)":
		panel.queue_free()
		return "ability gamepad chip should read (X)"
	var glyph := panel.find_child("GlyphAbility", true, false) as Label
	if glyph == null or glyph.text.find("[E]") < 0:
		panel.queue_free()
		return "prompt strip should show Ability [E]"
	if panel.has_method("preview_gamepad_glyphs"):
		panel.call("preview_gamepad_glyphs", true)
		await process_frame
		if glyph.text.find("(X)") < 0:
			panel.queue_free()
			return "prompt strip should swap to Ability (X) for gamepad"
		panel.call("preview_gamepad_glyphs", false)
	var high := panel.find_child("Preset_HIGH_CONTRAST", true, false) as Button
	if high == null:
		panel.queue_free()
		return "HIGH_CONTRAST preset button is missing"
	for preset in ["DEFAULT", "DEUTERANOPIA", "PROTANOPIA", "TRITANOPIA", "HIGH_CONTRAST"]:
		if panel.find_child("Preset_%s" % preset, true, false) == null:
			panel.queue_free()
			return "missing colorblind preset %s" % preset
	if panel.has_method("begin_remap"):
		panel.call("begin_remap", "reload", "keyboard")
		var conflict_event := _key(KEY_E)
		var result: Dictionary = panel.call("apply_listen_event", conflict_event)
		if bool(result.get("ok", true)):
			panel.queue_free()
			return "panel remap onto E should report a conflict"
	if panel.has_method("reset_all"):
		panel.call("reset_all")
		await process_frame
		ability = panel.find_child("BindKb_ability", true, false) as Button
		if ability == null or ability.text != "[E]":
			panel.queue_free()
			return "reset should restore the ability chip to [E]"
	panel.queue_free()
	await process_frame
	return ""


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.physical_keycode = code
	return event


func _joy_button(code: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.pressed = true
	event.button_index = code
	event.device = 0
	return event
