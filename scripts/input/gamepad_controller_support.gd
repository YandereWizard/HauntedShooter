extends Node
class_name GamepadControllerSupport

## Twin-stick move/aim, trigger fire/reload, bumper cycling, glyph switching,
## and rumble. Other screens can read this node without rewriting combat scripts.

signal device_changed(kind: String)
signal rumble_requested(weak: float, strong: float, duration: float)

enum DeviceKind { KEYBOARD_MOUSE, GAMEPAD }

const KIND_KEYBOARD := "keyboard_mouse"
const KIND_GAMEPAD := "gamepad"

var deadzone := 0.22
var aim_assist_enabled := true
var aim_assist_strength := 0.16
var aim_assist_radius := 160.0
var aim_assist_cone := 0.58
var device_id := 0
var device_kind: DeviceKind = DeviceKind.KEYBOARD_MOUSE
var remap: KeybindRemapManager
var accessibility: AccessibilitySettings

var use_injected := false
var injected_left := Vector2.ZERO
var injected_right := Vector2.ZERO
var injected_fire := false
var injected_reload := false
var injected_weapon_cycle := 0
var injected_trap_cycle := 0

var last_rumble := {"weak": 0.0, "strong": 0.0, "duration": 0.0, "device": 0}
var last_move := Vector2.ZERO
var last_aim := Vector2.ZERO


func _ready() -> void:
	if remap == null:
		remap = KeybindRemapManager.new()
		remap.load_from_disk()
		remap.apply_to_input_map()
	if accessibility == null:
		accessibility = AccessibilitySettings.new()
		accessibility.load_from_disk()
	_load_gamepad_section()
	set_process(true)
	set_process_unhandled_input(true)


func _load_gamepad_section() -> void:
	var stored := InputConfigStore.section("gamepad")
	if stored.is_empty():
		return
	deadzone = clampf(float(stored.get("deadzone", deadzone)), 0.05, 0.6)
	aim_assist_enabled = bool(stored.get("aim_assist", aim_assist_enabled))
	aim_assist_strength = clampf(float(stored.get("aim_assist_strength", aim_assist_strength)), 0.0, 0.45)


func save_gamepad_section() -> bool:
	return InputConfigStore.merge_section("gamepad", {
		"deadzone": deadzone,
		"aim_assist": aim_assist_enabled,
		"aim_assist_strength": aim_assist_strength,
	})


func set_deadzone(value: float) -> void:
	deadzone = clampf(value, 0.05, 0.6)


func set_aim_assist(on: bool) -> void:
	aim_assist_enabled = on


func using_gamepad() -> bool:
	return device_kind == DeviceKind.GAMEPAD


func device_label() -> String:
	return "GAMEPAD" if using_gamepad() else "KB+M"


