extends RefCounted
class_name SurvivorLayout

## The three upper windows under the roof balcony, in mansion_v2.png pixels.
## Glass rects are the bright panes only, so a body drawn inside them sits
## in front of the glass and the frame and sill stay visible around it.

const FRAMES: Array[Rect2] = [
	Rect2(368, 392, 92, 148),
	Rect2(520, 392, 92, 148),
	Rect2(786, 392, 86, 148),
]
const GLASS: Array[Rect2] = [
	Rect2(394, 416, 50, 107),
	Rect2(545, 416, 49, 107),
	Rect2(808, 416, 48, 105),
]
## Rising price for the 1st, 2nd, and 3rd neighbour. Tune here.
const PRICES: Array[int] = [55, 70, 85]
static var _house: Dictionary = {}
static var _house_key := ""
## Full sprite height. The sill hides everything below the glass.
const BODY_HEIGHT := 80.0
## How far the pistol sits above the sill, in world pixels.
const GUN_ABOVE_SILL := 6.0
## Shift the body left so the pistol reaches the right side of the pane.
const BODY_SHIFT_X := -4.0

static func slot_count() -> int:
	return GLASS.size()


static func price_for_count(owned: int) -> int:
	if owned < 0 or owned >= PRICES.size():
		return 0
	return int(PRICES[owned])


static func glass_world(config: MatchConfig, slot: int) -> Rect2:
	var house := _mansion(config)
	var rect: Rect2 = GLASS[slot]
	var fitted := float(house["scale"])
	return Rect2(
		float(house["left"]) + rect.position.x * fitted,
		float(house["top"]) + rect.position.y * fitted,
		rect.size.x * fitted,
		rect.size.y * fitted
	)


static func sprite_scale(tex_height: float) -> float:
	return BODY_HEIGHT / maxf(tex_height, 1.0)


static func sprite_dest(config: MatchConfig, slot: int, tex_size: Vector2) -> Rect2:
	var feet := feet_position(config, slot)
	var scale := sprite_scale(tex_size.y)
	var dest_w := tex_size.x * scale
	var dest_h := tex_size.y * scale
	return Rect2(feet.x - dest_w * 0.5, feet.y - dest_h, dest_w, dest_h)


## The part of the sprite that is actually painted: clipped to the glass.
static func visible_sprite(config: MatchConfig, slot: int, tex_size: Vector2) -> Rect2:
	return sprite_dest(config, slot, tex_size).intersection(glass_world(config, slot))


static func feet_position(config: MatchConfig, slot: int) -> Vector2:
	var glass := glass_world(config, slot)
	var y := glass.end.y - GUN_ABOVE_SILL + BODY_HEIGHT * config.muzzle_height_frac
	return Vector2(glass.get_center().x + BODY_SHIFT_X, y)


static func muzzle_position(config: MatchConfig, slot: int) -> Vector2:
	var glass := glass_world(config, slot)
	# The barrel is clipped by the right side of the frame, so the shot
	# leaves from that edge at the pistol's height.
	return Vector2(glass.end.x - 2.0, glass.end.y - GUN_ABOVE_SILL)


static func _mansion(config: MatchConfig) -> Dictionary:
	var height := 963.0
	var width := 980.0
	var path := "res://assets/art/mansion_v2.png"
	var stage := StageCatalog.default_stage()
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var net := (loop as SceneTree).root.get_node_or_null("Net")
		if net != null and net.has_method("current_stage"):
			stage = net.call("current_stage")
	if stage != null and stage.structure_texture != "":
		path = stage.structure_texture
	if not _house.is_empty() and _house_key == path:
		return _house
	var tex := load(path) as Texture2D
	if tex != null:
		height = float(tex.get_height())
		width = float(tex.get_width())
	var fitted := config.mansion_display_height / height
	var left := config.mansion_center_x - width * fitted * 0.5
	var top := config.mansion_bottom_y - config.mansion_display_height
	_house = {"left": left, "top": top, "scale": fitted}
	_house_key = path
	return _house
