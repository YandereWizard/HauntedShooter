extends SceneTree

## Upgraded flask, prayer, salt, and spectral.
##   godot --headless --path . -s res://tests/ability_upgrade_test.gd

const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_flask(db)
	if message == "":
		message = _check_prayer(db)
	if message == "":
		message = _check_salt(db)
	if message == "":
		message = _check_spectral(db)
	if message != "":
		push_error(message)
		quit(1)
		return
	print("ABILITY UPGRADE PASS")
	quit(0)


func _fresh(db: ContentDB, ability_id: String) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 4, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	var player := sim.players[0]
	player.ability_id = ability_id
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	player.weapon_id = "starter_pistol"
	player.cooldown = 100.0
	player.ammo = 8
	player.reload_left = 0.0
	return sim


func _plant(id: int, type_id: String, x: float, y: float, hp: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.hp = hp
	foe.slot_x = x
	return foe


func _check_flask(db: ContentDB) -> String:
	var flask: AbilityData = db.abilities.get("flask")
	if flask == null:
		return "flask data is missing"
	if flask.puddle_radius < 80.0 or flask.puddle_radius > 90.0:
		return "flask puddle radius %.1f, wanted 80-90" % flask.puddle_radius
	if flask.puddle_duration < 2.9 or flask.puddle_duration > 3.1:
		return "flask puddle duration %.2f, wanted 3.0s" % flask.puddle_duration
	if flask.taken < 0.20 or flask.taken > 0.25:
		return "Consecrated taken %.2f, wanted 0.20-0.25" % flask.taken
	if flask.taken_time < 3.4 or flask.taken_time > 3.6:
		return "Consecrated time %.2f, wanted 3.5s" % flask.taken_time
	var sim := _fresh(db, "flask")
	var player := sim.players[0]
	var hit := _plant(1, "regular_zombie", player.x, sim.config.attack_line_y + 180.0, 80.0)
	var walker := _plant(2, "regular_zombie", player.x + 78.0, sim.config.attack_line_y + 180.0, 80.0)
	sim.enemies = [hit, walker]
	player.priority_enemy_id = hit.id
	player.priority_time = 2.0
	if not sim.command_cast(player.id):
		return "flask did not cast"
	var flew := 0
	while not sim.flasks.is_empty() and flew < 90:
		sim.tick(STEP)
		flew += 1
	if sim.splashes.is_empty():
		return "flask splash did not leave a puddle"
	var puddle: Dictionary = sim.splashes[0]
	if float(puddle.get("radius", 0.0)) < 80.0 or float(puddle.get("time_left", 0.0)) < 2.8:
		return "puddle radius/time %.1f / %.2f" % [float(puddle.get("radius", 0.0)), float(puddle.get("time_left", 0.0))]
	if StatusRules.consecrated_left(sim, hit) < 3.2:
		return "splash did not Consecrate the struck enemy"
	var plain := 20.0
	var before := hit.hp
	sim.hurt_enemy(hit, plain, player.id, Vector2(hit.x, hit.y), "starter_pistol")
	var dealt := before - hit.hp
	if dealt < plain * 1.19:
		return "Consecrated enemy took %.1f from a 20 hit, wanted at least 20%% extra" % dealt
	# Walk a fresh body into the puddle after the splash slow would have been the only source.
	walker.x = float(puddle["x"])
	walker.y = float(puddle["y"])
	walker.slow_left = 0.0
	walker.slow_amount = 0.0
	sim.tick(STEP)
	if walker.slow_left <= 0.0:
		return "puddle did not slow an enemy walking through it"
	if StatusRules.consecrated_left(sim, walker) < 3.2:
		return "puddle did not Consecrate an enemy walking through it"
	var linger := 0
	while not sim.splashes.is_empty() and linger < 220:
		sim.tick(STEP)
		linger += 1
	if not sim.splashes.is_empty():
		return "puddle lasted longer than 3 seconds"
	return ""


func _check_prayer(db: ContentDB) -> String:
	var prayer: AbilityData = db.abilities.get("prayer")
	if prayer == null:
		return "prayer data is missing"
	if prayer.shield < 0.12 or prayer.shield > 0.14:
		return "ward strength %.2f, wanted 0.12-0.14" % prayer.shield
	var sim := _fresh(db, "prayer")
	var player := sim.players[0]
	var near := _plant(3, "regular_zombie", sim.config.mansion_center_x, sim.config.attack_line_y + 18.0, 80.0)
	near.attacking = true
	near.haste_left = 2.4
	near.haste_amount = 0.22
	var far := _plant(4, "regular_zombie", sim.config.mansion_center_x, sim.config.attack_line_y + 320.0, 80.0)
	far.haste_left = 2.4
	far.haste_amount = 0.22
	sim.enemies = [near, far]
	sim.porch_dim_left = 1.2
	var near_y := near.y
	if not sim.command_cast(player.id):
		return "prayer did not cast"
	if absf(sim.house_shield - sim.house_max() * prayer.shield) > 0.3:
		return "prayer ward %.1f, wanted %.1f" % [sim.house_shield, sim.house_max() * prayer.shield]
	if near.y < near_y + 50.0:
		return "porch pulse did not knock the gate enemy back (y %.1f -> %.1f)" % [near_y, near.y]
	if near.attacking:
		return "porch pulse left the gate enemy attacking"
	if near.haste_left > 0.0 or far.haste_left > 0.0:
		return "prayer did not cleanse shriek haste"
	if sim.porch_dim_left > 0.0:
		return "prayer did not cleanse porch-light dimming"
	near.stun_left = 0.0
	near.y = sim.config.attack_line_y + 16.0
	sim.house_shield = 4.0
	near.attacking = true
	near.attack_timer = 0.0
	sim.tick(STEP)
	if sim.house_shield_on():
		return "the ward did not break for the stagger check"
	if near.stun_left < 0.3:
		return "ward break did not stagger the porch enemy"
	sim.players[0].ability_charge = AbilityRules.charge_cost(sim, sim.players[0])
	if not sim.command_cast(sim.players[0].id):
		return "could not recast prayer for the expire stagger"
	near.stun_left = 0.0
	near.y = sim.config.attack_line_y + 16.0
	var expire := 0
	while (sim.house_shield > 0.05 or sim.house_shield_left > 0.0) and expire < 700:
		sim.tick(STEP)
		expire += 1
	if sim.house_shield_on():
		return "the ward did not expire"
	if near.stun_left < 0.3:
		return "ward expire did not stagger the porch enemy"
	return ""


func _check_salt(db: ContentDB) -> String:
	var salt: AbilityData = db.abilities.get("salt")
	if salt == null:
		return "salt data is missing"
	if salt.duration < 6.4 or salt.duration > 6.6:
		return "salt duration %.2f, wanted 6.5s" % salt.duration
	if salt.dps < 10.0 or salt.dps > 12.0:
		return "salt dps %.1f, wanted 10-12" % salt.dps
	var sim := _fresh(db, "salt")
	var player := sim.players[0]
	if not sim.command_cast(player.id):
		return "salt did not cast"
	if sim.salts.is_empty() or float(sim.salts[0]["time_left"]) < 6.4:
		return "salt line duration was not 6.5s"
	var line_y := float(sim.salts[0]["y"]) + 12.0
	var banshee := _plant(5, "banshee", player.x, line_y + 2.0, 80.0)
	banshee.shriek_gap = 0.0
	banshee.shriek_windup = 0.4
	banshee.phase_gap = 8.0
	var victim := _plant(6, "regular_zombie", player.x + 20.0, line_y + 30.0, 80.0)
	victim.haste_left = 0.0
	sim.enemies = [banshee, victim]
	sim.tick(STEP)
	if banshee.stun_left < 0.3:
		return "salt did not snag the banshee"
	if banshee.shriek_windup > 0.0:
		return "salt did not interrupt the banshee shriek"
	for _i in 50:
		sim.tick(STEP)
	if victim.haste_left > 0.0:
		return "a snagged banshee still granted shriek haste"
	# Lit Rindwalker bursting on the salt line.
	var burst_sim := _fresh(db, "salt")
	var caster := burst_sim.players[0]
	if not burst_sim.command_cast(caster.id):
		return "salt did not cast for the rind burst"
	var salt_y := float(burst_sim.salts[0]["y"]) + 12.0
	var rind := _plant(7, "rindwalker", caster.x, salt_y + 1.0, 70.0)
	Rindwalker.arm(burst_sim, rind)
	rind.hp = 70.0
	Rindwalker.crack(burst_sim, rind, caster.id, "starter_pistol")
	var near := _plant(8, "regular_zombie", caster.x + 18.0, salt_y + 8.0, 200.0)
	burst_sim.enemies = [rind, near]
	var hp_before := near.hp
	rind.hp = 0.0
	Rindwalker.on_death(burst_sim, rind, caster.id, "starter_pistol")
	var salted_dealt := hp_before - near.hp
	var plain := _fresh(db, "flask")
	var lone := _plant(9, "rindwalker", plain.players[0].x, plain.config.attack_line_y + 180.0, 70.0)
	Rindwalker.arm(plain, lone)
	lone.hp = 70.0
	Rindwalker.crack(plain, lone, plain.players[0].id, "starter_pistol")
	var other := _plant(10, "regular_zombie", lone.x + 18.0, lone.y + 6.0, 200.0)
	plain.enemies = [lone, other]
	var other_before := other.hp
	lone.hp = 0.0
	Rindwalker.on_death(plain, lone, plain.players[0].id, "starter_pistol")
	var plain_dealt := other_before - other.hp
	if salted_dealt < plain_dealt * 1.2:
		return "salt did not amplify the Lit Rindwalker burst (%.1f vs %.1f)" % [salted_dealt, plain_dealt]
	var saw_flash := false
	for event in burst_sim.events:
		if str(event.get("kind", "")) == "salt_flash":
			saw_flash = true
	if not saw_flash:
		return "salted Lit burst did not emit a salt-flash event"
	return ""


func _check_spectral(db: ContentDB) -> String:
	var spectral: AbilityData = db.abilities.get("spectral")
	if spectral == null:
		return "spectral data is missing"
	if spectral.duration < 5.5 or spectral.duration > 6.0:
		return "spectral duration %.2f, wanted 5.5-6.0s" % spectral.duration
	if spectral.damage_mult < 1.25 or spectral.damage_mult > 1.30:
		return "spectral multiplier %.2f, wanted 1.25-1.30" % spectral.damage_mult
	var sim := _fresh(db, "spectral")
	var player := sim.players[0]
	player.cooldown = 0.0
	var bait := _plant(11, "regular_zombie", player.x, sim.config.attack_line_y + 80.0, 8.0)
	var anchor := _plant(12, "regular_zombie", player.x + 240.0, sim.config.spawn_y - 20.0, 400.0)
	anchor.stun_left = 999.0
	sim.enemies = [bait, anchor]
	if not sim.command_cast(player.id):
		return "spectral did not cast"
	if player.ability_left < 5.5:
		return "spectral duration started at %.2f" % player.ability_left
	var started := player.ability_left
	player.cooldown = 0.0
	var guard := 0
	while bait.hp > 0.0 and guard < 90:
		sim.tick(STEP)
		guard += 1
	if bait.hp > 0.0:
		return "spectral rounds did not kill the bait"
	if player.ability_left < started - 1.6:
		return "kill extension did not keep spectral time up (%.2f from %.2f)" % [player.ability_left, started]
	if player.spectral_extra < 0.24:
		return "kill did not grant spectral extension (%.2f)" % player.spectral_extra
	# Cap: eight more kills cannot add more than 2.0s total.
	for i in 10:
		var extra := _plant(20 + i, "regular_zombie", player.x, sim.config.attack_line_y + 70.0, 1.0)
		sim.enemies.append(extra)
		sim.hurt_enemy(extra, 40.0, player.id, Vector2(extra.x, extra.y), "starter_pistol")
		if sim.phase != GameSimulation.Phase.COMBAT:
			return "a spectral kill ended combat before the extension cap"
	if player.spectral_extra > AbilityRules.SPECTRAL_EXTEND_CAP + 0.001:
		return "spectral extension passed the 2.0s cap (%.2f)" % player.spectral_extra
	if player.spectral_extra < 1.99:
		return "spectral extension stopped short of the cap (%.2f)" % player.spectral_extra
	# Rind punch-through.
	var rind_sim := _fresh(db, "spectral")
	var shooter := rind_sim.players[0]
	if not rind_sim.command_cast(shooter.id):
		return "spectral did not cast for rind punch-through"
	var rind := _plant(40, "rindwalker", shooter.x, rind_sim.config.attack_line_y + 90.0, 70.0)
	Rindwalker.arm(rind_sim, rind)
	rind_sim.enemies = [rind]
	var rind_before := rind.rind_hp
	rind_sim.hurt_enemy(rind, 20.0, shooter.id, Vector2(rind.x, rind.y), "starter_pistol")
	var punched := rind_before - rind.rind_hp
	var plain := _fresh(db, "flask")
	var other := _plant(41, "rindwalker", plain.players[0].x, plain.config.attack_line_y + 90.0, 70.0)
	Rindwalker.arm(plain, other)
	plain.enemies = [other]
	var other_before := other.rind_hp
	plain.hurt_enemy(other, 20.0, plain.players[0].id, Vector2(other.x, other.y), "starter_pistol")
	var plain_hit := other_before - other.rind_hp
	if punched < plain_hit * 1.25:
		return "spectral did not punch through rind armor (%.1f vs %.1f)" % [punched, plain_hit]
	Rindwalker.crack(rind_sim, rind, shooter.id, "starter_pistol")
	var body_before := rind.hp
	rind_sim.hurt_enemy(rind, 20.0, shooter.id, Vector2(rind.x, rind.y), "starter_pistol")
	var crack_hit := body_before - rind.hp
	if crack_hit < 20.0 * 1.15:
		return "spectral did not punch through a cracked rind (%.1f)" % crack_hit
	return ""
