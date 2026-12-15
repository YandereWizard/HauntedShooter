extends Resource
class_name WeaponData

## Fixed stats for one gun. Firing is automatic; there is no manual trigger.

@export var id: String = ""
@export var display_name: String = ""
@export var damage: float = 10.0
## Close-range fire rate. A target at the far spawn is 33% slower.
@export var shots_per_second: float = 2.85
@export var projectile_speed: float = 720.0
## How far a bullet travels before it drops. 0 keeps the old lifetime-only limit.
@export var max_range: float = 0.0
## Rounds in the gun before an automatic reload. 0 means the magazine never runs dry.
@export var magazine_size: int = 8
## Seconds to fill the magazine. Reserve ammo is unlimited.
@export var reload_seconds: float = 1.9
## With no target, a partial magazine starts reloading after this long.
@export var idle_reload_seconds: float = 2.0
