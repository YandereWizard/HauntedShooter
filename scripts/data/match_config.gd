extends Resource
class_name MatchConfig

## Tunable match and layout values for the 1920x1080 battlefield.
## Positions are pixels in that design resolution. The player walks the porch;
## enemies spawn along the bottom and stop on [member attack_line_y].

@export var house_max_hp: float = 580.0
@export var prep_seconds: float = 4.0
@export var priority_seconds: float = 1.0
@export var player_move_speed: float = 560.0
@export var player_height: float = 110.0
@export var player_feet_y: float = 602.0
@export var porch_x_min: float = 860.0
@export var porch_x_max: float = 1200.0
@export var attack_line_y: float = 688.0
@export var spawn_y: float = 1050.0
@export var spawn_x_min: float = 320.0
@export var spawn_x_max: float = 1600.0
## Scale of an enemy standing on the attack line (farther from the camera).
@export var depth_scale_far: float = 0.9
## Scale of an enemy at the bottom of the screen (closer to the camera).
@export var depth_scale_near: float = 1.28
@export var starting_weapon_id: String = "starter_rifle"
@export var projectile_hit_radius: float = 12.0
@export var muzzle_x: float = 24.0
## Fraction of player height from the feet up to the gun muzzle.
@export var muzzle_height_frac: float = 0.46
@export var mansion_center_x: float = 980.0
@export var mansion_bottom_y: float = 652.0
@export var mansion_display_height: float = 560.0
@export var moon_x: float = 250.0
@export var moon_y: float = 300.0
@export var moon_display_height: float = 280.0

func depth_scale(y: float) -> float:
	var span := spawn_y - attack_line_y
	if span <= 1.0:
		return 1.0
	var t := clampf((y - attack_line_y) / span, 0.0, 1.0)
	return lerpf(depth_scale_far, depth_scale_near, t)

func porch_center() -> float:
	return (porch_x_min + porch_x_max) * 0.5
