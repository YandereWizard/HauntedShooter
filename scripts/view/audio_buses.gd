extends RefCounted
class_name AudioBuses

## Guarded AudioServer lookups. Headless runs keep Master even if a named bus
## failed to load from default_bus_layout.tres.

const MASTER := "Master"
const MUSIC := "Music"
const AMBIENCE := "Ambience"
const SFX := "SFX"
const UI := "UI"
const GUNS := "Guns"
const IMPACTS := "Impacts"
const RELOADS := "Reloads"
const DUCK_DB := -4.5
const DUCK_ATTACK := 0.08
const DUCK_RELEASE := 0.6

static var duck_amount := 0.0
static var duck_db := DUCK_DB
static var _duck_phase := "idle"
static var _duck_t := 0.0
static var _duck_hold := 0.55
static var _bases: Dictionary = {}


static func bus_index(bus_name: String) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return AudioServer.get_bus_index(MASTER)
	return idx


static func safe_bus(bus_name: String) -> String:
	if AudioServer.get_bus_index(bus_name) < 0:
		return MASTER
	return bus_name


static func ensure_layout() -> void:
	_ensure_bus(MUSIC, "Master", -8.0)
	_ensure_bus(AMBIENCE, "Master", -12.0)
	_ensure_bus(SFX, "Master", -2.0)
	_ensure_bus(UI, "Master", -4.0)
	_ensure_bus(GUNS, SFX, 0.0)
	_ensure_bus(IMPACTS, SFX, 0.0)
	_ensure_bus(RELOADS, SFX, 0.0)


static func duck_stinger(hold: float = 0.55, amount_db: float = DUCK_DB) -> void:
	ensure_layout()
	_capture_bases()
	_duck_hold = clampf(hold, 0.4, 0.8)
	duck_db = amount_db
	_duck_phase = "attack"
	_duck_t = 0.0


static func tick_duck(delta: float) -> void:
	if _duck_phase == "idle" and duck_amount <= 0.0001:
		return
	_duck_t += maxf(delta, 0.0)
	if _duck_phase == "attack":
		duck_amount = clampf(_duck_t / DUCK_ATTACK, 0.0, 1.0)
		if duck_amount >= 0.999:
			duck_amount = 1.0
			_duck_phase = "hold"
			_duck_t = 0.0
	elif _duck_phase == "hold":
		duck_amount = 1.0
		if _duck_t >= _duck_hold:
			_duck_phase = "release"
			_duck_t = 0.0
	elif _duck_phase == "release":
		duck_amount = 1.0 - clampf(_duck_t / DUCK_RELEASE, 0.0, 1.0)
		if duck_amount <= 0.001:
			duck_amount = 0.0
			_duck_phase = "idle"
			_duck_t = 0.0
	_apply_duck()


static func restore_now() -> void:
	duck_amount = 0.0
	duck_db = DUCK_DB
	_duck_phase = "idle"
	_duck_t = 0.0
	_apply_duck()
	_bases.clear()


static func ducking() -> bool:
	return _duck_phase != "idle" or duck_amount > 0.001


static func _ensure_bus(bus_name: String, send: String, volume_db: float) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	var send_name := send if AudioServer.get_bus_index(send) >= 0 else MASTER
	AudioServer.set_bus_send(idx, send_name)
	AudioServer.set_bus_volume_db(idx, volume_db)


static func _capture_bases() -> void:
	_bases.clear()
	for bus_name in [MUSIC, AMBIENCE]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx < 0:
			continue
		_bases[bus_name] = AudioServer.get_bus_volume_db(idx)


static func _user_base_db(bus_name: String) -> float:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var net := (loop as SceneTree).root.get_node_or_null("Net")
		if net != null:
			var linear := float(net.get("music_volume"))
			if linear <= 0.001:
				return -80.0
			return linear_to_db(linear)
	if _bases.has(bus_name):
		return float(_bases[bus_name])
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return 0.0
	return AudioServer.get_bus_volume_db(idx)


static func _apply_duck() -> void:
	for bus_name in [MUSIC, AMBIENCE]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx < 0:
			continue
		if AudioServer.is_bus_mute(idx) and duck_amount <= 0.001:
			continue
		var base := _user_base_db(bus_name)
		if AudioServer.is_bus_mute(idx) and base <= -79.0:
			continue
		AudioServer.set_bus_volume_db(idx, base + duck_db * duck_amount)
