extends Resource
class_name WeaponUpgradeData

## A coin upgrade for one gun. These are bought in the shop. They are not
## character cards, and a stack only changes the gun named by [member weapon_id].

enum Effect { DAMAGE, FIRE_RATE, MAGAZINE, RELOAD, PIERCE, SPREAD }

@export var id: String = ""
@export var weapon_id: String = ""
@export var display_name: String = ""
@export var effect_text: String = ""
@export var max_stacks: int = 3
@export var effect: Effect = Effect.DAMAGE
## Added once per stack. Percents are fractions. Pierce is a count.
## Spread is degrees and is negative when the pattern gets tighter.
@export var amount: float = 0.0
## Coin price of the first stack. The next stack costs twice this, then three times.
@export var price: int = 12
