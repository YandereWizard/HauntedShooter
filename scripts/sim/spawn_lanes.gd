extends RefCounted
class_name SpawnLanes

## Feet start just below the 1920×1080 frame, and the side lanes start just
## outside it, so a body walks into view instead of appearing whole.
## The climb itself stays in the simulation: y decreases every step, and x
## only eases toward the porch. Nobody walks sideways along the roof.

const VIEW_W := 1920.0
const VIEW_H := 1080.0
## Tall enough that a heavy's head is still below the frame. Shorter types
## start a little further down, which keeps one spawn line for every lane.
const FEET_Y := 1272.0
const LEFT_X := -78.0
const RIGHT_X := 1998.0

static func pick(config: MatchConfig, rng: RandomNumberGenerator, enemies: Array) -> Vector2:
	# 0 left, 1 right, 2 and 3 the old center band. Center stays the common path.
	var lane := rng.randi_range(0, 3)
	var chosen := _x_for(config, rng, lane)
	for _attempt in 6:
		var candidate := _x_for(config, rng, lane)
		var clear := true
		for enemy in enemies:
			if absf(enemy.x - candidate) < 64.0 and absf(enemy.y - FEET_Y) < 70.0:
				clear = false
				break
		chosen = candidate
		if clear:
			break
	return Vector2(chosen, FEET_Y)


static func _x_for(config: MatchConfig, rng: RandomNumberGenerator, lane: int) -> float:
	if lane == 0:
		return rng.randf_range(LEFT_X - 28.0, LEFT_X)
	if lane == 1:
		return rng.randf_range(RIGHT_X, RIGHT_X + 28.0)
	return rng.randf_range(config.spawn_x_min, config.spawn_x_max)


## True once any of the body can be inside the frame. Off-screen spawns are
## not targets, so the defender does not fire at an empty bottom edge.
static func engageable(enemy: EnemyState, radius: float, height: float) -> bool:
	if enemy == null or enemy.hp <= 0.0:
		return false
	var head := enemy.y - height
	if head > VIEW_H + 2.0:
		return false
	if enemy.x + radius < -4.0:
		return false
	if enemy.x - radius > VIEW_W + 4.0:
		return false
	return true
