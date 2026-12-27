extends Node2D
class_name ComicWeatherController

## Selectable or wave-driven cartoon-comic night atmospheres.
## Intensity is a performance budget. Flash reduction keeps lightning readable
## without a hard whiteout, and thunder still fires as a signal hook.

const Palette := preload("res://scripts/weather/comic_weather_palette.gd")
const MistLayer := preload("res://scripts/weather/graveyard_mist_layer.gd")
const StormLayer := preload("res://scripts/weather/thunderstorm_layer.gd")
const GaleLayer := preload("res://scripts/weather/autumn_gale_layer.gd")
const EmberLayer := preload("res://scripts/weather/ember_night_layer.gd")
const FireflyLayer := preload("res://scripts/weather/firefly_hollow_layer.gd")

enum Atmosphere {
	GRAVEYARD_MIST,
	SPOOKY_THUNDERSTORM,
	AUTUMN_GALE,
	EMBER_NIGHT,
	FIREFLY_HOLLOW,
}

enum Intensity {
	OFF,
	LOW,
	MEDIUM,
	HIGH,
}

signal thunder(power: float)
signal lightning_flash(power: float)
signal atmosphere_changed(id: int)
signal intensity_changed(id: int)

const ATMOSPHERE_NAMES := [
	"Graveyard Mist",
	"Spooky Thunderstorm",
	"Autumn Gale",
	"Ember Night",
	"Firefly Hollow",
]
const INTENSITY_NAMES := ["OFF", "LOW", "MEDIUM", "HIGH"]

var atmosphere: int = Atmosphere.FIREFLY_HOLLOW
var intensity: int = Intensity.MEDIUM
var flash_reduction: bool = false
var wave_driven: bool = true
var wave: int = 1
var clock: float = 0.0
var seed_value: int = 11

var _layers: Array = []
var _ready_ok: bool = false


func _ready() -> void:
	if not _ready_ok:
		setup(seed_value)


func setup(next_seed: int = 11) -> void:
	seed_value = next_seed
	_ensure_layers()
	_apply_all()
	_ready_ok = true


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	clock += delta
	var layer = active_layer()
	if layer != null:
		layer.tick(delta)


func set_atmosphere(id: int) -> void:
	var next := clampi(id, 0, Atmosphere.FIREFLY_HOLLOW)
	if next == atmosphere and _ready_ok:
		_show_active()
		return
	atmosphere = next
	_show_active()
	atmosphere_changed.emit(atmosphere)


func set_atmosphere_by_name(label: String) -> bool:
	var idx := ATMOSPHERE_NAMES.find(label)
	if idx < 0:
		return false
	wave_driven = false
	set_atmosphere(idx)
	return true


func set_wave(next_wave: int) -> void:
	wave = clampi(next_wave, 1, 30)
	if wave_driven:
		set_atmosphere(atmosphere_for_wave(wave))


func set_wave_driven(on: bool) -> void:
	wave_driven = on
	if wave_driven:
		set_atmosphere(atmosphere_for_wave(wave))


func set_intensity(id: int) -> void:
	var next := clampi(id, Intensity.OFF, Intensity.HIGH)
	if next == intensity and _ready_ok:
		_apply_budget()
		_show_active()
		return
	intensity = next
	_apply_budget()
	_show_active()
	intensity_changed.emit(intensity)


func set_flash_reduction(on: bool) -> void:
	flash_reduction = on
	_apply_budget()


func cue_lightning(power: float = 0.92) -> void:
	var storm = _layers[Atmosphere.SPOOKY_THUNDERSTORM] if _layers.size() > Atmosphere.SPOOKY_THUNDERSTORM else null
	if storm != null and storm.has_method("cue_lightning"):
		storm.cue_lightning(power)


func particle_count() -> int:
	var layer = active_layer()
	if layer == null:
		return 0
	return int(layer.particle_count())


func flash_amount() -> float:
	var storm = _layers[Atmosphere.SPOOKY_THUNDERSTORM] if _layers.size() > Atmosphere.SPOOKY_THUNDERSTORM else null
	if storm == null or atmosphere != Atmosphere.SPOOKY_THUNDERSTORM:
		return 0.0
	return float(storm.flash_amount())


func atmosphere_name() -> String:
	return ATMOSPHERE_NAMES[atmosphere]


func intensity_name() -> String:
	return INTENSITY_NAMES[intensity]


func active_layer():
	if atmosphere < 0 or atmosphere >= _layers.size():
		return null
	return _layers[atmosphere]


static func atmosphere_for_wave(next_wave: int) -> int:
	var w := clampi(next_wave, 1, 30)
	if w <= 6:
		return Atmosphere.FIREFLY_HOLLOW
	if w <= 12:
		return Atmosphere.GRAVEYARD_MIST
	if w <= 17:
		return Atmosphere.AUTUMN_GALE
	if w == 20 or w >= 25:
		return Atmosphere.EMBER_NIGHT
	return Atmosphere.SPOOKY_THUNDERSTORM


static func intensity_scale(id: int) -> float:
	match id:
		Intensity.OFF:
			return 0.0
		Intensity.LOW:
			return 0.34
		Intensity.MEDIUM:
			return 0.66
		_:
			return 1.0


func _ensure_layers() -> void:
	if _layers.size() == 5:
		return
	_layers.clear()
	var makers: Array = [MistLayer, StormLayer, GaleLayer, EmberLayer, FireflyLayer]
	for i in makers.size():
		var layer = makers[i].new()
		layer.name = ATMOSPHERE_NAMES[i].replace(" ", "")
		layer.z_as_relative = false
		layer.z_index = 20
		add_child(layer)
		layer.setup(seed_value + i * 17)
		_layers.append(layer)
	var storm = _layers[Atmosphere.SPOOKY_THUNDERSTORM]
	storm.thunder.connect(_on_thunder)
	storm.lightning_flash.connect(_on_flash)


func _apply_all() -> void:
	_apply_budget()
	if wave_driven:
		atmosphere = atmosphere_for_wave(wave)
	_show_active()


func _apply_budget() -> void:
	var scale := intensity_scale(intensity)
	for layer in _layers:
		layer.configure(scale, flash_reduction)


func _show_active() -> void:
	for i in _layers.size():
		var layer = _layers[i]
		var on: bool = i == atmosphere and intensity != Intensity.OFF
		layer.visible = on
		layer.set_process(false)


func _on_thunder(power: float) -> void:
	thunder.emit(power)


func _on_flash(power: float) -> void:
	lightning_flash.emit(power)
