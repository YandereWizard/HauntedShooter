extends Control
class_name WeaponFoundryPreview

## Live comic preview of the defender, the gun in hand, and fitted mods.

const Art := preload("res://scripts/weapon_foundry/weapon_foundry_art.gd")
const Catalog := preload("res://scripts/weapon_foundry/weapon_foundry_catalog.gd")

var weapon_id := Catalog.STARTING_WEAPON
var mods: Dictionary = Catalog.empty_mods()
var shout := ""
var shout_hold := false
var hero := false

var _time := 0.0
var _shout_timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(420, 460)


func _process(delta: float) -> void:
	_time += delta
	if _shout_timer > 0.0 and not shout_hold:
		_shout_timer -= delta
		if _shout_timer <= 0.0:
			shout = ""
	queue_redraw()


func show_loadout(next_weapon: String, next_mods: Dictionary) -> void:
	weapon_id = next_weapon if Catalog.has_weapon(next_weapon) else Catalog.STARTING_WEAPON
	mods = Catalog.empty_mods()
	for slot_id in Catalog.SLOT_IDS:
		mods[slot_id] = Catalog.clamp_rank(int(next_mods.get(slot_id, 0)))
	queue_redraw()


func pop_shout(text: String) -> void:
	shout = text
	_shout_timer = 0.85
	queue_redraw()


func metrics() -> Dictionary:
	var character_height := minf(size.y * 0.62, Art.CHARACTER_HEIGHT * (size.y / 420.0))
	character_height = maxf(character_height, 168.0)
	return Art.preview_metrics(character_height, weapon_id)


func _draw() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return
	Art.draw_preview(self, size, weapon_id, mods, _time, shout, hero)
