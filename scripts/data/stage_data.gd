extends Resource
class_name StageData

## One defendable night. Visuals, flavor, and optional wave hooks live here so
## Levels 3+ can be added as another .tres without rewriting the battlefield.

@export var id: String = "northgate"
@export var display_name: String = "Northgate Mansion"
@export var subtitle: String = "Hold the rooftop."
@export var flavor: String = "The Victorian house on the hill. Thirty waves, one shared roof."
@export var card_kicker: String = "Level 1"
## House, Chapel, or another short HUD noun for the shared health bar.
@export var health_label: String = "House"
@export var structure_texture: String = "res://assets/art/mansion_v2.png"
@export var overlay_dir: String = "res://assets/art/house/"
@export var window_glow: String = "window_glow_sheet.png"
@export var lantern_sheet: String = "porch_lantern_sheet.png"
@export var attic_pulse: String = "attic_pulse_sheet.png"
@export var fanlight_glow: String = "door_fanlight_glow.png"
@export var damage_w5_prefix: String = "damage_w5_stage"
@export var damage_w6_prefix: String = "damage_w6_stage"
@export var damage_door_prefix: String = "damage_door_stage"
## Mansion balcony, dormer, and roof rail. Chapel uses a stone gallery instead.
@export var use_mansion_roof: bool = true
@export var roof_deck: String = "res://assets/art/balcony_deck_v2.png"
@export var roof_spill: String = "res://assets/art/attic_light_spill.png"
@export var roof_dormer: String = "res://assets/art/attic_dormer_v2.png"
@export var roof_rail: String = "res://assets/art/roof_rail_v2.png"
@export var sky_top: Color = Color("070914")
@export var sky_mid: Color = Color("141833")
@export var sky_low: Color = Color("2C2154")
@export var hill_crest: Color = Color("3A4742")
@export var hill_mid: Color = Color("27332F")
@export var hill_low: Color = Color("121817")
@export var hill_moon: Color = Color("4C5A56")
@export var crest_wash: Color = Color(0.62, 0.70, 0.72, 1.0)
@export var path_style: String = "dirt"
@export var path_outer: Color = Color(0.20, 0.19, 0.16, 0.16)
@export var path_mid: Color = Color(0.18, 0.16, 0.14, 0.22)
@export var path_inner: Color = Color(0.14, 0.13, 0.11, 0.26)
@export var grass_tip: Color = Color(0.52, 0.60, 0.54, 1.0)
@export var wear_color: Color = Color(0.06, 0.08, 0.07, 1.0)
@export var falloff_color: Color = Color(0.03, 0.04, 0.04, 1.0)
@export var moon_modulate: Color = Color.WHITE
@export var moon_glow: Color = Color(1.0, 0.94, 0.75, 1.0)
@export var ambient_tint: Color = Color.WHITE
@export var wisp_tint: Color = Color(0.56, 0.60, 0.74, 1.0)
@export var star_tint: Color = Color(1.0, 1.0, 0.92, 1.0)
## mansion trees, cemetery dead trees plus headstones, orchard weeping trees,
## or clocktower gnarled trees plus graveyard props.
@export var prop_layout: String = "mansion"
@export var gate_style: String = "mansion"
## Empty or "center" keeps the shared 25/25/50 lane mix. "flank" sends more
## bodies up the side cemetery gates.
@export var spawn_style: String = "center"
## Empty keeps the shared Level 1/Level 2 wave folder. A path loads that night's tables.
@export var wave_dir: String = ""
@export var window_frames: Array[Rect2] = []
@export var survivor_frames: Array[Rect2] = []
@export var survivor_glass: Array[Rect2] = []
## Optional combat hooks. 1.0 leaves the authored 30-wave tables alone.
@export var wave_health_mult: float = 1.0
@export var wave_speed_mult: float = 1.0
@export var house_max_hp_mult: float = 1.0
