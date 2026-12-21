extends Resource
class_name AbilityUpgradeData

## One Armory track for one ability. Three stacks. Each stack adds [member amount]
## fields. The price of the next stack is [member price] times one more than the
## stacks already owned, same as a gun track.

@export var id: String = ""
@export var ability_id: String = ""
@export var display_name: String = ""
@export var effect_text: String = ""
@export var max_stacks: int = 3
@export var price: int = 28
@export var radius: float = 0.0
@export var duration: float = 0.0
@export var damage: float = 0.0
@export var slow: float = 0.0
@export var width: float = 0.0
@export var dps: float = 0.0
@export var pierce: int = 0
## Added once, on the last stack, so the third tier can carry a pierce without
## every tier being a pierce spike.
@export var capstone_pierce: int = 0
@export var damage_mult: float = 0.0
@export var knockback: float = 0.0
@export var stun: float = 0.0
## Added to the house-shield fraction per stack.
@export var shield: float = 0.0
## Added to the held-ward repair per stack.
@export var repair: float = 0.0
## Subtracted from the charge cost per stack.
@export var charge: int = 1
