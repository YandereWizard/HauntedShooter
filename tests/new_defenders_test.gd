extends SceneTree

## Sister Agnes, Barnaby Wick, selector cycling, Belfry Toll, and Grave Briar Snare.
##   godot --headless --path . -s res://tests/new_defenders_test.gd

const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_skins()
	if message == "":
		message = _check_selector()
	if message == "":
		message = _check_belfry(db)
	if message == "":
		message = _check_belfry_tiers(db)
	if message == "":
		message = _check_briar(db)
	if message == "":
		message = _check_briar_tiers(db)
	if message == "":
		message = await _check_picker_layout(db)
	if message != "":
		push_error(message)
		quit(1)
		return
	print("NEW DEFENDERS PASS")
	quit(0)


func _check_skins() -> String:
	var catalog := load("res://assets/data/defender_catalog.tres") as DefenderCatalog
	if catalog == null:
		return "defender catalog did not load"
	if catalog.slots.size() != 6:
		return "catalog has %d skins, wanted 6" % catalog.slots.size()
	if catalog.slots[0].id != "p1" or catalog.slots[1].id != "p2":
		return "P1-P2 defaults moved"
	if catalog.slots[2].id != "p3" or catalog.slots[3].id != "p4":
		return "P3-P4 defaults moved"
	var agnes: DefenderSkin = catalog.slots[4]
	var barnaby: DefenderSkin = catalog.slots[5]
	if agnes == null or agnes.id != "p5_agnes" or agnes.display_name != "Sister Agnes":
		return "Sister Agnes skin is missing"
	if agnes.dual_pistols:
		return "Sister Agnes should use a two-handed hold"
	if agnes.sheet_body:
		return "Sister Agnes should leave the static crouch sheet"
	if not bool(agnes.get("modular_rig")):
		return "Sister Agnes should use the modular IK rig"
	if barnaby == null or barnaby.id != "p6_barnaby" or barnaby.display_name != "Barnaby Wick":
		return "Barnaby Wick skin is missing"
	if not barnaby.dual_pistols:
		return "Barnaby Wick should dual-wield"
	if barnaby.sheet_body:
		return "Barnaby Wick should leave the static crouch sheet"
	if not bool(barnaby.get("modular_rig")):
		return "Barnaby Wick should use the modular IK rig"
	if catalog.slots[0].sheet_body or catalog.slots[3].sheet_body:
		return "P1-P4 defaults should keep the existing match rig"
	if catalog.slots[0].get("modular_rig") or catalog.slots[3].get("modular_rig"):
		return "P1-P4 defaults should not take the Agnes IK rig"
	if agnes.sheet == null:
		return "Sister Agnes selector sheet did not load"
	if barnaby.sheet == null:
		return "Barnaby Wick sheet did not load"
	if barnaby.sheet.get_width() != 5382 or barnaby.sheet.get_height() != 1028:
		return "p6_barnaby sheet is %dx%d, wanted 5382x1028" % [barnaby.sheet.get_width(), barnaby.sheet.get_height()]
	if catalog.slot_for(-1, 0) != 0 or catalog.slot_for(-1, 3) != 3:
		return "unset skin no longer follows the coat default"
	if catalog.slot_for(4, 0) != 4 or catalog.slot_for(5, 1) != 5:
		return "selector did not point at Agnes or Barnaby"
	return ""


func _check_selector() -> String:
	var catalog := load("res://assets/data/defender_catalog.tres") as DefenderCatalog
	var index := 0
	var seen: Array[String] = []
	for _i in catalog.skin_count():
		seen.append(catalog.display_name_at(index))
		index = catalog.cycle_index(index, 1)
	if index != 0:
		return "selector cycle did not wrap"
	if not seen.has("Sister Agnes") or not seen.has("Barnaby Wick"):
		return "selector cycle missed a new defender (%s)" % ",".join(seen)
	if seen[0] != "Pistol Guard":
		return "selector cycle did not start on the P1 default"
	var session := CoopSession.new()
	session.phase = CoopSession.PHASE_LOBBY
	session.is_host = true
	session.local_slot = 1
	session.slots = [session._slot(1, 1, "Host", false, true, 0, 0)]
	session.cycle_skin(1)
	session.cycle_skin(1)
	session.cycle_skin(1)
	session.cycle_skin(1)
	if int(session.slots[0].get("skin", -1)) != 4:
		return "lobby cycle did not reach Sister Agnes"
	session.cycle_skin(1)
	if int(session.slots[0].get("skin", -1)) != 5:
		return "lobby cycle did not reach Barnaby Wick"
	session.cycle_skin(1)
	if int(session.slots[0].get("skin", -1)) != 0:
		return "lobby cycle did not wrap to the P1 default"
	return ""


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


