extends Node2D

## Playable weather preview. Cycle atmospheres, intensity, and flash reduction
## over a comic night yard without touching the match HUD or menus.

const ControllerScript := preload("res://scripts/weather/comic_weather_controller.gd")
const BackdropScript := preload("res://scripts/weather/comic_backdrop.gd")
const Palette := preload("res://scripts/weather/comic_weather_palette.gd")

var controller
var backdrop
var _status: Label
var _thunder_log: Label
var _wave_label: Label
var _flash_button: Button
var _wave_driven: CheckButton
var _thunder_count: int = 0
var _last_thunder: float = 0.0


func _ready() -> void:
	backdrop = BackdropScript.new()
	backdrop.name = "ComicBackdrop"
	add_child(backdrop)
	controller = ControllerScript.new()
	controller.name = "ComicWeatherController"
	add_child(controller)
	controller.setup(11)
	controller.wave_driven = true
	controller.set_wave(1)
	controller.set_intensity(ControllerScript.Intensity.HIGH)
	controller.thunder.connect(_on_thunder)
	controller.lightning_flash.connect(_on_flash)
	controller.atmosphere_changed.connect(_refresh_status)
	controller.intensity_changed.connect(_refresh_status)
	_build_ui()
	_refresh_status()


func _process(delta: float) -> void:
	if backdrop != null:
		backdrop.tick(delta)
		backdrop.set_silhouette(controller.flash_amount() if controller != null else 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_pick_atmosphere(0)
			KEY_2:
				_pick_atmosphere(1)
			KEY_3:
				_pick_atmosphere(2)
			KEY_4:
				_pick_atmosphere(3)
			KEY_5:
				_pick_atmosphere(4)
			KEY_Q:
				controller.set_intensity(ControllerScript.Intensity.OFF)
			KEY_W:
				controller.set_intensity(ControllerScript.Intensity.LOW)
			KEY_E:
				controller.set_intensity(ControllerScript.Intensity.MEDIUM)
			KEY_R:
				controller.set_intensity(ControllerScript.Intensity.HIGH)
			KEY_F:
				_toggle_flash()
			KEY_SPACE:
				controller.set_atmosphere(ControllerScript.Atmosphere.SPOOKY_THUNDERSTORM)
				controller.wave_driven = false
				controller.cue_lightning(1.0)
			KEY_LEFT:
				controller.set_wave(controller.wave - 1)
				_sync_wave_ui()
			KEY_RIGHT:
				controller.set_wave(controller.wave + 1)
				_sync_wave_ui()


func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "PreviewHud"
	add_child(canvas)
	var panel := Panel.new()
	panel.position = Vector2(28.0, 24.0)
	panel.size = Vector2(620.0, 292.0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	canvas.add_child(panel)
	var title := Label.new()
	title.text = "NIGHT WEATHER"
	title.position = Vector2(18.0, 10.0)
	title.add_theme_color_override("font_color", Palette.BRASS_HOT)
	title.add_theme_font_size_override("font_size", 28)
	panel.add_child(title)
	var hint := Label.new()
	hint.text = "1-5 atmospheres   Q/W/E/R intensity   F flash cut   Space lightning"
	hint.position = Vector2(18.0, 44.0)
	hint.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	hint.add_theme_font_size_override("font_size", 14)
	panel.add_child(hint)
	for i in ControllerScript.ATMOSPHERE_NAMES.size():
		var button := Button.new()
		button.text = ControllerScript.ATMOSPHERE_NAMES[i]
		button.position = Vector2(18.0 + float(i % 3) * 196.0, 74.0 + float(i / 3) * 40.0)
		button.size = Vector2(188.0, 34.0)
		_style_button(button)
		var idx := i
		button.pressed.connect(func() -> void: _pick_atmosphere(idx))
		panel.add_child(button)
	for i in ControllerScript.INTENSITY_NAMES.size():
		var button := Button.new()
		button.text = ControllerScript.INTENSITY_NAMES[i]
		button.position = Vector2(18.0 + float(i) * 148.0, 160.0)
		button.size = Vector2(140.0, 32.0)
		_style_button(button)
		var idx := i
		button.pressed.connect(func() -> void: controller.set_intensity(idx))
		panel.add_child(button)
	_flash_button = Button.new()
	_flash_button.position = Vector2(18.0, 202.0)
	_flash_button.size = Vector2(220.0, 32.0)
	_style_button(_flash_button)
	_flash_button.pressed.connect(_toggle_flash)
	panel.add_child(_flash_button)
	_wave_driven = CheckButton.new()
	_wave_driven.text = "Wave-driven"
	_wave_driven.button_pressed = true
	_wave_driven.position = Vector2(250.0, 202.0)
	_wave_driven.add_theme_color_override("font_color", Palette.TEXT)
	_wave_driven.toggled.connect(_on_wave_driven)
	panel.add_child(_wave_driven)
	_wave_label = Label.new()
	_wave_label.position = Vector2(430.0, 206.0)
	_wave_label.add_theme_color_override("font_color", Palette.TEXT)
	panel.add_child(_wave_label)
	_status = Label.new()
	_status.position = Vector2(18.0, 242.0)
	_status.add_theme_color_override("font_color", Palette.TEXT)
	panel.add_child(_status)
	_thunder_log = Label.new()
	_thunder_log.position = Vector2(18.0, 264.0)
	_thunder_log.add_theme_color_override("font_color", Palette.BRASS)
	panel.add_child(_thunder_log)
	_sync_wave_ui()
	_refresh_status()


func _pick_atmosphere(id: int) -> void:
	controller.wave_driven = false
	if _wave_driven != null:
		_wave_driven.button_pressed = false
	controller.set_atmosphere(id)
	_refresh_status()


func _toggle_flash() -> void:
	controller.set_flash_reduction(not controller.flash_reduction)
	_refresh_status()


func _on_wave_driven(on: bool) -> void:
	controller.set_wave_driven(on)
	_refresh_status()


func _on_thunder(power: float) -> void:
	_thunder_count += 1
	_last_thunder = power
	_refresh_status()


func _on_flash(_power: float) -> void:
	if backdrop != null:
		backdrop.set_silhouette(controller.flash_amount())


func _sync_wave_ui() -> void:
	if _wave_label != null:
		_wave_label.text = "Wave %d" % controller.wave
	_refresh_status()


func _refresh_status(_id: int = 0) -> void:
	if _status == null or controller == null:
		return
	_status.text = "%s  ·  %s  ·  particles %d" % [
		controller.atmosphere_name(),
		controller.intensity_name(),
		controller.particle_count(),
	]
	if _flash_button != null:
		_flash_button.text = "Flash reduction: ON" if controller.flash_reduction else "Flash reduction: OFF"
	if _thunder_log != null:
		_thunder_log.text = "Thunder hooks: %d   last %.2f" % [_thunder_count, _last_thunder]
	if _wave_label != null:
		_wave_label.text = "Wave %d" % controller.wave


func _panel_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Palette.PANEL.r, Palette.PANEL.g, Palette.PANEL.b, 0.92)
	box.border_color = Palette.BRASS
	box.set_border_width_all(3)
	box.set_corner_radius_all(8)
	return box


func _style_button(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("2C2238")
	normal.border_color = Palette.BRASS
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	var hover := normal.duplicate()
	hover.bg_color = Color("3C2E4C")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_color_override("font_color", Palette.TEXT)
	button.add_theme_font_size_override("font_size", 14)
