extends Resource
class_name WeaponUpgradeData

## A rank for one gun. The level-up screen grants these. They are not
## character cards, and a stack only changes the gun named by [member weapon_id].
## The shop command can still grant one so older tests can set a rank directly.

enum Effect { DAMAGE, FIRE_RATE, MAGAZINE, RELOAD, PIERCE, SPREAD, ACCURACY, SPECIAL }

@export var id: String = ""
@export var weapon_id: String = ""
@export var display_name: String = ""
@export var effect_text: String = ""
@export var max_stacks: int = 3
@export var effect: Effect = Effect.DAMAGE
## Added once per stack. Percents are fractions. Pierce is a count.
## Spread is degrees and is negative when the pattern gets tighter.
## Accuracy is degrees removed from the close and far cones (positive is tighter).
@export var amount: float = 0.0
## Accuracy only. Degrees removed from bloom per shot, per stack.
@export var bloom_amount: float = 0.0
## Accuracy only. Degrees removed from the bloom cap, per stack.
@export var bloom_cap_amount: float = 0.0
## Accuracy only. Extra bloom recovery, in degrees per second, per stack.
@export var recovery_amount: float = 0.0
## Coin price of the first stack. The next stack costs twice this, then three times.
@export var price: int = 12
## Empty means a flat track any owner of the gun can buy.
## The first rank bought on a path locks that gun to [member path_id].
@export var path_id: String = ""
## Title shared by every rank of [member path_id]. The Armory and the Weapons page show it.
@export var path_name: String = ""
## 1-based step along the path. Rank N requires some rank N-1 purchase on this path.
@export var path_rank: int = 0
## Ranks that share a fork are one choice. Buying one locks the others until a respec.
@export var fork_id: String = ""
## Key the gun's own rules read. Flat tracks leave this empty and use [member effect].
@export var behavior: String = ""
## Wave this rank becomes legal. 0 means no extra gate.
@export var wave_gate: int = 0
## True when this rank is the shop-forged Masterwork, not a level-up card.
@export var is_masterwork: bool = false
## Rank 3 Keystone: also grants +15% gun damage.
@export var keystone: bool = false
