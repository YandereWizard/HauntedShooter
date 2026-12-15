extends Resource
class_name WeaponData

## Fixed stats for one gun. Firing is automatic; there is no manual trigger.

@export var id: String = ""
@export var display_name: String = ""
@export var damage: float = 10.0
## Close-range fire rate. Far targets use [member far_rate_scale].
@export var shots_per_second: float = 2.55
## 0 uses the shared 33% slowdown at the far spawn. A long gun can stay higher.
@export var far_rate_scale: float = 0.0
@export var projectile_speed: float = 720.0
## How far a bullet travels before it drops. 0 keeps the old lifetime-only limit.
@export var max_range: float = 0.0
## Rounds in the gun before an automatic reload. 0 means the magazine never runs dry.
@export var magazine_size: int = 8
## Seconds to fill the magazine. Reserve ammo is unlimited.
@export var reload_seconds: float = 1.9
## With no target, a partial magazine starts reloading after this long.
@export var idle_reload_seconds: float = 2.0
## Extra enemies this bullet passes through before upgrades. 0 hits one body.
@export var base_pierce: int = 0
## Random aim error in degrees. 0 is a straight shot.
@export var spread_degrees: float = 0.0
## Coin price in the shop. 0 means it is not sold.
@export var shop_price: int = 0
## Keyboard slot. 1, 2, and 3 equip that gun when it is owned.
@export var slot: int = 1
## Added to the shared muzzle x so a longer barrel flashes at the muzzle.
@export var muzzle_forward: float = 0.0
## 0 uses the shared muzzle height. Otherwise the fraction of body height.
@export var muzzle_height_frac: float = 0.0
@export var shot_sound: String = "shot"
@export var flash_style: String = "pistol"
