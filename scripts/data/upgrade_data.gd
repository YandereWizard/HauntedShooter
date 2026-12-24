extends Resource
class_name UpgradeData

## One level-up card. An empty [member requires_weapon] applies with any gun.
## A card that names a gun is offered, and applies, only while that gun is out.
## Coin upgrades for a gun are a separate set and are not part of this pool.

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
	SPREAD,
	MAGAZINE,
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
## Spread is degrees and is negative when the cone gets tighter.
@export var amount: float = 0.0
## Empty means any gun. Otherwise the card is offered only while that gun is out,
## and the stack applies only while that gun is out.
@export var requires_weapon: String = ""
## fundamental, tactic, or calling. Empty is treated as fundamental.
@export var kind: String = "fundamental"
## Calling this card belongs to. Empty for tactics and fundamentals.
@export var calling_id: String = ""
