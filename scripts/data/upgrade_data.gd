extends Resource
class_name UpgradeData

## One character upgrade. These apply no matter which weapon is equipped.
## Weapon upgrades are a separate set and are not part of this pool.

enum Stat {
	DAMAGE,
	FIRE_RATE,
	CRIT_CHANCE,
	CRIT_DAMAGE,
	PIERCE,
	PROJECTILE_SPEED,
	MOVE_SPEED,
	REPAIR,
	MAX_HP,
	XP_GAIN,
	RELOAD_SPEED,
}

@export var id: String = ""
@export var display_name: String = ""
## What one more stack does, shown on the card.
@export var effect_text: String = ""
## Glyph drawn on the card. Matches the upgrade id.
@export var icon: String = ""
@export var max_stacks: int = 5
@export var stat: Stat = Stat.DAMAGE
## Added once per stack. Percents are fractions (0.12 = +12%). Pierce is a count.
@export var amount: float = 0.0
