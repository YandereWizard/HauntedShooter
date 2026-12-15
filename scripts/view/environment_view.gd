extends Node2D

## Night sky, hill, moon, trees, and the mansion. Layout numbers come from MatchConfig
## so the rooftop deck the defender walks is the same line the art is drawn on.

var config: MatchConfig
var mansion: Sprite2D
var flash: float = 0.0

var _stars: PackedVector2Array = PackedVector2Array()
var _star_size: PackedFloat32Array = PackedFloat32Array()

func build(match_config: MatchConfig) -> void:
	config = match_config
	_build_stars()
	_add_moon()
	_add_trees()
	_add_mansion()
	_add_roof_rail()

func ridge_y(x: float) -> float:
	# Skyline of the hill. The crest tucks under the foundation. It stays above
	# the attack line across the spawn range, so enemy feet stay on grass.
	var crest := config.mansion_bottom_y - 22.0
	var flat_left := config.mansion_center_x - 340.0
	var flat_right := config.mansion_center_x + 340.0
	if x >= flat_left and x <= flat_right:
		return crest
	if x < flat_left:
		var t := clampf((flat_left - x) / 700.0, 0.0, 1.0)
		return crest + t * t * 110.0
	var t2 := clampf((x - flat_right) / 700.0, 0.0, 1.0)
	return crest + t2 * t2 * 110.0

func hurt() -> void:
	flash = 0.16

func _process(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(flash - delta, 0.0)
		if mansion != null:
			mansion.modulate = Color(1.0, 0.55, 0.48) if flash > 0.0 else Color.WHITE
	queue_redraw()

func _draw() -> void:
	var width := 1920.0
	var height := 1080.0
	var sky_top := Color("070914")
	var sky_mid := Color("141833")
	var sky_low := Color("2C2154")
	var bands := 28
	for i in bands:
		var t := float(i) / float(bands - 1)
		var color := sky_top.lerp(sky_mid, clampf(t * 1.3, 0.0, 1.0)).lerp(sky_low, clampf((t - 0.45) * 1.6, 0.0, 1.0))
		var y := height * float(i) / float(bands)
		var band_h := height / float(bands) + 1.0
		draw_rect(Rect2(0.0, y, width, band_h), color)
	draw_circle(Vector2(config.moon_x, config.moon_y), config.moon_display_height * 0.85, Color(1, 0.94, 0.75, 0.07))
	for i in _stars.size():
		draw_circle(_stars[i], _star_size[i], Color(1, 1, 0.92, 0.9))
	_draw_hill(width, height)

func _draw_hill(width: float, height: float) -> void:
	# One smooth ridge, shaded with a vertical gradient. No second polygon,
	# so there is no horizontal seam across the slope.
	var light := Color("2C9A4A")
	var dark := Color("0C421C")
	var columns := 56
	var left := -40.0
	var right := width + 40.0
	var bottom := height + 30.0
	for i in columns:
		var x0 := lerpf(left, right, float(i) / float(columns))
		var x1 := lerpf(left, right, float(i + 1) / float(columns))
		var quad := PackedVector2Array([
			Vector2(x0, ridge_y(x0)),
			Vector2(x1, ridge_y(x1)),
			Vector2(x1, bottom),
			Vector2(x0, bottom),
		])
		draw_polygon(quad, PackedColorArray([light, light, dark, dark]))
	DrawUtil.ellipse(self, Vector2(config.mansion_center_x, config.mansion_bottom_y + 4.0), 260.0, 14.0, Color(0, 0, 0, 0.16))

func _build_stars() -> void:
	var star_rng := RandomNumberGenerator.new()
	star_rng.seed = 41
	for _i in 70:
		var point := Vector2(star_rng.randf_range(10.0, 1910.0), star_rng.randf_range(16.0, 460.0))
		_stars.append(point)
		_star_size.append(star_rng.randf_range(1.1, 2.4))

func _add_moon() -> void:
	var tex := load("res://assets/art/moon.png") as Texture2D
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	var fitted := config.moon_display_height / float(tex.get_height())
	sprite.scale = Vector2(fitted, fitted)
	sprite.position = Vector2(config.moon_x, config.moon_y)
	sprite.z_index = 0
	add_child(sprite)

func _add_trees() -> void:
	var dead := load("res://assets/art/tree_dead.png") as Texture2D
	var pine := load("res://assets/art/tree_pine.png") as Texture2D
	_place_tree(dead, 90.0, 460.0, false, 0)
	_place_tree(pine, 280.0, 280.0, false, 0)
	_place_tree(pine, 1680.0, 320.0, false, 0)
	_place_tree(dead, 1820.0, 480.0, true, 0)

func _place_tree(tex: Texture2D, x: float, height: float, flip: bool, z: int) -> void:
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	var fitted := height / float(tex.get_height())
	sprite.scale = Vector2(-fitted if flip else fitted, fitted)
	sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
	sprite.position = Vector2(x, ridge_y(x) + 6.0)
	sprite.z_index = z
	add_child(sprite)

func _add_mansion() -> void:
	var tex := load("res://assets/art/mansion.png") as Texture2D
	mansion = Sprite2D.new()
	if tex != null:
		mansion.texture = tex
		var fitted := config.mansion_display_height / float(tex.get_height())
		mansion.scale = Vector2(fitted, fitted)
		mansion.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
	mansion.centered = true
	mansion.position = Vector2(config.mansion_center_x, config.mansion_bottom_y)
	mansion.z_index = 0
	add_child(mansion)

func _add_roof_rail() -> void:
	# Front railing of the widow's walk. Drawn above the defenders so it
	# crosses their legs, and below projectiles (those sit at z 3000).
	var tex := load("res://assets/art/roof_rail.png") as Texture2D
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	var lane := config.walk_x_max - config.walk_x_min + 48.0
	# Bottom rail stops at the ankles so the boots stay visible on the planks.
	# Top rail stays under the rifle (muzzle is about 46% of the body height).
	var rail_h := config.player_height * 0.24
	sprite.scale = Vector2(lane / float(tex.get_width()), rail_h / float(tex.get_height()))
	sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
	sprite.position = Vector2(config.walk_center(), config.player_feet_y - 20.0)
	sprite.z_index = 2500
	add_child(sprite)
