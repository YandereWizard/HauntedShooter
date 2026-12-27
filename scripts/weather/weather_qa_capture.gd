extends Node

## Renders a contact sheet of the five comic weather presets over the yard.
##   godot --path . --resolution 1920x1080 res://scenes/weather/weather_qa_capture.tscn

const ARTIFACT_DIR := "/opt/cursor/artifacts"
const ControllerScript := preload("res://scripts/weather/comic_weather_controller.gd")
const BackdropScript := preload("res://scripts/weather/comic_backdrop.gd")
const Palette := preload("res://scripts/weather/comic_weather_palette.gd")

const CELL := Vector2i(640, 360)
const SHEET := Vector2i(1920, 1080)


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACT_DIR)
	var cells: Array[Image] = []
	var labels: PackedStringArray = PackedStringArray()
	for i in ControllerScript.ATMOSPHERE_NAMES.size():
		var flash := i == ControllerScript.Atmosphere.SPOOKY_THUNDERSTORM
		var image := await _render_preset(i, flash)
		if image == null:
			push_error("failed to render %s" % ControllerScript.ATMOSPHERE_NAMES[i])
			get_tree().quit(1)
			return
		cells.append(image)
		labels.append(ControllerScript.ATMOSPHERE_NAMES[i])
	var reduced := await _render_preset(ControllerScript.Atmosphere.SPOOKY_THUNDERSTORM, true, true)
	if reduced == null:
		push_error("failed to render flash-reduction storm")
		get_tree().quit(1)
		return
	cells.append(reduced)
	labels.append("Storm · Flash Cut")
	var sheet := await _compose(cells, labels)
	var artifact := ARTIFACT_DIR.path_join("weather_presets_qa.png")
	var err := sheet.save_png(artifact)
	if err != OK:
		push_error("could not write %s" % artifact)
		get_tree().quit(1)
		return
	var preview_shot := await _render_preview()
	if preview_shot != null:
		preview_shot.save_png(ARTIFACT_DIR.path_join("weather_preview_qa.png"))
	print("WEATHER QA CAPTURE DONE ", artifact)
	get_tree().quit(0)


func _render_preset(atmosphere: int, cue_flash: bool, reduce_flash: bool = false) -> Image:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1920, 1080)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	add_child(viewport)
	var backdrop = BackdropScript.new()
	viewport.add_child(backdrop)
	var controller = ControllerScript.new()
	viewport.add_child(controller)
	controller.setup(21 + atmosphere)
	controller.set_wave_driven(false)
	controller.set_intensity(ControllerScript.Intensity.HIGH)
	controller.set_flash_reduction(reduce_flash)
	controller.set_atmosphere(atmosphere)
	for _i in 48:
		controller.tick(1.0 / 30.0)
		backdrop.tick(1.0 / 30.0)
		await get_tree().process_frame
	if cue_flash:
		controller.cue_lightning(1.0)
		controller.tick(0.02)
		backdrop.set_silhouette(controller.flash_amount())
		await get_tree().process_frame
		await get_tree().process_frame
	else:
		backdrop.set_silhouette(0.0)
		await get_tree().process_frame
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var tex := viewport.get_texture()
	if tex == null:
		viewport.queue_free()
		return null
	var image := tex.get_image()
	viewport.queue_free()
	if image == null:
		return null
	image.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	return image


func _compose(cells: Array[Image], labels: PackedStringArray) -> Image:
	var viewport := SubViewport.new()
	viewport.size = SHEET
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	add_child(viewport)
	var root := Control.new()
	root.size = Vector2(SHEET)
	viewport.add_child(root)
	var bg := ColorRect.new()
	bg.color = Palette.INK
	bg.size = Vector2(SHEET)
	root.add_child(bg)
	var title := Label.new()
	title.text = "HAUNTEDSHOOTER  ·  COMIC NIGHT WEATHER"
	title.position = Vector2(28.0, 18.0)
	title.add_theme_color_override("font_color", Palette.BRASS_HOT)
	title.add_theme_font_size_override("font_size", 28)
	root.add_child(title)
	for i in cells.size():
		var col := i % 3
		var row := int(i / 3)
		var origin := Vector2(24.0 + float(col) * 632.0, 72.0 + float(row) * 500.0)
		var frame := ColorRect.new()
		frame.color = Palette.BRASS
		frame.position = origin - Vector2(4.0, 4.0)
		frame.size = Vector2(CELL) + Vector2(8.0, 8.0)
		root.add_child(frame)
		var tex := ImageTexture.create_from_image(cells[i])
		var view := TextureRect.new()
		view.texture = tex
		view.position = origin
		view.size = Vector2(CELL)
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_SCALE
		root.add_child(view)
		var caption := Label.new()
		caption.text = labels[i]
		caption.position = origin + Vector2(8.0, float(CELL.y) + 10.0)
		caption.add_theme_color_override("font_color", Palette.TEXT)
		caption.add_theme_font_size_override("font_size", 22)
		root.add_child(caption)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	return image


func _render_preview() -> Image:
	var packed := load("res://scenes/weather/weather_preview.tscn") as PackedScene
	if packed == null:
		return null
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1920, 1080)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var preview := packed.instantiate()
	viewport.add_child(preview)
	await get_tree().process_frame
	if preview.controller != null:
		preview.controller.set_wave_driven(false)
		preview.controller.set_intensity(ControllerScript.Intensity.HIGH)
		preview.controller.set_atmosphere(ControllerScript.Atmosphere.GRAVEYARD_MIST)
	for _i in 36:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	return image
