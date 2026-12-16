extends Resource
class_name WeaponData

## Fixed stats for one gun. Firing is automatic; there is no manual trigger.

@export var id: String = ""
## Pose family. The sheets, grips, and the full list live in hold_types.json.
@export var hold_type: String = ""
@export var display_name: String = ""
@export var damage: float = 10.0
## Close-range fire rate. Far targets use [member far_rate_scale].
@export var shots_per_second: float = 2.55
## 0 uses the shared 33% slowdown at the far spawn. A long gun can stay higher.
@export var far_rate_scale: float = 0.0
## Seconds added to the far shot interval, on top of [member far_rate_scale].
## 0 keeps the rate-scale blend. Fire-rate bonuses divide the blended interval.
@export var far_interval_penalty: float = 0.0
@export var projectile_speed: float = 720.0
## How far a bullet travels before it drops. 0 keeps the old lifetime-only limit.
@export var max_range: float = 0.0
## Rounds in the gun before an automatic reload. 0 means the magazine never runs dry.
@export var magazine_size: int = 8
## Seconds to fill the magazine. Reserve ammo is unlimited.
@export var reload_seconds: float = 2.3
## With no target, a partial magazine starts reloading after this long.
@export var idle_reload_seconds: float = 2.0
## Extra enemies this bullet passes through before upgrades. 0 hits one body.
@export var base_pierce: int = 0
## First-shot cone half-angle, in degrees, against a target at the house.
## The shot is uniform inside this cone. Close bodies are wider than it, so they hit.
@export var spread_degrees: float = 0.0
## Cone half-angle at the far spawn. 0 keeps [member spread_degrees] at every distance.
@export var spread_far_degrees: float = 0.0
## Degrees added to the cone after each shot. Sustained fire opens the pattern.
@export var bloom_per_shot: float = 0.0
## Highest bloom, in degrees, added on top of the distance cone.
@export var bloom_max: float = 0.0
## Bloom degrees shed per second while this gun is not firing.
@export var bloom_recover: float = 0.0
## When false, a far target uses the close fire rate. The cone is the range tax.
@export var range_slowdown: bool = true
## Coin price in the shop. 0 means it is not sold.
@export var shop_price: int = 0
## Weight when the shop draws today's gun offers. 0 is treated as 1.
## A higher weight is more likely to be one of the three cards.
@export var offer_weight: float = 1.0
## Shop list order. The pistol, rifle, and SMG are 1, 2, and 3.
## A defender carries two of these, chosen in the armory, not by this number.
@export var slot: int = 1
## Added to the shared muzzle x so a longer barrel flashes at the muzzle.
@export var muzzle_forward: float = 0.0
## 0 uses the shared muzzle height. Otherwise the fraction of body height.
@export var muzzle_height_frac: float = 0.0
@export var shot_sound: String = "shot"
@export var flash_style: String = "pistol"
## 0 is always for sale. A later wave lists the gun as locked until that wave number.
@export var unlock_wave: int = 0
## Coins to clear a chosen upgrade path and refund half of what that path cost.
## 0 means the gun has no respec.
@export var respec_price: int = 0
## Extra line in the shop and the Weapons page. Empty keeps the generated stats.
@export var tagline: String = ""
