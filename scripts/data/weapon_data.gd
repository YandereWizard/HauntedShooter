extends Resource
class_name WeaponData

## Fixed stats for one gun. Firing is automatic; there is no manual trigger.

@export var id: String = ""
@export var display_name: String = ""
@export var damage: float = 10.0
@export var shots_per_second: float = 6.0
@export var projectile_speed: float = 900.0
## How far a bullet travels before it drops. 0 keeps the old lifetime-only limit.
@export var max_range: float = 0.0
