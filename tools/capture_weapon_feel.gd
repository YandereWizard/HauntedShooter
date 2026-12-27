extends Node

## Stills for muzzle/shell juice and the Firing Gallery.
##   godot --path . --resolution 1920x1080 res://tools/capture_weapon_feel.tscn

const ARTIFACTS := "/opt/cursor/artifacts"
const DOCS := "res://docs/screenshots"


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOCS))
	await _capture_juice()
	await _capture_gallery()
	print("WEAPON_FEEL_CAPTURE_DONE")
	get_tree().quit(0)


func _capture_juice() -> void:
	Net.play_survivor = false
	Net.solo_skin = 4
	var packed := load("res://scenes/battlefield.tscn") as PackedScene
	var field := packed.instantiate()
	add_child(field)
	await get_tree().process_frame
	await get_tree().process_frame
	field.sim.sandbox_unlock_all = true
	field.sim.command_pick(field.sim.players[0].id, "flask")
	field.sim.command_pick_ready(field.sim.players[0].id)
	for _i in 16:
		await get_tree().process_frame
	var player: PlayerState = field.sim.players[0]
	player.owned_weapons = ["starter_pistol", "rifle", "tesla", "cuckoo"]
	player.take_gun("rifle")
	player.ammo = 6
	player.ammo_by_gun["rifle"] = 6
	field.sim.phase = GameSimulation.Phase.COMBAT
	field.sim.spawn_queue.clear()
	field.sim.enemies.clear()
	var muzzle: Vector2 = field.sim.muzzle_position(player)
	for i in 3:
		var foe := EnemyState.new()
		foe.id = i + 1
		foe.type_id = "regular_zombie"
		foe.x = muzzle.x + float(i - 1) * 36.0
		foe.y = field.sim.config.attack_line_y + 140.0 + float(i) * 36.0
		foe.slot_x = foe.x
		foe.hp = 400.0
		foe.stun_left = 8.0
		field.sim.enemies.append(foe)
	for _i in 90:
		await get_tree().process_frame
		if field._fx != null and field._fx.flash_count() > 0 and field._fx.shell_count() > 0 and player.reload_left <= 0.0:
			field._fx.pin_muzzles = true
			break
	for _i in 8:
		await get_tree().process_frame
	await _save_both("weapon_juice_muzzle_shells_qa")
	field.queue_free()
	Net.play_survivor = false
	Net.solo_skin = 0
	await get_tree().process_frame


func _capture_gallery() -> void:
	var packed := load("res://scenes/firing_gallery.tscn") as PackedScene
	var gallery := packed.instantiate()
	add_child(gallery)
	for _i in 20:
		await get_tree().process_frame
	Net.set_testing(true)
	if gallery.has_method("_equip"):
		gallery._equip("cuckoo")
	for _i in 48:
		await get_tree().process_frame
	await _save_both("weapon_firing_gallery_qa")
	gallery.queue_free()


func _save_both(stem: String) -> void:
	await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if image == null:
		push_error("viewport capture failed")
		return
	image.save_png("%s/%s.png" % [ARTIFACTS, stem])
	image.save_png("%s/%s.png" % [ProjectSettings.globalize_path(DOCS), stem])
