extends RefCounted
class_name DefenseLayout

## Shared fence placement. The simulation stops enemies on this line and the
## view draws the wrought-iron fence on the same span, so the two cannot drift.

const GATE_DEPTH := 58.0
const GATE_HEIGHT := 108.0
## Front fence runs past the turret and the right wall, then returns up the sides.
const FENCE_LEFT := 648.0
const FENCE_RIGHT := 1312.0
const FENCE_HEIGHT := 92.0

static func gate_left(config: MatchConfig) -> float:
	return config.house_steps_x_min - 46.0


static func gate_right(config: MatchConfig) -> float:
	return config.house_steps_x_max + 46.0


static func gate_feet_y(config: MatchConfig) -> float:
	return config.attack_line_y + GATE_DEPTH


static func fence_left(_config: MatchConfig) -> float:
	return FENCE_LEFT


static func fence_right(_config: MatchConfig) -> float:
	return FENCE_RIGHT


## Where an attacker stands while the fence is up. The whole front span holds
## them, so a flanker stops at the side wing instead of walking through it.
static func gate_goal(config: MatchConfig, slot_x: float, attack_range: float) -> Vector2:
	var x := clampf(slot_x, fence_left(config), fence_right(config))
	var y := gate_feet_y(config) + maxf(attack_range, 0.0)
	return Vector2(x, minf(y, config.spawn_y - 4.0))
