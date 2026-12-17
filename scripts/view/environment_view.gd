extends Node2D

## Night sky, hill, moon, trees, and the mansion. Layout numbers come from MatchConfig
## so the rooftop deck the defender walks is the same line the art is drawn on.

var config: MatchConfig
var mansion: Sprite2D
var flash: float = 0.0

var _stars: PackedVector2Array = PackedVector2Array()
var _star_size: PackedFloat32Array = PackedFloat32Array()
var _moon: Sprite2D
var _moon_clock: float = 0.0

# One crossing of the sky, then back. About four minutes each way.
const _MOON_LEFT := 160.0
const _MOON_RIGHT := 1760.0
const _MOON_PASS := 240.0

func build(match_config: MatchConfig) -> void:
	config = match_config
	_build_stars()
	_add_moon()
	_add_trees()
	_add_mansion()
	_add_roof_deck()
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
	flash = 0.22

func _process(delta: float) -> void:
	var step := delta * Net.presentation_scale
	if flash > 0.0:
		flash = maxf(flash - step, 0.0)
		if mansion != null:
			mansion.modulate = Color(1.35, 0.62, 0.5) if flash > 0.0 else Color.WHITE
	if _moon != null:
		_moon_clock += step
		_place_moon()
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
	var moon_at := _moon_point()
	draw_circle(moon_at, config.moon_display_height * 0.85, Color(1, 0.94, 0.75, 0.07))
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
		var point := Vector2(star_rng.randf_range(10.0, 1910.0), star_rng.randf_range(12.0, 380.0))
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
	sprite.z_index = 0
	_moon = sprite
	# Start on the painted spot, then drift. The glow in _draw follows the same point.
	var span := _MOON_RIGHT - _MOON_LEFT
	var start := clampf((config.moon_x - _MOON_LEFT) / span, 0.0, 1.0)
	_moon_clock = start * _MOON_PASS
	add_child(sprite)
	_place_moon()

func _moon_point() -> Vector2:
	var cycle := _MOON_PASS * 2.0
	var travel := fposmod(_moon_clock, cycle)
	var along := travel / _MOON_PASS
	if along > 1.0:
		along = 2.0 - along
	var x := lerpf(_MOON_LEFT, _MOON_RIGHT, along)
	var bob := sin(travel / cycle * TAU) * 14.0
	return Vector2(x, config.moon_y + bob)

func _place_moon() -> void:
	if _moon != null:
		_moon.position = _moon_point()

func _add_trees() -> void:
	# Outer dead trees are the tall frames on the slope. Inner pines are a
	# little shorter and a little higher on the hill. x and height keep every
	# sprite inside 1920×1080, with sky at the sides and the top, and off the
	# mansion front. Pines are slightly taller than the old frames so the
	# narrower art still holds its weight beside the dead trees.
	var dead := load("res://assets/art/tree_dead.png") as Texture2D
	var pine := load("res://assets/art/tree_pine.png") as Texture2D
	_place_tree(dead, 178.0, 360.0, false, 0)
	_place_tree(pine, 427.0, 314.0, false, 0)
	_place_tree(pine, 1468.0, 358.0, false, 0)
	_place_tree(dead, 1736.0, 380.0, true, 0)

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

func _deck_bounds() -> Rect2:
	# Flat floor across the main roof and a short gallery past the right wall.
	# Fixed on the screen so raising the defender does not drag the fascia up.
	var left := config.walk_x_min - 28.0
	var right := config.walk_x_max + 28.0
	# Soles sit 30px below the plank top. The deck moves with the defender.
	return Rect2(left, config.player_feet_y - 30.0, right - left, 60.0)

func _add_roof_deck() -> void:
	# Planks sit in front of the mansion art and behind the defenders, so the
	# shingle slope below the lip stays the roof face and not the floor.
	var bounds := _deck_bounds()
	var floor_h := 44.0
	var boards := 5
	var gap := 2.0
	var board_h := (floor_h - gap * float(boards - 1)) / float(boards)
	var y := bounds.position.y
	for i in boards:
		var shade := 1.0 - float(i) * 0.08
		var color := Color(0.78 * shade, 0.50 * shade, 0.28 * shade)
		_add_rect(bounds.position.x, y, bounds.size.x, board_h, color, 5)
		y += board_h
		if i < boards - 1:
			_add_rect(bounds.position.x, y, bounds.size.x, gap, Color(0.28, 0.14, 0.07), 5)
			y += gap
	# Near edge of the floor, then the lip that turns down toward the slope.
	var lip_top := config.player_feet_y + 14.0
	_add_rect(bounds.position.x, lip_top, bounds.size.x, 3.0, Color(0.86, 0.62, 0.38), 5)
	_add_rect(bounds.position.x, lip_top + 3.0, bounds.size.x, bounds.end.y - lip_top - 3.0, Color(0.42, 0.22, 0.12), 5)
	_add_rect(bounds.position.x, bounds.position.y, bounds.size.x, 2.0, Color(0.22, 0.11, 0.06), 6)
	_add_rect(bounds.position.x, bounds.end.y - 2.0, bounds.size.x, 2.0, Color(0.16, 0.08, 0.04), 6)
	_add_rect(bounds.position.x, bounds.position.y, 3.0, bounds.size.y, Color(0.2, 0.1, 0.05), 6)
	_add_rect(bounds.end.x - 3.0, bounds.position.y, 3.0, bounds.size.y, Color(0.2, 0.1, 0.05), 6)
	_add_corbels(bounds)

func _add_corbels(bounds: Rect2) -> void:
	var tex := mansion.texture
	if tex == null:
		return
	var fitted := config.mansion_display_height / float(tex.get_height())
	var house_right := config.mansion_center_x + float(tex.get_width()) * fitted * 0.5
	var lip := bounds.end.y
	var x := house_right + 18.0
	while x < bounds.end.x - 16.0:
		var poly := Polygon2D.new()
		poly.color = Color(0.36, 0.18, 0.09)
		poly.polygon = PackedVector2Array([
			Vector2(x - 10.0, lip),
			Vector2(x + 10.0, lip),
			Vector2(x, lip + 16.0),
		])
		poly.z_index = 4
		add_child(poly)
		x += 36.0

func _add_rect(x: float, y: float, w: float, h: float, color: Color, z: int) -> void:
	var poly := Polygon2D.new()
	poly.color = color
	poly.polygon = PackedVector2Array([
		Vector2(x, y),
		Vector2(x + w, y),
		Vector2(x + w, y + h),
		Vector2(x, y + h),
	])
	poly.z_index = z
	add_child(poly)

func _add_roof_rail() -> void:
	# Front lip of the deck, facing the camera. Drawn above the defenders so
	# the balusters cross their shins, and below projectiles (z 3000).
	var tex := load("res://assets/art/roof_rail.png") as Texture2D
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	var bounds := _deck_bounds()
	# Tall enough that the solid bottom rail covers the boot soles.
	var rail_h := 42.0
	sprite.scale = Vector2(bounds.size.x / float(tex.get_width()), rail_h / float(tex.get_height()))
	sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
	# Texture bottom is this y. It sits below the soles, so the boots stay
	# behind the base and never hang onto the fascia.
	sprite.position = Vector2(bounds.position.x + bounds.size.x * 0.5, config.player_feet_y + 6.0)
	# Absolute, so the balusters stay in front of the defenders even though
	# those nodes live under a different parent.
	sprite.z_as_relative = false
	sprite.z_index = 2500
	add_child(sprite)
