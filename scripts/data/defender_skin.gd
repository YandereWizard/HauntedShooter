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
## True draws this skin's own sheet in a match. P1-P4 stay on the default rig.
@export var sheet_body: bool = false
## True drives the modular GothRig-style IK body. Sister Agnes and Barnaby Wick
## use this for every catalog gun.
@export var modular_rig: bool = false
