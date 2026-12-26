extends SceneTree

## Rindwalker rind, shelter, Lit burst, duet, and burned-out state.
##   godot --headless --path . -s res://tests/rindwalker_test.gd

const STEP := 1.0 / 60.0
const ArtBankScript := preload("res://scripts/view/art_bank.gd")
const SfxScript := preload("res://scripts/view/sfx_player.gd")

func _init() -> void:
	call_deferred("_start")

func _start() -> void:
	var db := ContentDB.load_default()
	var message := _check_stats(db)
	if message == "":
		message = _check_art()
	if message == "":
		message = _check_waves(db)
	if message == "":
		message = _check_rind_split(db)
	if message == "":
		message = _check_shelter(db)
	if message == "":
		message = _check_lit_burst(db)
	if message == "":
		message = _check_chain(db)
	if message == "":
		message = _check_duet(db)
	if message == "":
		message = _check_burned_out(db)
	if message == "":
		message = _check_snapshot(db)
	if message == "":
		message = _check_shield_drop(db)
	if message == "":
		message = _check_lit_escalation(db)
	if message == "":
		message = _check_combo_events(db)
	if message == "":
		message = _check_chain_events(db)
	if message == "":
		message = await _check_procedural_audio()
	if message != "":
		push_error(message)
		quit(1)
		return
	print("RINDWALKER PASS")
	for _i in 8:
		await process_frame
	quit(0)

func _fresh(db: ContentDB, seed_value: int, players: int = 1) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, players, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.spawn_timer = 100.0
	sim.pending_level_ups = 0
	sim.wave_index = 7
	for player in sim.players:
		player.weapon_id = ""
		player.cooldown = 100.0
	return sim

func _plant(sim: GameSimulation, id: int, type_id: String, x: float, y: float) -> EnemyState:
	var foe := EnemyState.new()
	foe.id = id
	foe.type_id = type_id
	foe.x = x
	foe.y = y
	foe.slot_x = x
	var data: EnemyData = sim.enemy_defs.get(type_id)
	foe.hp = sim._spawn_hp(data, type_id) if data != null else 40.0
	if type_id == Rindwalker.ID:
		Rindwalker.arm(sim, foe)
	sim.enemies.append(foe)
	return foe

func _check_stats(db: ContentDB) -> String:
	var rind: EnemyData = db.enemies.get("rindwalker")
	var heavy: EnemyData = db.enemies["heavy_zombie"]
	var regular: EnemyData = db.enemies["regular_zombie"]
	if rind == null:
		return "rindwalker data is missing"
	if not is_equal_approx(rind.max_health, 70.0) or not is_equal_approx(rind.rind_health, 80.0):
		return "rindwalker health is %.0f body + %.0f rind" % [rind.max_health, rind.rind_health]
	if not is_equal_approx(rind.move_speed, 40.0):
		return "rindwalker speed is %.0f, wanted 40" % rind.move_speed
	if not is_equal_approx(rind.attack_damage, heavy.attack_damage):
		return "rindwalker headbutt should match the heavy bite"
	if not is_equal_approx(rind.attack_interval, 2.0) or not is_equal_approx(rind.attack_windup, 1.0):
		return "rindwalker should headbutt every 2s after a 1s windup"
	if rind.xp_reward != 20.0 or rind.coin_reward != 3:
		return "rindwalker rewards should be 20 XP and 3 coins"
	if rind.armor > 0.0 or RunRules.is_elite(rind.id):
		return "rindwalker should have no armor and should not be an elite"
	if rind.body_radius <= regular.body_radius:
		return "rindwalker should read wider than a regular zombie"
	return ""

func _check_art() -> String:
	var art = ArtBankScript.new()
	art.load_all()
	var frames: Dictionary = art.get_frames("rindwalker")
	if (frames.get("walk", []) as Array).size() < 2:
		return "rindwalker is missing walk frames"
	if (frames.get("attack", []) as Array).is_empty():
		return "rindwalker is missing an attack frame"
	return ""

