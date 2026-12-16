extends Resource
class_name DefenderSkin

## One defender sheet. The frame grid, timing, and grip anchors live in
## defender_anims.json and are shared by every skin.

@export var id: String = ""
@export var display_name: String = ""
@export var sheet: Texture2D
## True draws a second pistol on the shared dual-hand anchor.
## Every other weapon uses the single gun and the support hand.
@export var dual_pistols: bool = false