func note_event(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_set_device(DeviceKind.GAMEPAD, (event as InputEventJoypadButton).device)
		return
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if absf(motion.axis_value) >= deadzone:
			_set_device(DeviceKind.GAMEPAD, motion.device)
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		_set_device(DeviceKind.KEYBOARD_MOUSE, 0)


func glyph_for(action: String) -> String:
	if remap == null:
		remap = KeybindRemapManager.new()
	if using_gamepad():
		return remap.gamepad_glyph(action)
	return remap.keyboard_glyph(action)


func apply_deadzone(stick: Vector2, zone: float = -1.0) -> Vector2:
	var limit := deadzone if zone < 0.0 else zone
	limit = clampf(limit, 0.0, 0.95)
	var mag := stick.length()
	if mag <= limit:
		return Vector2.ZERO
	var scaled := (mag - limit) / (1.0 - limit)
	return stick.normalized() * clampf(scaled, 0.0, 1.0)


func movement_vector() -> Vector2:
	if use_injected:
		last_move = apply_deadzone(injected_left)
		return last_move
	var stick := apply_deadzone(_read_left_stick())
	if stick != Vector2.ZERO:
		last_move = stick
		return last_move
	last_move = _keyboard_move()
	return last_move


func aim_vector() -> Vector2:
	var raw := injected_right if use_injected else _read_right_stick()
	last_aim = apply_deadzone(raw)
	return last_aim


func magnetize_aim(origin: Vector2, aim_dir: Vector2, targets: Array) -> Vector2:
	if not aim_assist_enabled:
		return aim_dir
	if aim_dir.length() < 0.001:
		return aim_dir
	var heading := aim_dir.normalized()
	var best_dir := Vector2.ZERO
	var best_score := INF
	var found := false
	for item in targets:
		var point := _as_point(item)
		var offset := point - origin
		var dist := offset.length()
		if dist < 1.0 or dist > aim_assist_radius:
			continue
		var toward := offset / dist
		var align := toward.dot(heading)
		if align < aim_assist_cone:
			continue
		var score := dist * (1.15 - align)
		if score < best_score:
			best_score = score
			best_dir = toward
			found = true
	if not found:
		return aim_dir
	var pulled := heading.lerp(best_dir, aim_assist_strength)
	if pulled.length() < 0.001:
		return aim_dir
	return pulled.normalized() * aim_dir.length()


func wants_fire() -> bool:
	if accessibility != null and accessibility.auto_fire:
		return true
	if use_injected:
		return injected_fire
	if remap != null and InputMap.has_action("fire"):
		return Input.is_action_pressed("fire")
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _trigger_down(JOY_AXIS_TRIGGER_RIGHT)


func wants_reload() -> bool:
	if use_injected:
		return injected_reload
	if remap != null and InputMap.has_action("reload"):
		return Input.is_action_pressed("reload")
	return Input.is_physical_key_pressed(KEY_R) or _trigger_down(JOY_AXIS_TRIGGER_LEFT)


func cycle_weapon_delta() -> int:
	if use_injected:
		var step := injected_weapon_cycle
		injected_weapon_cycle = 0
		return step
	if InputMap.has_action("cycle_weapon_next") and Input.is_action_just_pressed("cycle_weapon_next"):
		return 1
	if InputMap.has_action("cycle_weapon_prev") and Input.is_action_just_pressed("cycle_weapon_prev"):
		return -1
	return 0


func cycle_trap_delta() -> int:
	if use_injected:
		var step := injected_trap_cycle
		injected_trap_cycle = 0
		return step
	if InputMap.has_action("cycle_trap_next") and Input.is_action_just_pressed("cycle_trap_next"):
		return 1
	if InputMap.has_action("cycle_trap_prev") and Input.is_action_just_pressed("cycle_trap_prev"):
		return -1
	return 0


func trigger_rumble(weak: float, strong: float, duration: float) -> void:
	var w := clampf(weak, 0.0, 1.0)
	var s := clampf(strong, 0.0, 1.0)
	var d := maxf(duration, 0.0)
	last_rumble = {"weak": w, "strong": s, "duration": d, "device": device_id}
	rumble_requested.emit(w, s, d)
	if using_gamepad() or Input.get_connected_joypads().size() > 0:
		Input.start_joy_vibration(device_id, w, s, d)


func stop_rumble() -> void:
	Input.stop_joy_vibration(device_id)
	last_rumble = {"weak": 0.0, "strong": 0.0, "duration": 0.0, "device": device_id}


func _unhandled_input(event: InputEvent) -> void:
	note_event(event)


func _process(_delta: float) -> void:
	movement_vector()
	aim_vector()


func _set_device(kind: DeviceKind, id: int) -> void:
	var changed := device_kind != kind
	device_kind = kind
	if kind == DeviceKind.GAMEPAD:
		device_id = id
	if changed:
		device_changed.emit(KIND_GAMEPAD if using_gamepad() else KIND_KEYBOARD)


func _read_left_stick() -> Vector2:
	return Vector2(
		Input.get_joy_axis(device_id, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(device_id, JOY_AXIS_LEFT_Y)
	)


func _read_right_stick() -> Vector2:
	return Vector2(
		Input.get_joy_axis(device_id, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(device_id, JOY_AXIS_RIGHT_Y)
	)


func _keyboard_move() -> Vector2:
	var move := Vector2.ZERO
	if InputMap.has_action("move_left") and Input.is_action_pressed("move_left"):
		move.x -= 1.0
	elif Input.is_physical_key_pressed(KEY_A):
		move.x -= 1.0
	if InputMap.has_action("move_right") and Input.is_action_pressed("move_right"):
		move.x += 1.0
	elif Input.is_physical_key_pressed(KEY_D):
		move.x += 1.0
	if InputMap.has_action("move_up") and Input.is_action_pressed("move_up"):
		move.y -= 1.0
	elif Input.is_physical_key_pressed(KEY_W):
		move.y -= 1.0
	if InputMap.has_action("move_down") and Input.is_action_pressed("move_down"):
		move.y += 1.0
	elif Input.is_physical_key_pressed(KEY_S):
		move.y += 1.0
	if move.length() > 1.0:
		move = move.normalized()
	return move


func _trigger_down(axis: JoyAxis) -> bool:
	return Input.get_joy_axis(device_id, axis) >= 0.55


func _as_point(item: Variant) -> Vector2:
	if item is Vector2:
		return item
	if typeof(item) == TYPE_DICTIONARY:
		var row: Dictionary = item
		return Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	if item is Node2D:
		return (item as Node2D).global_position
	return Vector2.ZERO