func _check_waves(db: ContentDB) -> String:
	for i in 7:
		var early: WaveData = db.waves[i]
		if early.enemy_ids.has("rindwalker"):
			return "rindwalker appeared before wave 8"
	var wave8: WaveData = db.waves[7]
	if wave8.lead_with != "rindwalker":
		return "wave 8 should lead with the rindwalker"
	if int(wave8.enemy_counts[wave8.enemy_ids.find("rindwalker")]) != 1:
		return "wave 8 should introduce one rindwalker"
	var wave20: WaveData = db.waves[19]
	if wave20.enemy_ids.has("rindwalker"):
		return "wave 20 should leave the stage to the colossus"
	var wave30: WaveData = db.waves[29]
	if not wave30.enemy_ids.has("rindwalker") or int(wave30.enemy_counts[wave30.enemy_ids.find("rindwalker")]) != 2:
		return "wave 30 should field two rindwalkers"
	return ""

func _check_rind_split(db: ContentDB) -> String:
	var sim := _fresh(db, 11)
	var y := db.config.attack_line_y + 240.0
	var pumpkin := _plant(sim, 1, "rindwalker", 980.0, y)
	var body := pumpkin.hp
	var rind := pumpkin.rind_hp
	if rind < 79.0 or body < 69.0:
		return "spawned rind %.1f body %.1f, wanted 80 + 70" % [rind, body]
	sim.hurt_enemy(pumpkin, 150.0, 1, Vector2(pumpkin.x, pumpkin.y), "crossbow")
	if pumpkin.hp + 0.05 < body:
		return "a 150-damage hit touched the body while the rind was shut (%.1f)" % pumpkin.hp
	if pumpkin.rind_hp > 0.0 or pumpkin.rind_phase != Rindwalker.CRACKED:
		return "the 150-damage hit did not crack the rind"
	if pumpkin.lit_left < 5.9:
		return "cracked rindwalker lit timer is %.2f, wanted 6s" % pumpkin.lit_left
	return ""

func _check_shelter(db: ContentDB) -> String:
	var sim := _fresh(db, 12)
	var y := db.config.attack_line_y + 240.0
	var pumpkin := _plant(sim, 1, "rindwalker", 900.0, y)
	var near := _plant(sim, 2, "regular_zombie", 980.0, y)
	var far := _plant(sim, 3, "regular_zombie", 1200.0, y)
	var heavy := _plant(sim, 4, "heavy_zombie", 940.0, y)
	var second := _plant(sim, 5, "rindwalker", 860.0, y)
	var near_hp := near.hp
	sim.hurt_enemy(near, 20.0, 1, Vector2(near.x, near.y), "starter_pistol")
	var near_dealt := near_hp - near.hp
	if absf(near_dealt - 17.0) > 0.2:
		return "sheltered regular took %.2f, wanted 17 from a 20 hit" % near_dealt
	var far_hp := far.hp
	sim.hurt_enemy(far, 20.0, 1, Vector2(far.x, far.y), "starter_pistol")
	if absf((far_hp - far.hp) - 20.0) > 0.2:
		return "a regular outside the ring took %.2f, wanted 20" % (far_hp - far.hp)
	var heavy_hp := heavy.hp
	sim.hurt_enemy(heavy, 20.0, 1, Vector2(heavy.x, heavy.y), "starter_pistol")
	var heavy_dealt := heavy_hp - heavy.hp
	if heavy_dealt < 17.4:
		return "shelter reduced an elite heavy hit to %.2f" % heavy_dealt
	# Two shut rindwalkers overlap the near regular. Shelter still does not stack.
	near.hp = near_hp
	sim.hurt_enemy(near, 20.0, 1, Vector2(near.x, near.y), "starter_pistol")
	if absf((near_hp - near.hp) - 17.0) > 0.2:
		return "stacked shelter changed a 20 hit to %.2f" % (near_hp - near.hp)
	if pumpkin.rind_phase != Rindwalker.SHUT or second.rind_phase != Rindwalker.SHUT:
		return "shelter check cracked a rindwalker by accident"
	return ""