func _tick_for(sim: GameSimulation, seconds: float) -> void:
	var steps := int(ceil(seconds / STEP)) + 1
	for _i in steps:
		sim.tick(STEP)


func _check_belfry(db: ContentDB) -> String:
	var data: AbilityData = db.abilities.get("belfry_toll")
	if data == null:
		return "belfry_toll data is missing"
	var sim := _fresh(db, "belfry_toll")
	var player := sim.players[0]
	var y := sim.config.attack_line_y + 180.0
	var near := _plant(1, "regular_zombie", player.x, y, 80.0)
	var banshee := _plant(2, "banshee", player.x + 36.0, y + 10.0, 90.0)
	banshee.shriek_windup = 0.8
	banshee.shriek_gap = 0.0
	var rind := _plant(3, "rindwalker", player.x - 28.0, y + 8.0, 70.0)
	Rindwalker.arm(sim, rind)
	sim.enemies = [near, banshee, rind]
	player.priority_enemy_id = near.id
	player.priority_time = 2.0
	var before_y := near.y
	if not sim.command_cast(player.id):
		return "belfry toll did not cast"
	if sim.bells.is_empty():
		return "belfry toll did not drop a bell"
	_tick_for(sim, 0.36)
	if near.y <= before_y + 8.0 and absf(near.x - player.x) < 8.0:
		return "belfry shockwave did not shove the undead outward"
	if banshee.shriek_windup > 0.0:
		return "belfry toll did not interrupt the Banshee shriek"
	if not Rindwalker.is_cracked(rind):
		return "belfry toll did not crack the Rindwalker rind"
	if near.deafened_left < 2.5 or not near.deafened_miss:
		return "belfry toll did not Deafen the struck enemy"
	near.attacking = true
	near.attack_timer = 0.0
	near.stun_left = 0.0
	near.y = sim.config.attack_line_y
	var house_before := sim.house_hp
	sim.tick(STEP)
	if near.deafened_miss:
		return "Deafened miss flag stayed set after the porch bite"
	if sim.house_hp < house_before - 0.01:
		return "Deafened enemy did not miss the first porch bite"
	near.attacking = true
	near.attack_timer = 0.0
	sim.tick(STEP)
	if sim.house_hp >= house_before - 0.01:
		return "Deafened enemy still missed after the first bite"
	return ""


func _check_belfry_tiers(db: ContentDB) -> String:
	var sim := _fresh(db, "belfry_toll")
	var player := sim.players[0]
	player.ability_ranks["belfry_clapper"] = 1
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	var stats := AbilityRules.stats_for(sim, player)
	if float(stats["radius"]) < 170.0:
		return "Cracked Clapper radius %.1f, wanted +25%% of 140" % float(stats["radius"])
	var y := sim.config.attack_line_y + 160.0
	var a := _plant(1, "regular_zombie", player.x, y, 80.0)
	var b := _plant(2, "regular_zombie", player.x + 18.0, y + 6.0, 80.0)
	sim.enemies = [a, b]
	player.priority_enemy_id = a.id
	player.priority_time = 2.0
	if not sim.command_cast(player.id):
		return "tier 1 belfry did not cast"
	_tick_for(sim, 0.36)
	if a.stun_left < 1.4 and b.stun_left < 1.4:
		return "Cracked Clapper did not stun a slammed enemy"
	sim = _fresh(db, "belfry_toll")
	player = sim.players[0]
	player.ability_ranks["belfry_clapper"] = 2
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	var foe := _plant(1, "regular_zombie", player.x, y, 80.0)
	sim.enemies = [foe]
	player.priority_enemy_id = foe.id
	player.priority_time = 2.0
	if not sim.command_cast(player.id):
		return "tier 2 belfry did not cast"
	_tick_for(sim, 0.36)
	var bells_after_first := sim.bells.size()
	if bells_after_first < 2:
		return "Resonance Echo did not queue a second ring"
	var y_after := foe.y
	_tick_for(sim, 1.25)
	if foe.y <= y_after + 4.0 and foe.stun_left <= 0.0:
		return "Resonance Echo did not ring a second time"
	sim = _fresh(db, "belfry_toll")
	player = sim.players[0]
	player.ability_ranks["belfry_clapper"] = 3
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	var victim := _plant(1, "regular_zombie", player.x, y, 8.0)
	var neighbor := _plant(2, "regular_zombie", player.x + 40.0, y + 8.0, 80.0)
	sim.enemies = [victim, neighbor]
	player.priority_enemy_id = victim.id
	player.priority_time = 2.0
	var nx := neighbor.x
	var ny := neighbor.y
	if not sim.command_cast(player.id):
		return "tier 3 belfry did not cast"
	_tick_for(sim, 0.36)
	if victim.hp > 0.0:
		sim.hurt_enemy(victim, 40.0, player.id, Vector2(victim.x, victim.y))
	if player.requiem_crit_left < 2.0:
		return "Requiem Toll did not grant the crit window"
	if absf(neighbor.x - nx) < 4.0 and absf(neighbor.y - ny) < 4.0:
		return "Requiem Toll did not pulse knockback"
	var pistol: WeaponData = db.weapons["starter_pistol"]
	var boosted := Gunfire.crit_multiplier(sim, player, pistol)
	player.requiem_crit_left = 0.0
	var plain := Gunfire.crit_multiplier(sim, player, pistol)
	if boosted < plain + 0.19:
		return "Requiem Toll crit bonus %.2f vs %.2f" % [boosted, plain]
	return ""


