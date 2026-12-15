extends Node2D

## Neighbours drawn inside the upper windows. The sprite is clipped to the
## glass, so the frame and the sill (part of the mansion art) stay in front.

var sim: GameSimulation
var _idle: Texture2D
var _shoot: Texture2D

func setup(art: Dictionary) -> void:
	var idle: Array = art.get("idle", [])
	var attack: Array = art.get("attack", [])
	if not idle.is_empty():
		_idle = idle[0]
	if not attack.is_empty():
		_shoot = attack[0]
	z_as_relative = false
	# In front of the mansion (z 0) and behind the window boards (z 3).
	z_index = 2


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
	var glass := SurvivorLayout.glass_world(sim.config, survivor.slot)
	var shooting := false
	if sim.phase == GameSimulation.Phase.COMBAT and survivor.reload_left <= 0.0:
		shooting = sim.survivor_target(survivor) != null
	var tex := _shoot if shooting and _shoot != null else _idle
	if tex == null:
		return
	var feet := SurvivorLayout.feet_position(sim.config, survivor.slot)
	var scale := SurvivorLayout.BODY_HEIGHT / float(tex.get_height())
	var dest_w := float(tex.get_width()) * scale
	var dest_h := float(tex.get_height()) * scale
	var dest := Rect2(feet.x - dest_w * 0.5, feet.y - dest_h, dest_w, dest_h)
	var visible := dest.intersection(glass)
	if visible.size.x < 1.0 or visible.size.y < 1.0:
		return
	var src := Rect2(
		(visible.position.x - dest.position.x) / scale,
		(visible.position.y - dest.position.y) / scale,
		visible.size.x / scale,
		visible.size.y / scale
	)
	draw_texture_rect_region(tex, visible, src)