func _check_lit_burst(db: ContentDB) -> String:
	var sim := _fresh(db, 13)
	var y := db.config.attack_line_y + 240.0
	var pumpkin := _plant(sim, 1, "rindwalker", 980.0, y)
	var near := _plant(sim, 2, "regular_zombie", 1040.0, y)
	near.hp = 200.0
	var house := sim.house_hp
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	if pumpkin.rind_phase != Rindwalker.CRACKED:
		return "80 damage did not crack the rind"
	var lit := StatusRules.row(sim, near)
	if float(lit.get("lit", 0.0)) <= 0.0:
		return "cracked glow did not light a nearby regular"
	var near_hp := near.hp
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	if pumpkin.hp > 0.0:
		return "cracked rindwalker survived an 80-damage body hit"
	var dealt := near_hp - near.hp
	if dealt < 59.0:
		return "lit burst dealt %.1f to a nearby regular, wanted 60" % dealt
	if sim.house_hp < house - 0.05:
		return "the rind burst damaged the house"
	return ""

func _check_chain(db: ContentDB) -> String:
	var sim := _fresh(db, 14)
	var y := db.config.attack_line_y + 240.0
	var first := _plant(sim, 1, "rindwalker", 960.0, y)
	var second := _plant(sim, 2, "rindwalker", 1040.0, y)
	var bait := _plant(sim, 3, "regular_zombie", 1100.0, y)
	bait.hp = 40.0
	# A neighbouring shut rind shelters the other, so the crack hits are oversized.
	sim.hurt_enemy(first, 120.0, 1, Vector2(first.x, first.y), "rifle")
	sim.hurt_enemy(second, 120.0, 1, Vector2(second.x, second.y), "rifle")
	# Burst is 60, and a fresh body has 70, so the second pumpkin is already wounded.
	sim.hurt_enemy(second, 20.0, 1, Vector2(second.x, second.y), "rifle")
	sim.hurt_enemy(first, 80.0, 1, Vector2(first.x, first.y), "rifle")
	if first.hp > 0.0:
		return "first cracked rindwalker did not die"
	if second.hp > 0.0:
		return "the burst did not chain into the second cracked rindwalker"
	if bait.hp > 0.0:
		return "the chained bursts left a regular standing"
	if not first.bursted or not second.bursted:
		return "a chained rindwalker did not record its burst"
	return ""

func _check_duet(db: ContentDB) -> String:
	var sim := _fresh(db, 15)
	var y := db.config.attack_line_y + 240.0
	var pumpkin := _plant(sim, 1, "rindwalker", 980.0, y)
	var bait := _plant(sim, 2, "regular_zombie", 1040.0, y)
	bait.hp = 200.0
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	var before := bait.hp
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "rifle")
	var dealt := before - bait.hp
	if dealt < 89.0:
		return "solo gun-swap burst dealt %.1f, wanted 90" % dealt
	var coop := _fresh(db, 16, 2)
	var host := _plant(coop, 1, "rindwalker", 980.0, y)
	var guest_bait := _plant(coop, 2, "regular_zombie", 1040.0, y)
	guest_bait.hp = 200.0
	coop.hurt_enemy(host, 120.0, coop.players[0].id, Vector2(host.x, host.y), "starter_pistol")
	var coop_before := guest_bait.hp
	coop.hurt_enemy(host, 120.0, coop.players[1].id, Vector2(host.x, host.y), "starter_pistol")
	var coop_dealt := coop_before - guest_bait.hp
	if coop_dealt < 89.0:
		return "co-op duet burst dealt %.1f, wanted 90" % coop_dealt
	return ""

