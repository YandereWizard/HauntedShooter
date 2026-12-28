extends Resource
class_name EnemyData

## Gameplay stats for one enemy type. Art is selected separately by [member id].

@export var id: String = ""
@export var display_name: String = ""
@export var max_health: float = 30.0
## Extra shell health. While this is above zero the body is not damaged.
## The Rindwalker uses 80 rind on top of 70 body health.
@export var rind_health: float = 0.0
@export var move_speed: float = 40.0
@export var attack_damage: float = 8.0
@export var attack_interval: float = 1.0
@export var attack_windup: float = 0.4
## How far down the hill from the house front this enemy can stop and still
## attack. 0 means it has to reach the wall or the porch. A ranged type sets
## this above 0 and keeps the same damage, interval, and windup fields.
@export var attack_range: float = 0.0
## World height in pixels at depth scale 1. The view uses the same value.
@export var body_height: float = 100.0
## Horizontal hit radius in pixels at depth scale 1.
@export var body_radius: float = 22.0
## Team XP granted when this enemy is killed.
@export var xp_reward: float = 8.0
## Coins paid to the defender whose bullet landed the kill.
@export var coin_reward: int = 1
## Ghosts and other spirits. The silver revolver reads this for bonus damage.
@export var is_spirit: bool = false
## Boss bodies cue the battle theme while any of them are still standing.
@export var is_boss: bool = false
## Fraction of gun damage removed. Armor-piercing ranks ignore part of this.
## 0.30 means the hit deals 70% until a specialization punches through.
@export var armor: float = 0.0
## Extra plate on the porch-facing half. Crits and heavy guns punch through.
## The Gargoyle Brute uses this so a frontal SMG spray is the wrong answer.
@export var front_armor: float = 0.0
## The body is drawn above its shadow. The shadow stays on the hill.
@export var floats: bool = false
