extends Resource
class_name DefenseData

## A shared structure. Anyone can buy it once, then anyone can pay to repair it.

@export var id: String = ""
@export var display_name: String = ""
@export var blurb: String = ""
@export var max_hp: float = 200.0
@export var price: int = 40
## Coins charged per hit point restored.
@export var repair_per_hp: float = 0.08
