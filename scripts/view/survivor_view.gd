extends Node2D

## Neighbours drawn inside the upper windows. The sprite is clipped to the
## glass, so the frame stays visible around it. They paint in front of the
## boards, and an occupied window is left unplanked.

var sim: GameSimulation
var _idle: Texture2D
var _shoot: Texture2D

## Above the boards (z 3) and behind tracers (z 3000) and muzzle flashes.
const LAYER_Z := 4

func setup(art: Dictionary) -> void:
	var idle: Array = art.get("idle", [])
	var attack: Array = art.get("attack", [])
	if not idle.is_empty():
		_idle = idle[0]
	if not attack.is_empty():
		_shoot = attack[0]
	z_as_relative = false
	z_index = LAYER_Z


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	for survivor in sim.survivors:
		if not survivor.owned:
			continue
		_draw_one(survivor)


func _draw_one(survivor: SurvivorState) -> void:
	var shooting := false
	if sim.phase == GameSimulation.Phase.COMBAT and survivor.reload_left <= 0.0:
		shooting = sim.survivor_target(survivor) != null
	var tex := _shoot if shooting and _shoot != null else _idle
	if tex == null:
		return
	var tex_size := Vector2(tex.get_width(), tex.get_height())
	var dest := SurvivorLayout.sprite_dest(sim.config, survivor.slot, tex_size)
	var visible := SurvivorLayout.visible_sprite(sim.config, survivor.slot, tex_size)
	if visible.size.x < 1.0 or visible.size.y < 1.0:
		return
	var scale := SurvivorLayout.sprite_scale(tex_size.y)
	var src := Rect2(
		(visible.position.x - dest.position.x) / scale,
		(visible.position.y - dest.position.y) / scale,
		visible.size.x / scale,
		visible.size.y / scale
	)
	draw_texture_rect_region(tex, visible, src)