func _check_briar(db: ContentDB) -> String:
	var data: AbilityData = db.abilities.get("grave_briar")
	if data == null:
		return "grave_briar data is missing"
	if data.radius < 149.0 or data.radius > 151.0:
		return "briar radius %.1f, wanted 150" % data.radius
	var sim := _fresh(db, "grave_briar")
	var player := sim.players[0]
	var y := sim.config.attack_line_y + 180.0
	var walker := _plant(1, "regular_zombie", player.x, y, 80.0)
	sim.enemies = [walker]
	player.priority_enemy_id = walker.id
	player.priority_time = 2.0
	if not sim.command_cast(player.id):
		return "grave briar did not cast"
	var flew := 0
	while sim.briars.is_empty() and flew < 90:
		sim.tick(STEP)
		flew += 1
	if sim.briars.is_empty():
		return "seed pouch did not erupt into briars"
	walker.x = float(sim.briars[0]["x"])
	walker.y = float(sim.briars[0]["y"])
	var hp_before := walker.hp
	sim.tick(STEP)
	if walker.stun_left < 1.2:
		return "briar did not root the enemy"
	_tick_for(sim, 0.4)
	if walker.hp >= hp_before - 1.0:
		return "briar thorns did not tick damage"
	var rind := _plant(2, "rindwalker", walker.x + 20.0, walker.y, 70.0)
	Rindwalker.arm(sim, rind)
	rind.rind_phase = Rindwalker.CRACKED
	rind.lit_left = 0.2
	rind.rind_hp = 0.0
	sim.enemies.append(rind)
	var walker_hp := walker.hp
	Rindwalker.detonate(sim, rind, player.id, "starter_pistol", 0)
	if walker.hp >= walker_hp - 4.0:
		return "Rindwalker blast inside the briar did not fling thorn shrapnel"
	return ""


