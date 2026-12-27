extends RefCounted
class_name AccessibilitySettings

## Local comfort options: shake scale, flash reduction, auto-fire, and
## colorblind-friendly enemy highlight presets.

signal settings_changed

enum ColorblindPreset {
	DEFAULT,
	DEUTERANOPIA,
	PROTANOPIA,
	TRITANOPIA,
	HIGH_CONTRAST,
}

const PRESET_NAMES: Array[String] = [
	"DEFAULT",
	"DEUTERANOPIA",
	"PROTANOPIA",
	"TRITANOPIA",
	"HIGH_CONTRAST",
]

var screen_shake_intensity := 100.0
var reduced_flash := false
var auto_fire := false
var colorblind_preset := "DEFAULT"


func _init() -> void:
	reset_to_defaults()


func reset_to_defaults() -> void:
	screen_shake_intensity = 100.0
	reduced_flash = false
	auto_fire = false
	colorblind_preset = "DEFAULT"
	settings_changed.emit()


func set_screen_shake_intensity(value: float) -> void:
	screen_shake_intensity = clampf(value, 0.0, 100.0)
	settings_changed.emit()


func set_reduced_flash(on: bool) -> void:
	reduced_flash = on
	settings_changed.emit()


func set_auto_fire(on: bool) -> void:
	auto_fire = on
	settings_changed.emit()


func set_colorblind_preset(preset: String) -> void:
	var key := preset.strip_edges().to_upper()
	if not PRESET_NAMES.has(key):
		key = "DEFAULT"
	colorblind_preset = key
	settings_changed.emit()


func shake_scale() -> float:
	return screen_shake_intensity / 100.0


func flash_scale() -> float:
	return 0.22 if reduced_flash else 1.0


func lightning_enabled() -> bool:
	return not reduced_flash


func preset_index() -> int:
	var idx := PRESET_NAMES.find(colorblind_preset)
	return 0 if idx < 0 else idx


func enemy_highlight(kind: String = "regular") -> Color:
	var palette := highlight_palette()
	if palette.has(kind):
		return palette[kind]
	return palette["regular"]


func highlight_palette() -> Dictionary:
	match colorblind_preset:
		"DEUTERANOPIA":
			return {
				"regular": Color("3D7CFF"),
				"elite": Color("F2C14E"),
				"boss": Color("F4F1DE"),
				"outline": Color("102038"),
			}
		"PROTANOPIA":
			return {
				"regular": Color("2F6FED"),
				"elite": Color("E0B000"),
				"boss": Color("FFFFFF"),
				"outline": Color("101820"),
			}
		"TRITANOPIA":
			return {
				"regular": Color("E23B4A"),
				"elite": Color("00B3C7"),
				"boss": Color("FFE08A"),
				"outline": Color("1A1014"),
			}
		"HIGH_CONTRAST":
			return {
				"regular": Color("FFFFFF"),
				"elite": Color("00FFFF"),
				"boss": Color("FF00AA"),
				"outline": Color("000000"),
			}
		_:
			return {
				"regular": Color("FF6A3D"),
				"elite": Color("8E241C"),
				"boss": Color("F0C975"),
				"outline": Color("1A1014"),
			}


func to_dict() -> Dictionary:
	return {
		"screen_shake_intensity": screen_shake_intensity,
		"reduced_flash": reduced_flash,
		"auto_fire": auto_fire,
		"colorblind_preset": colorblind_preset,
	}


func from_dict(data: Dictionary) -> void:
	screen_shake_intensity = clampf(float(data.get("screen_shake_intensity", 100.0)), 0.0, 100.0)
	reduced_flash = bool(data.get("reduced_flash", false))
	auto_fire = bool(data.get("auto_fire", false))
	set_colorblind_preset(str(data.get("colorblind_preset", "DEFAULT")))


func save() -> bool:
	return InputConfigStore.merge_section("accessibility", to_dict())


func load_from_disk() -> bool:
	var stored := InputConfigStore.section("accessibility")
	if stored.is_empty():
		reset_to_defaults()
		return false
	from_dict(stored)
	return true
