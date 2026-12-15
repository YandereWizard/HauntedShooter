extends Resource
class_name WeaponData

## Fixed stats for one gun. Firing is automatic; there is no manual trigger.

@export var id: String = ""
@export var display_name: String = ""
@export var damage: float = 10.0
@export var shots_per_second: float = 6.0
@export var projectile_speed: float = 900.0