func _check_briar_tiers(db: ContentDB) -> String:
	var sim := _fresh(db, "grave_briar")
	var player := sim.players[0]
	player.ability_ranks["grave_briar_bark"] = 1
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	var y := sim.config.attack_line_y + 180.0
	var crawler := _plant(1, "crawler", player.x, y, 80.0)
	var brute := _plant(2, "regular_zombie", player.x + 12.0, y, 80.0)
	sim.enemies = [crawler, brute]
	player.priority_enemy_id = crawler.id
	player.priority_time = 2.0
	if not sim.command_cast(player.id):
		return "tier 1 briar did not cast"
	var flew := 0
	while sim.briars.is_empty() and flew < 90:
		sim.tick(STEP)
		flew += 1
	if sim.briars.is_empty():
		return "tier 1 briar did not plant"
	crawler.x = float(sim.briars[0]["x"])
	crawler.y = float(sim.briars[0]["y"])
	brute.x = crawler.x + 10.0
	brute.y = crawler.y
	sim.tick(STEP)
	if crawler.stun_left < 2.0:
		return "Iron-Bark root duration %.2f, wanted 2.2s" % crawler.stun_left
	var c_hp := crawler.hp
	var b_hp := brute.hp
	_tick_for(sim, 0.5)
	var c_dealt := c_hp - crawler.hp
	var b_dealt := b_hp - brute.hp
	if c_dealt < b_dealt * 1.6:
		return "Iron-Bark did not double crawler thorn damage (%.1f vs %.1f)" % [c_dealt, b_dealt]
	sim = _fresh(db, "grave_briar")
	player = sim.players[0]
	player.ability_ranks["grave_briar_bark"] = 2
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	var victim := _plant(1, "regular_zombie", player.x, y, 6.0)
	sim.enemies = [victim]
	player.priority_enemy_id = victim.id
	player.priority_time = 2.0
	if not sim.command_cast(player.id):
		return "tier 2 briar did not cast"
	flew = 0
	while sim.briars.is_empty() and flew < 90:
		sim.tick(STEP)
		flew += 1
	victim.x = float(sim.briars[0]["x"])
	victim.y = float(sim.briars[0]["y"])
	var left_before := float(sim.briars[0]["time_left"])
	var xp_before := sim.xp
	sim.hurt_enemy(victim, 40.0, player.id, Vector2(victim.x, victim.y))
	if sim.briars.is_empty():
		return "Soul Mulch briar vanished on the kill"
	if float(sim.briars[0]["time_left"]) < left_before + 0.5:
		return "Soul Mulch did not extend the snare"
	if sim.xp <= xp_before:
		return "Soul Mulch did not drop extra XP"
	var mulch_orb := false
	for event in sim.events:
		if str(event.get("kind", "")) != "died" or not bool(event.get("mulch", false)):
			continue
		var orbs: Array = event.get("orbs", [])
		if orbs.size() == 1 and str(orbs[0].get("tier", "")) == XpOrbs.TIER_SMALL:
			mulch_orb = true
	if not mulch_orb:
		return "Soul Mulch did not drop an extra small XP orb"
	sim = _fresh(db, "grave_briar")
	player = sim.players[0]
	player.ability_ranks["grave_briar_bark"] = 3
	player.ability_charge = AbilityRules.charge_cost(sim, player)
	var pack: Array[EnemyState] = []
	for i in 6:
		pack.append(_plant(i + 1, "regular_zombie", player.x + float(i) * 8.0, y, 80.0))
	sim.enemies = pack
	player.priority_enemy_id = pack[0].id
	player.priority_time = 2.0
	if not sim.command_cast(player.id):
		return "tier 3 briar did not cast"
	flew = 0
	while sim.briars.is_empty() and flew < 90:
		sim.tick(STEP)
		flew += 1
	for foe in pack:
		foe.x = float(sim.briars[0]["x"]) + 12.0
		foe.y = float(sim.briars[0]["y"])
		foe.stun_left = 0.0
	var hp_sum := 0.0
	for foe in pack:
		hp_sum += foe.hp
	sim.briars[0]["time_left"] = 0.01
	sim.tick(STEP)
	var after := 0.0
	for foe in pack:
		after += foe.hp
	if after > hp_sum - 40.0:
		return "Overgrown Reckoning did not impale nearby undead (%.1f -> %.1f)" % [hp_sum, after]
	return ""


func _check_picker_layout(db: ContentDB) -> String:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, 4, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.players[0].ability_id = "belfry_toll"
	var picker: Control = load("res://scripts/view/ability_picker.gd").new()
	root.add_child(picker)
	picker.set_anchors_preset(Control.PRESET_FULL_RECT)
	picker.refresh(sim, sim.players[0].id)
	await process_frame
	await process_frame
	await process_frame
	var row: GridContainer = picker.get("_row")
	var ready_row: Control = picker.get("_ready_row")
	if row == null or ready_row == null or row.get_child_count() != 6:
		picker.queue_free()
		return "ability picker did not build six cards"
	var footer_top := ready_row.get_global_rect().position.y
	for child in row.get_children():
		var card := child as Control
		if card == null:
			continue
		var pill := _footer_pill(card)
		if pill == null:
			picker.queue_free()
			return "ability card is missing its Choose or EQUIPPED button"
		var card_rect := card.get_global_rect()
		var pill_rect := pill.get_global_rect()
		if pill_rect.position.y < card_rect.position.y + 4.0 or pill_rect.end.y > card_rect.end.y - 4.0:
			picker.queue_free()
			return "ability card button spilled outside the card (%.0f..%.0f vs %.0f..%.0f)" % [pill_rect.position.y, pill_rect.end.y, card_rect.position.y, card_rect.end.y]
		if pill_rect.position.x < card_rect.position.x + 2.0 or pill_rect.end.x > card_rect.end.x - 2.0:
			picker.queue_free()
			return "ability card button spilled sideways out of the card"
		if pill_rect.end.y > footer_top - 8.0:
			picker.queue_free()
			return "ability card button overlaps the choosing footer"
	picker.queue_free()
	return ""


func _footer_pill(card: Control) -> Control:
	for node in card.find_children("*", "PanelContainer", true, false):
		var panel := node as PanelContainer
		if panel == null or panel.get_child_count() == 0:
			continue
		var label := panel.get_child(0) as Label
		if label != null and (label.text == "Choose" or label.text == "✓ EQUIPPED"):
			return panel
	return null
