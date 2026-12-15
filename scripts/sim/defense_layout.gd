extends RefCounted
class_name DefenseLayout

## Shared gate placement. The simulation stops enemies on this line and the
## view draws the gate on the same span, so the two cannot drift apart.

const GATE_DEPTH := 58.0
const GATE_HEIGHT := 108.0

static func gate_left(config: MatchConfig) -> float:
	return config.house_steps_x_min - 46.0


static func gate_right(config: MatchConfig) -> float:
	return config.house_steps_x_max + 46.0


static func gate_feet_y(config: MatchConfig) -> float:
	return config.attack_line_y + GATE_DEPTH


static func gate_goal(config: MatchConfig, slot_x: float, attack_range: float) -> Vector2:
	var x := clampf(slot_x, gate_left(config), gate_right(config))
	var y := gate_feet_y(config) + maxf(attack_range, 0.0)
	return Vector2(x, minf(y, config.spawn_y - 4.0))