func _check_burned_out(db: ContentDB) -> String:
	var sim := _fresh(db, 17)
	var y := db.config.attack_line_y + 240.0
	var pumpkin := _plant(sim, 1, "rindwalker", 980.0, y)
	var bait := _plant(sim, 2, "regular_zombie", 1040.0, y)
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	for _i in 370:
		sim.tick(STEP)
	if pumpkin.rind_phase != Rindwalker.BURNED_OUT:
		return "rindwalker stayed lit after 6s (phase %d, left %.2f)" % [pumpkin.rind_phase, pumpkin.lit_left]
	var before := bait.hp
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	if pumpkin.hp > 0.0:
		return "burned-out rindwalker survived the kill"
	if bait.hp < before - 0.05:
		return "a burned-out rindwalker still burst for %.1f" % (before - bait.hp)
	var sheltered := _plant(sim, 3, "regular_zombie", 1000.0, y)
	var other := _plant(sim, 4, "rindwalker", 960.0, y)
	other.rind_phase = Rindwalker.BURNED_OUT
	other.rind_hp = 0.0
	var hp := sheltered.hp
	sim.hurt_enemy(sheltered, 20.0, 1, Vector2(sheltered.x, sheltered.y), "starter_pistol")
	if absf((hp - sheltered.hp) - 20.0) > 0.2:
		return "a burned-out rindwalker still sheltered a regular"
	return ""

