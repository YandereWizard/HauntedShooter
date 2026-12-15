extends Resource
class_name MatchConfig

## Tunable match and layout values for the 1920x1080 battlefield.
## Positions are pixels in that design resolution. Defenders walk the rooftop
## deck; enemies spawn along the bottom and stop on [member attack_line_y].

@export var house_max_hp: float = 580.0
@export var prep_seconds: float = 4.0
@export var priority_seconds: float = 1.0
@export var player_move_speed: float = 560.0
@export var player_height: float = 112.0
## Boot soles on the deck, behind the front rail. Kept above the railing's bottom edge.
@export var player_feet_y: float = 298.0
## Walk lane along the deck, inset so a defender's body stays on the planks.
## About 500px, enough for four defenders.
@export var walk_x_min: float = 846.0
@export var walk_x_max: float = 1354.0
@export var attack_line_y: float = 688.0
@export var spawn_y: float = 1050.0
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
@export var mansion_bottom_y: float = 676.0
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

func walk_center() -> float:
	return (walk_x_min + walk_x_max) * 0.5
