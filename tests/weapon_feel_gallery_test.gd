extends SceneTree

## New wacky guns, muzzle/shell pooling, and the Firing Gallery scene.
##   godot --headless --path . -s res://tests/weapon_feel_gallery_test.gd

const STEP := 1.0 / 60.0
const GalleryScript := preload("res://scripts/view/firing_gallery.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var checks := [
		["catalog", _check_catalog(db)],
		["cuckoo", _check_cuckoo(db)],
		["vacuum", _check_vacuum(db)],
		["juice", _check_juice()],
		["gallery", await _check_gallery()],
	]
	var failed := false
	for row in checks:
		var message := str(row[1])
		if message != "":
			push_error(message)
			print("FAIL ", row[0], ": ", message)
			failed = true
		else:
			print("PASS ", row[0])
	if failed:
		quit(1)
		return
	print("WEAPON FEEL GALLERY PASS")
	quit(0)


func _fresh(db: ContentDB) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 5, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	sim.wave_index = 20
	sim.sandbox_unlock_all = true
	return sim


func _arm(sim: GameSimulation, weapon_id: String) -> PlayerState:
	var player := sim.players[0]
	player.owned_weapons = ["starter_pistol", weapon_id]
	player.take_gun(weapon_id)
	var weapon: WeaponData = sim.weapons[weapon_id]
	player.ammo = WackyGuns.magazine_size(sim, player, weapon)
	player.ammo_by_gun[weapon_id] = player.ammo
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.swap_left = 0.0
	return player


func _plant(sim: GameSimulation, id: int, type_id: String, x: float, y: float, hp: float = 400.0) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.slot_x = x
	foe.hp = hp
	sim.enemies.append(foe)
	sim.next_enemy_id = maxi(sim.next_enemy_id, id + 1)
	return foe


func _check_catalog(db: ContentDB) -> String:
	for id in ["cuckoo", "vacuum"]:
		var data: WeaponData = db.weapons.get(id)
		if data == null:
			return "%s missing from the catalog" % id
		if data.hold_type != "smg" or data.respec_price != 25:
			return "%s hold or respec drifted" % id
		if RunRules.path_rank_count(id) != 5:
			return "%s is not a 5-rank path" % id
		if not WackyGuns.is_wacky(id):
			return "%s is not marked wacky" % id
		if WeaponIcons.texture(id) == null:
			return "%s icon did not load" % id
		if HoldBank.gun_spec(id).is_empty():
			return "%s hold gun spec missing" % id
		if HoldBank.gun_texture_for(id) == null:
			return "%s gun sheet did not load" % id
		for rank in range(1, 6):
			if db.weapon_upgrades.get("%s_r%d" % [id, rank]) == null:
				return "%s rank %d missing" % [id, rank]
	if MetaProgression.WEAPON_ORDER.size() != 16:
		return "weapon order should list 16 guns"
	if not MetaProgression.WEAPON_ORDER.has("cuckoo") or not MetaProgression.WEAPON_ORDER.has("vacuum"):
		return "weapon order missed a new wacky gun"
	return ""


func _check_cuckoo(db: ContentDB) -> String:
	var sim := _fresh(db)
	var player := _arm(sim, "cuckoo")
	var muzzle := sim.muzzle_position(player)
	_plant(sim, 1, "regular_zombie", muzzle.x, muzzle.y + 220.0, 400.0)
	_plant(sim, 2, "regular_zombie", muzzle.x + 40.0, muzzle.y + 260.0, 400.0)
	var before := sim.enemies[0].hp
	for _i in 90:
		sim.tick(STEP)
		if sim.enemies[0].hp < before:
			break
	if sim.wacky_state.get("gears", []).is_empty() and sim.enemies[0].hp >= before:
		return "cuckoo never fired a gear"
	if player.stat_shots <= 0:
		return "cuckoo did not count a shot"
	return ""


func _check_vacuum(db: ContentDB) -> String:
	var sim := _fresh(db)
	var player := _arm(sim, "vacuum")
	var muzzle := sim.muzzle_position(player)
	var foe := _plant(sim, 1, "regular_zombie", muzzle.x + 8.0, sim.config.attack_line_y + 36.0, 400.0)
	var start := Vector2(foe.x, foe.y)
	for _i in 90:
		sim.tick(STEP)
		if foe.hp < 400.0:
			break
	if foe.hp >= 400.0:
		return "vacuum did not damage the dummy"
	if Vector2(foe.x, foe.y).distance_to(start) < 1.0 and player.stat_shots <= 0:
		return "vacuum neither moved nor fired"
	if player.stat_shots <= 0:
		return "vacuum did not count a shot"
	return ""


func _check_juice() -> String:
	var fx = load("res://scripts/view/fx_layer.gd").new()
	root.add_child(fx)
	fx.muzzle(Vector2(960, 140), Vector2.DOWN, "pistol")
	fx.muzzle(Vector2(960, 140), Vector2.DOWN, "shotgun")
	fx.muzzle(Vector2(960, 140), Vector2.DOWN, "tesla")
	fx.muzzle(Vector2(960, 140), Vector2.DOWN, "cuckoo")
	if fx.flash_count() < 4:
		fx.queue_free()
		return "muzzle flashes did not pool"
	for i in 8:
		fx.eject_shell(Vector2(960, 140), Vector2.DOWN, "starter_pistol")
		fx.eject_shell(Vector2(960, 140), Vector2.DOWN, "shotgun")
	if fx.shell_count() < 8:
		fx.queue_free()
		return "shell casings did not pool"
	fx.eject_shell(Vector2(960, 140), Vector2.DOWN, "tesla")
	if fx.shell_count() > WeaponJuice.SHELL_CAP:
		fx.queue_free()
		return "shell pool grew past the cap"
	for _i in 20:
		fx._tick_shells(STEP)
	if WeaponJuice.camera_kick("smg") >= WeaponJuice.camera_kick("shotgun"):
		fx.queue_free()
		return "shotgun camera kick should outweigh the SMG"
	if WeaponJuice.recoil_scale("rifle") <= WeaponJuice.recoil_scale("starter_pistol"):
		fx.queue_free()
		return "rifle recoil should outweigh the pistol"
	fx.queue_free()
	return ""


func _check_gallery() -> String:
	var packed := load("res://scenes/firing_gallery.tscn") as PackedScene
	if packed == null:
		return "firing gallery scene missing"
	var gallery = packed.instantiate()
	root.add_child(gallery)
	await process_frame
	await process_frame
	await process_frame
	if gallery.sim == null:
		gallery.queue_free()
		return "firing gallery did not load a simulation"
	if gallery._ids.size() != 16:
		gallery.queue_free()
		return "gallery listed %d guns" % gallery._ids.size()
	gallery._equip("cuckoo")
	if gallery.sim.players[0].weapon_id != "cuckoo":
		gallery.queue_free()
		return "gallery did not swap to the cuckoo"
	gallery.fire_once()
	for _i in 40:
		gallery.fire_once()
	if not gallery.fired and gallery.sim.players[0].stat_shots <= 0:
		gallery.queue_free()
		return "gallery cuckoo never fired"
	gallery._equip("vacuum")
	for _i in 40:
		gallery.fire_once()
	if gallery.sim.players[0].weapon_id != "vacuum":
		gallery.queue_free()
		return "gallery did not swap to the vacuum"
	gallery.queue_free()
	return ""