func _check_snapshot(db: ContentDB) -> String:
	var sim := _fresh(db, 18)
	var y := db.config.attack_line_y + 240.0
	var pumpkin := _plant(sim, 1, "rindwalker", 980.0, y)
	sim.hurt_enemy(pumpkin, 40.0, 1, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	var snap := sim.snapshot()
	var restored := GameSimulation.new()
	restored.setup(db.config, db.enemies, db.weapons, db.waves, 18, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	restored.apply_snapshot(snap)
	if restored.enemies.is_empty():
		return "snapshot lost the rindwalker"
	var back: EnemyState = restored.enemies[0]
	if absf(back.rind_hp - pumpkin.rind_hp) > 0.01 or back.rind_phase != pumpkin.rind_phase:
		return "snapshot dropped rindwalker shell state"
	return ""

func _event_of(sim: GameSimulation, kind: String) -> Dictionary:
	for event in sim.events:
		if str(event.get("kind", "")) == kind:
			return event
	return {}

func _events_of(sim: GameSimulation, kind: String) -> Array:
	var found: Array = []
	for event in sim.events:
		if str(event.get("kind", "")) == kind:
			found.append(event)
	return found

func _check_shield_drop(db: ContentDB) -> String:
	var sim := _fresh(db, 19)
	var y := db.config.attack_line_y + 240.0
	var pumpkin := _plant(sim, 1, "rindwalker", 920.0, y)
	var near := _plant(sim, 2, "regular_zombie", 1000.0, y)
	var far := _plant(sim, 3, "regular_zombie", 1240.0, y)
	if Rindwalker.shelter_source(sim, near) != pumpkin:
		return "the nearby regular was not marked as sheltered"
	if Rindwalker.shelter_source(sim, far) != null:
		return "a regular outside the ring was marked as sheltered"
	sim.events.clear()
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	var crack := _event_of(sim, "rind_crack")
	if crack.is_empty():
		return "cracking the rind did not emit rind_crack"
	if not bool(crack.get("shield_drop", false)):
		return "rind_crack did not flag the shield drop"
	var drops: Array = crack.get("drops", [])
	var saw_near := false
	for drop in drops:
		if int(drop.get("id", 0)) == near.id:
			saw_near = true
		if int(drop.get("id", 0)) == far.id:
			return "shield drop listed a regular outside the shelter ring"
	if not saw_near:
		return "shield drop missed the sheltered regular"
	if Rindwalker.shelter_factor(sim, near) < 0.99:
		return "shelter stayed up after the rind cracked"
	if Rindwalker.shelter_source(sim, near) != null:
		return "shelter source survived the crack"
	return ""

func _check_lit_escalation(db: ContentDB) -> String:
	var sim := _fresh(db, 20)
	var y := db.config.attack_line_y + 240.0
	var pumpkin := _plant(sim, 1, "rindwalker", 980.0, y)
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	if Rindwalker.lit_urgent(pumpkin):
		return "a freshly cracked rindwalker was already urgent"
	var start_pitch := Rindwalker.fuse_pitch(pumpkin)
	var start_flicker := Rindwalker.flicker_rate(pumpkin)
	var start_preview := Rindwalker.blast_preview_radius(pumpkin)
	if start_pitch < 0.8 or start_flicker < 6.5:
		return "fresh Lit hooks were too quiet (pitch %.2f flicker %.2f)" % [start_pitch, start_flicker]
	for _i in 280:
		sim.tick(STEP)
	if pumpkin.lit_left > Rindwalker.LIT_URGENT + 0.05:
		return "Lit timer did not reach the urgent window (%.2f)" % pumpkin.lit_left
	if not Rindwalker.lit_urgent(pumpkin):
		return "final 1.5s did not raise the urgent Lit hook"
	if Rindwalker.fuse_pitch(pumpkin) <= start_pitch + 0.2:
		return "fuse pitch did not rise into the urgent window"
	if Rindwalker.flicker_rate(pumpkin) <= start_flicker + 4.0:
		return "ember flicker did not accelerate in the urgent window"
	if Rindwalker.blast_preview_radius(pumpkin) <= start_preview + 8.0:
		return "blast preview did not widen in the urgent window"
	if Rindwalker.HITSTOP < 0.04 or Rindwalker.HITSTOP > 0.06:
		return "combo hitstop is %.3fs, wanted 40-60ms" % Rindwalker.HITSTOP
	return ""

func _check_combo_events(db: ContentDB) -> String:
	var sim := _fresh(db, 21)
	var y := db.config.attack_line_y + 240.0
	var pumpkin := _plant(sim, 1, "rindwalker", 980.0, y)
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "starter_pistol")
	sim.events.clear()
	sim.hurt_enemy(pumpkin, 80.0, 1, Vector2(pumpkin.x, pumpkin.y), "rifle")
	var burst := _event_of(sim, "rind_burst")
	if burst.is_empty():
		return "gun-swap kill did not emit rind_burst"
	if not bool(burst.get("duet", false)) or not bool(burst.get("combo", false)):
		return "gun-swap burst was not flagged as a combo"
	if str(burst.get("callout", "")) != "COMBO!":
		return "gun-swap burst callout was %s" % str(burst.get("callout", ""))
	if Rindwalker.burst_callout(true, 0) != "COMBO!":
		return "combo callout helper missed COMBO!"
	if Rindwalker.burst_callout(true, 1) != "COMBO x2!":
		return "combo chain callout helper missed COMBO x2!"
	return ""

func _check_chain_events(db: ContentDB) -> String:
	var sim := _fresh(db, 22)
	var y := db.config.attack_line_y + 240.0
	var first := _plant(sim, 1, "rindwalker", 960.0, y)
	var second := _plant(sim, 2, "rindwalker", 1040.0, y)
	sim.hurt_enemy(first, 120.0, 1, Vector2(first.x, first.y), "rifle")
	sim.hurt_enemy(second, 120.0, 1, Vector2(second.x, second.y), "rifle")
	sim.hurt_enemy(second, 20.0, 1, Vector2(second.x, second.y), "rifle")
	sim.events.clear()
	sim.hurt_enemy(first, 80.0, 1, Vector2(first.x, first.y), "rifle")
	var bursts := _events_of(sim, "rind_burst")
	if bursts.size() < 2:
		return "chain kill emitted %d bursts, wanted 2" % bursts.size()
	if int(bursts[0].get("chain", -1)) != 0:
		return "the opening burst was marked as a chain"
	if int(bursts[1].get("chain", 0)) < 1:
		return "the chained burst did not record its chain depth"
	if str(bursts[1].get("callout", "")) != "CHAIN!":
		return "chained burst callout was %s" % str(bursts[1].get("callout", ""))
	return ""

func _check_procedural_audio() -> String:
	var sfx: Node = SfxScript.new()
	root.add_child(sfx)
	sfx.setup()
	for stream_name in ["rind_crack", "rind_burst", "rind_combo", "rind_chain", "rind_fuse"]:
		if not sfx.has_stream(stream_name):
			if sfx.has_method("stop_all"):
				sfx.stop_all()
			sfx.free()
			return "procedural stream %s is missing" % stream_name
	sfx.start_fuse(0.9)
	sfx.set_fuse_pitch(1.4)
	sfx.stop_fuse()
	if sfx.has_method("stop_all"):
		sfx.stop_all()
	sfx.free()
	for _i in 12:
		await process_frame
	return ""
