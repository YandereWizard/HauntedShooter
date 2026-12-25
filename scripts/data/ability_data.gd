extends Resource
class_name AbilityData

## One active ability. A defender equips exactly one. The numbers here are the
## base, before Armory tiers.

@export var id: String = ""
@export var display_name: String = ""
@export var short_name: String = ""
@export var blurb: String = ""
## Kill-points to fill the meter. A heavy is worth two, anything else one.
@export var charge_cost: int = 18
@export var duration: float = 0.0
@export var damage: float = 0.0
@export var radius: float = 0.0
## Fraction of move speed removed. 0.40 is a 40% slow.
@export var slow: float = 0.0
## Full width of a salt line, in pixels.
@export var width: float = 0.0
@export var dps: float = 0.0
@export var pierce: int = 0
@export var damage_mult: float = 1.0
@export var knockback: float = 0.0
@export var stun: float = 0.0
## Fraction of house max HP granted as a temporary absorb shield.
@export var shield: float = 0.0
## House HP restored if the ward expires with shield still remaining.
@export var repair: float = 0.0
@export var flight: float = 0.5
@export var arc: float = 90.0
@export var sound: String = ""
## Lingering holy-water puddle after the splash. 0 keeps the old splash-only flask.
@export var puddle_radius: float = 0.0
@export var puddle_duration: float = 0.0
## Extra damage taken while Consecrated. 0.22 is +22%.
@export var taken: float = 0.0
@export var taken_time: float = 0.0
