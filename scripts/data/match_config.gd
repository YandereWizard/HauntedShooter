extends Resource
class_name MatchConfig

## Tunable match and layout values for the 1920x1080 battlefield.
## Positions are pixels in that design resolution. Defenders walk the rooftop
## deck; enemies walk up the hill and bite once they are on the house front.

@export var house_max_hp: float = 580.0
@export var prep_seconds: float = 4.0
@export var priority_seconds: float = 1.0
@export var player_move_speed: float = 304.0
@export var player_height: float = 112.0
## Boot soles on the deck, behind the front rail. Kept above the railing's bottom edge.
@export var player_feet_y: float = 136.0
## Walk lane along the deck, inset so a defender's body stays on the planks.
## About 500px, enough for four defenders.
@export var walk_x_min: float = 846.0
@export var walk_x_max: float = 1354.0
## Feet y at the front of the porch steps (the part of the house closest to the camera).
@export var attack_line_y: float = 514.0
## Feet y at the front-door threshold, at the top of the porch steps.
@export var house_door_y: float = 456.0
## Feet y on the grass just beside the steps, before the hill crest rises.
@export var house_shoulder_y: float = 502.0
## Feet y on the grass at the outer corners of the front wall.
@export var house_wall_y: float = 496.0
## Attackers spread between these x positions instead of stacking on the door.
@export var house_front_x_min: float = 734.0
@export var house_front_x_max: float = 1226.0
## The porch steps occupy this span and sit downhill of the side walls.
@export var house_steps_x_min: float = 856.0
@export var house_steps_x_max: float = 1076.0
@export var spawn_y: float = 1080.0
@export var spawn_x_min: float = 320.0
@export var spawn_x_max: float = 1600.0
## Scale of an enemy standing on the attack line (farther from the camera).
@export var depth_scale_far: float = 0.9
## Scale of an enemy at the bottom of the screen (closer to the camera).
@export var depth_scale_near: float = 1.28
@export var starting_weapon_id: String = "starter_pistol"
@export var projectile_hit_radius: float = 12.0
@export var muzzle_x: float = 38.0
## Fraction of player height from the feet up to the pistol muzzle.
@export var muzzle_height_frac: float = 0.34
@export var mansion_center_x: float = 980.0
@export var mansion_bottom_y: float = 514.0
@export var mansion_display_height: float = 560.0
@export var moon_x: float = 470.0
@export var moon_y: float = 188.0
@export var moon_display_height: float = 280.0
## Extra enemies for each defender after the first. Quantity does most of the
## scaling: 0.70 means two players spawn 1.70× and four players spawn 3.10×.
@export var quantity_scale_per_extra_player: float = 0.70
## Extra health for each defender after the first. Kept smaller than quantity.
@export var health_scale_per_extra_player: float = 0.12
## Enemies alive at once. The rest of a wave stays in the spawn queue until
## one dies, so a long wave cannot fill the hill in a single tick.
@export var max_live_enemies: int = 16
## How long the shop stays open before the host starts the next wave anyway.
@export var shop_timeout_seconds: float = 45.0
## Extra elite health (up to +40%) and late bonus armor (up to +8). Base HP
## and the wave health table no longer blend through this dial.
@export var enemy_blend: float = 0.30

func depth_scale(y: float) -> float:
	var span := spawn_y - attack_line_y
	if span <= 1.0:
		return 1.0
	var t := clampf((y - attack_line_y) / span, 0.0, 1.0)
	return lerpf(depth_scale_far, depth_scale_near, t)

func walk_center() -> float:
	return (walk_x_min + walk_x_max) * 0.5

## House damage overlay stage from remaining HP.
## >75% -> 0, >50% -> 1, >25% -> 2, otherwise 3.
static func house_damage_stage(hp: float, max_hp: float) -> int:
	var ratio := hp / maxf(max_hp, 1.0)
	if ratio > 0.75:
		return 0
	if ratio > 0.50:
		return 1
	if ratio > 0.25:
		return 2
	return 3


## Where feet should plant for an attacker whose slot is at [param x].
## Inside the porch-step span that is [member house_door_y], so they climb to
## the door. Toward the corners it eases from [member attack_line_y] back to
## [member house_wall_y] so they meet the foundation instead of stopping on
## open grass. The gate, while it stands, still holds them at the step front.
func house_contact_y(x: float) -> float:
	if house_steps_x_max <= house_steps_x_min:
		return house_door_y
	if x >= house_steps_x_min and x <= house_steps_x_max:
		return house_door_y
	var edge := house_steps_x_min if x < house_steps_x_min else house_steps_x_max
	var dist := absf(x - edge)
	# The grass beside the steps is only a little higher than the step front.
	# Reaching the crest too soon leaves the feet hovering over that shoulder.
	var shoulder_span := 72.0
	if dist <= shoulder_span:
		return lerpf(attack_line_y, house_shoulder_y, dist / shoulder_span)
	var t := clampf((dist - shoulder_span) / 110.0, 0.0, 1.0)
	return lerpf(house_shoulder_y, house_wall_y, t)
