extends SceneTree

## Combined level-up rewards, shop cleanup, unified crits, and the five weapon paths.
##   godot --headless --path . -s res://tests/specialization_test.gd

const STEP := 1.0 / 60.0
const ShopPanelScript := preload("res://scripts/view/shop_panel.gd")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var db := ContentDB.load_default()
	var checks := [
		["level-up pool", _check_pool(db)],
		["path lock", _check_paths(db)],
		["shop cleanup", _check_shop(db)],
		["unified crits", _check_crits(db)],
		["pistol paths", _check_pistol(db)],
		["smg paths", _check_smg(db)],
		["crossbow paths", _check_crossbow(db)],
		["shotgun paths", _check_shotgun(db)],
		["rifle paths", _check_rifle(db)],
		["other guns", _check_other_guns(db)],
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
	quit(1 if failed else 0)


func _fresh(db: ContentDB, seed_value: int) -> GameSimulation:
	var sim := GameSimulation.new()
	sim.setup(db.config, db.enemies, db.weapons, db.waves, seed_value, 1, db.upgrades, db.progression, db.weapon_upgrades, db.defenses, db.abilities, db.ability_upgrades)
	return sim


func _own(player: PlayerState, weapon_id: String) -> void:
	if not player.owned_weapons.has(weapon_id):
		player.owned_weapons.append(weapon_id)


func _grant(player: PlayerState, ids: Array) -> void:
	for id in ids:
		player.gun_ranks[str(id)] = 1


func _foe(id: int, x: float, y: float, hp: float, type_id: String = "regular_zombie") -> EnemyState:
	var enemy := EnemyState.new()
	enemy.id = id
	enemy.type_id = type_id
	enemy.x = x
	enemy.y = y
	enemy.hp = hp
	enemy.slot_x = x
	enemy.attack_timer = 30.0
	return enemy


func _arm(sim: GameSimulation, weapon_id: String) -> PlayerState:
	var player := sim.players[0]
	_own(player, "starter_pistol")
	_own(player, weapon_id)
	player.weapon_id = weapon_id
	player.loadout = ["starter_pistol", weapon_id]
	player.active_slot = 1 if weapon_id != "starter_pistol" else 0
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.swap_left = 0.0
	player.ammo = sim.magazine_size(player, sim.weapons[weapon_id])
	sim.phase = GameSimulation.Phase.COMBAT
	sim.spawn_queue.clear()
	sim.pending_level_ups = 0
	return player


func _shot_at(sim: GameSimulation, player: PlayerState, enemy: EnemyState) -> ProjectileState:
	sim.enemies = [enemy]
	sim.projectiles.clear()
	player.cooldown = 0.0
	player.reload_left = 0.0
	if player.ammo <= 0:
		player.ammo = 1
	sim.tick(STEP)
	sim.consume_events()
	if sim.projectiles.is_empty():
		return null
	return sim.projectiles[0]


func _check_pool(db: ContentDB) -> String:
	if db.upgrades.has("move_speed"):
		return "walk speed is still a level-up reward"
	var sim := _fresh(db, 4)
	var player := sim.players[0]
	var saw_player := false
	var saw_gun := false
	for n in 16:
		sim.rng.seed = 40 + n
		var offer := sim._roll_offer(player, [])
		if offer.size() != 3:
			return "fresh pistol offer has %d cards" % offer.size()
		var players := 0
		var guns := 0
		for id in offer:
			if id == "move_speed":
				return "walk speed was offered"
			if sim.upgrades.has(id):
				var card: UpgradeData = sim.upgrades[id]
				if card.stat == UpgradeData.Stat.MOVE_SPEED:
					return "a move-speed card was offered"
				players += 1
			elif sim.weapon_upgrades.has(id):
				var rank: WeaponUpgradeData = sim.weapon_upgrades[id]
				if rank.weapon_id != "starter_pistol":
					return "offered %s for an unowned gun" % id
				if rank.path_rank != 1:
					return "offered %s before rank 1" % id
				guns += 1
			else:
				return "offer contained unknown card %s" % id
		if players == 0 or guns == 0:
			return "offer did not mix character and weapon cards (%s)" % "|".join(offer)
		saw_player = true
		saw_gun = true
	if not saw_player or not saw_gun:
		return "the pool never mixed"
	player.stacks["move_speed"] = 4
	if sim._stat_sum(player, UpgradeData.Stat.MOVE_SPEED) > 0.001:
		return "walk speed stacks still add movement"
	var card := ArmoryOffers.level_card(sim, player, "pistol_a3_deadeye")
	var summary := str(card.get("summary", ""))
	if not summary.contains("Pistol") or not summary.contains("Gunslinger") or not summary.contains("Rank 3"):
		return "weapon card hid the weapon, path, or rank (%s)" % summary
	if not bool(card.get("capstone", false)):
		return "rank 3 keystone was not marked as a capstone"
	return ""


func _check_paths(db: ContentDB) -> String:
	var sim := _fresh(db, 5)
	var player := sim.players[0]
	var open := Specializations.eligible_weapon_upgrades(sim, player)
	if not open.has("pistol_a1_quick") or not open.has("pistol_b1_heavy"):
		return "both pistol rank 1 paths should be open"
	if open.has("pistol_a2_steady") or open.has("shotgun_a1_buck") or open.has("tesla_a1_welder"):
		return "rank 2 or an unowned gun was eligible"
	_grant(player, ["pistol_a1_quick"])
	var locked := Specializations.eligible_weapon_upgrades(sim, player)
	if locked.has("pistol_b1_heavy") or locked.has("pistol_b2_wounds"):
		return "the other pistol path stayed open after rank 1"
	if locked.has("pistol_a2_steady"):
		return "rank 2 opened before wave 3"
	sim.wave_index = 2
	locked = Specializations.eligible_weapon_upgrades(sim, player)
	if not locked.has("pistol_a2_steady") or locked.has("pistol_a3_deadeye"):
		return "rank 2 did not unlock in order"
	sim.wave_index = 9
	_grant(player, ["pistol_a2_steady", "pistol_a3_deadeye", "pistol_a4_fan"])
	var last := Specializations.eligible_weapon_upgrades(sim, player)
	if last.has("pistol_a5_execution") or last.has("pistol_a4_fan"):
		return "the masterwork was still a level-up card"
	_own(player, "shotgun")
	var mixed := Specializations.eligible_weapon_upgrades(sim, player)
	if not mixed.has("shotgun_a1_buck") or not mixed.has("shotgun_b1_wide"):
		return "an owned shotgun did not offer both rank 1 paths"
	if mixed.has("shotgun_a2_choke"):
		return "shotgun rank 2 was offered before rank 1"
	sim.phase = GameSimulation.Phase.LEVEL_UP
	player.choosing = true
	player.resolved = false
	player.offer_ids = ["damage", "shotgun_b1_wide", "fire_rate"]
	if not sim.command_choose(player.id, 1):
		return "choosing a weapon card failed"
	if int(player.gun_ranks.get("shotgun_b1_wide", 0)) != 1:
		return "the chosen weapon rank was not granted"
	if Specializations.eligible_weapon_upgrades(sim, player).has("shotgun_a1_buck"):
		return "choosing rank 1 did not lock the shotgun path"
	return ""


func _check_shop(db: ContentDB) -> String:
	var sim := _fresh(db, 6)
	sim.phase = GameSimulation.Phase.SHOP
	sim.wave_index = 9
	var player := sim.players[0]
	player.coins = 800
	_own(player, "shotgun")
	_own(player, "crossbow")
	_own(player, "revolver")
	_own(player, "censer")
	_own(player, "tesla")
	player.gun_offers = ["shotgun", "rifle", "smg"]
	if ShopAI._best_upgrade(sim, player) != "":
		return "shop AI still buys a weapon upgrade"
	if ShopAI._buy_special_rank(sim, player):
		return "shop AI still buys a path rank"
	if ShopAI._buy_horde_rank(sim, player, "censer"):
		return "shop AI still buys a horde rank"
	var panel: Control = ShopPanelScript.new()
	root.add_child(panel)
	panel.refresh(sim, player.id)
	var text := " ".join(_labels(panel))
	if not text.contains("level-up"):
		return "shop column did not say weapon upgrades come from level-ups"
	if text.contains("Respec") or text.contains("Buckshot") or text.contains("QUICKDRAW"):
		return "shop still showed a weapon upgrade card"
	var sheet := panel.find_child("Sheet", true, false) as Control
	if sheet == null:
		panel.queue_free()
		return "the armory sheet is missing"
	var view := Vector2(1920, 1080)
	if panel.get_viewport() != null:
		var seen := panel.get_viewport().get_visible_rect().size
		if seen.x >= 8.0 and seen.y >= 8.0:
			view = seen
	panel.call("_fit_sheet")
	var sheet_size := Vector2(sheet.offset_right - sheet.offset_left, sheet.offset_bottom - sheet.offset_top)
	if sheet_size.x > view.x * 0.76 or sheet_size.y > view.y * 0.79:
		panel.queue_free()
		return "the armory sheet filled the screen (%s of %s)" % [sheet_size, view]
	if sheet_size.x < view.x * 0.55 or sheet_size.y < view.y * 0.55:
		panel.queue_free()
		return "the armory sheet shrank too far (%s of %s)" % [sheet_size, view]
	if not _has_scroll(panel):
		panel.queue_free()
		return "the armory is missing an inner scroll"
	panel.queue_free()
	return ""


func _has_scroll(node: Node) -> bool:
	if node is ScrollContainer:
		return true
	for child in node.get_children():
		if _has_scroll(child):
			return true
	return false


func _labels(node: Node) -> PackedStringArray:
	var out := PackedStringArray()
	if node is Label or node is Button:
		out.append(str(node.get("text")))
	for child in node.get_children():
		for line in _labels(child):
			out.append(line)
	return out


func _check_crits(db: ContentDB) -> String:
	var sim := _fresh(db, 7)
	var player := sim.players[0]
	var pistol: WeaponData = sim.weapons["starter_pistol"]
	var plain := Gunfire.roll_crit(sim, player, pistol, 24.0, false)
	if bool(plain["crit"]) or bool(plain["headshot"]):
		return "a zero-chance roll still crit"
	if not is_equal_approx(float(plain["damage"]), 24.0):
		return "a normal shot changed damage"
	var forced := Gunfire.roll_crit(sim, player, pistol, 24.0, true)
	if not bool(forced["crit"]) or not bool(forced["headshot"]):
		return "crit and headshot diverged on a forced roll"
	var base_mult := Gunfire.crit_multiplier(sim, player, pistol)
	_grant(player, ["pistol_a3_deadeye"])
	var deadeye := Gunfire.crit_multiplier(sim, player, pistol)
	if deadeye < base_mult + 0.74:
		return "deadeye did not add 75% crit damage"
	player.gun_ranks.clear()
	_grant(player, ["crossbow_a3_perfect"])
	var perfect := Gunfire.crit_multiplier(sim, player, sim.weapons["crossbow"])
	if perfect < base_mult + 0.99:
		return "perfect aim did not double crit damage"
	player.gun_ranks.clear()
	_grant(player, ["pistol_a2_steady"])
	Specializations.prepare_fire(sim, player, pistol)
	var foe := _foe(1, player.x, 700.0, 400.0)
	for i in 4:
		var shot := ProjectileState.new()
		shot.id = 10 + i
		shot.owner_id = player.id
		shot.weapon_id = "starter_pistol"
		shot.extra["crit"] = false
		sim.enemies = [foe]
		Specializations.on_projectile_hit(sim, shot, foe, Vector2(foe.x, foe.y), false)
	var bonus := Specializations.crit_chance_bonus(sim, player, pistol)
	if bonus < 0.11:
		return "steady hands did not raise crit chance (%.2f)" % bonus
	var aimed := Gunfire.crit_chance(sim, player, pistol)
	if aimed + 0.001 < bonus:
		return "the shared crit chance ignored the weapon bonus"
	return ""


func _check_pistol(db: ContentDB) -> String:
	var sim := _fresh(db, 8)
	var player := _arm(sim, "starter_pistol")
	var weapon: WeaponData = sim.weapons["starter_pistol"]
	var foe := _foe(1, player.x, db.config.attack_line_y, 5000.0)
	var base_rate := sim.aimed_shots_per_second(player, weapon, foe)
	_grant(player, ["pistol_a1_quick"])
	if sim.aimed_shots_per_second(player, weapon, foe) < base_rate * 1.09:
		return "quick draw did not speed the pistol"
	player.gun_ranks.clear()
	_grant(player, ["pistol_b1_heavy"])
	var heavy_shot := _shot_at(sim, player, foe)
	if heavy_shot == null or heavy_shot.damage < weapon.damage * 1.14:
		return "heavy rounds did not raise damage"
	_grant(player, ["pistol_b2_wounds"])
	var pierce_shot := _shot_at(sim, player, foe)
	if pierce_shot == null or pierce_shot.pierce < weapon.base_pierce + 1:
		return "deep wounds did not add pierce"
	var before_magnum := sim.aimed_shots_per_second(player, weapon, foe)
	_grant(player, ["pistol_b3_magnum"])
	var magnum := _shot_at(sim, player, foe)
	if magnum == null or magnum.damage < weapon.damage * 1.45:
		return "magnum conversion did not raise damage"
	if sim.aimed_shots_per_second(player, weapon, foe) > before_magnum * 0.9:
		return "magnum conversion did not slow the pistol"
	var armored := _foe(2, player.x, db.config.attack_line_y, 200.0, "heavy_zombie")
	var plain := _foe(3, player.x + 30.0, db.config.attack_line_y, 200.0, "heavy_zombie")
	sim.enemies = [armored, plain]
	sim.hurt_enemy(plain, 100.0, player.id, Vector2(plain.x, plain.y), "starter_pistol", "pistol")
	_grant(player, ["pistol_b4_ap"])
	sim.hurt_enemy(armored, 100.0, player.id, Vector2(armored.x, armored.y), "starter_pistol", "pistol")
	var plain_taken := 200.0 - plain.hp
	var ap_taken := 200.0 - armored.hp
	if ap_taken <= plain_taken + 2.0:
		return "armor piercing did not punch the heavy (%.1f vs %.1f)" % [ap_taken, plain_taken]
	player.gun_ranks.clear()
	_grant(player, ["pistol_b5_reaper"])
	var reaper := _shot_at(sim, player, foe)
	if reaper == null or reaper.pierce < 10:
		return "the reaper bullet did not pass through"
	reaper.extra["reaper"] = true
	var victim := _foe(4, player.x, db.config.attack_line_y, 5.0)
	var started := reaper.damage
	sim.enemies = [victim]
	Specializations.on_projectile_hit(sim, reaper, victim, Vector2(victim.x, victim.y), true)
	if reaper.damage < started * 1.4:
		return "a reaper kill did not ramp the bullet"
	player.gun_ranks.clear()
	_grant(player, ["pistol_a5_execution"])
	player.weapon_id = "starter_pistol"
	player.ammo = 4
	var marked := _foe(21, player.x, db.config.attack_line_y, 400.0)
	sim.enemies = [marked]
	var before := marked.hp
	if not Masterworks.intercept_fire(sim, player, marked, weapon):
		return "high noon did not take over the pistol"
	if marked.hp >= before:
		return "high noon did not hit the locked enemy"
	return ""


func _check_smg(db: ContentDB) -> String:
	var sim := _fresh(db, 9)
	var player := _arm(sim, "smg")
	var weapon: WeaponData = sim.weapons["smg"]
	var before := sim.magazine_size(player, weapon)
	_grant(player, ["smg_a1_mag"])
	if sim.magazine_size(player, weapon) < before + 6:
		return "extended magazine did not grow the SMG"
	var foe := _foe(1, player.x, db.config.attack_line_y, 5000.0)
	var rate := sim.aimed_shots_per_second(player, weapon, foe)
	_grant(player, ["smg_a2_cycle"])
	if sim.aimed_shots_per_second(player, weapon, foe) < rate * 1.1:
		return "rapid cycling did not speed the SMG"
	_grant(player, ["smg_a3_full"])
	player.ammo = 0
	player.reload_left = 0.0
	sim._begin_reload(player, weapon)
	player.reload_left = 0.01
	sim._finish_reload(player, weapon)
	if sim.aimed_shots_per_second(player, weapon, foe) < rate * 1.25:
		return "full auto did not speed the empty reload"
	_grant(player, ["smg_a4_spray"])
	var bounced := false
	for n in 24:
		sim.rng.seed = 200 + n
		var host := _foe(2, player.x, db.config.attack_line_y, 500.0)
		var other := _foe(3, player.x + 40.0, db.config.attack_line_y + 80.0, 500.0)
		sim.enemies = [host, other]
		player.ammo = 8
		player.cooldown = 0.0
		sim.projectiles.clear()
		sim.tick(STEP)
		for _i in 40:
			sim.tick(STEP)
			if _count(sim, "smg") > 1:
				bounced = true
				break
		if bounced:
			break
	if not bounced:
		return "spray and pray never ricocheted"
	player.gun_ranks.clear()
	_grant(player, ["smg_a5_endless"])
	player.weapon_id = "smg"
	player.ammo = 1
	for i in 15:
		var shot := ProjectileState.new()
		shot.id = 50 + i
		shot.owner_id = player.id
		shot.weapon_id = "smg"
		var body := _foe(30 + i, player.x, 800.0, 40.0)
		sim.enemies = [body]
		Specializations.on_projectile_hit(sim, shot, body, Vector2(body.x, body.y), false)
	if sim.magazine_size(player, weapon) != 0:
		return "neverending belt did not drop the magazine"
	player.gun_ranks.clear()
	_grant(player, ["smg_b5_barrage", "smg_b3_pinned", "smg_b4_cripple", "smg_b1_impact"])
	player.ammo = 4
	var pinned := _foe(70, player.x, db.config.attack_line_y, 400.0)
	for i in 4:
		var shot := ProjectileState.new()
		shot.id = 80 + i
		shot.owner_id = player.id
		shot.weapon_id = "smg"
		sim.enemies = [pinned]
		Specializations.on_projectile_hit(sim, shot, pinned, Vector2(pinned.x, pinned.y), false)
	if pinned.slow_amount < 0.29:
		return "pinned down did not heavily slow the target (%.2f)" % pinned.slow_amount
	var before_shots := sim.projectiles.size()
	for i in 16:
		var shot := ProjectileState.new()
		shot.id = 90 + i
		shot.owner_id = player.id
		shot.weapon_id = "smg"
		shot.vx = 0.0
		shot.vy = 800.0
		Specializations.on_projectile_hit(sim, shot, pinned, Vector2(pinned.x, pinned.y), false)
	var zone_shot := ProjectileState.new()
	zone_shot.owner_id = player.id
	zone_shot.weapon_id = "smg"
	zone_shot.extra["barrage_mw"] = true
	Masterworks.on_hit(sim, zone_shot, pinned, false)
	if pinned.slow_amount <= 0.0:
		return "suppression barrage did not slow the missed target"
	return ""


func _check_crossbow(db: ContentDB) -> String:
	var sim := _fresh(db, 10)
	var player := _arm(sim, "crossbow")
	var weapon: WeaponData = sim.weapons["crossbow"]
	_grant(player, ["crossbow_a1_reinforced"])
	var foe := _foe(1, player.x, db.config.attack_line_y, 2000.0)
	var shot := _shot_at(sim, player, foe)
	if shot == null or shot.damage < weapon.damage * 1.14:
		return "reinforced bolts did not raise damage"
	_grant(player, ["crossbow_a2_tips"])
	shot = _shot_at(sim, player, foe)
	if shot == null or shot.pierce < weapon.base_pierce + 1:
		return "sharpened tips did not add pierce"
	player.gun_ranks.clear()
	_grant(player, ["crossbow_a4_heavy"])
	shot = _shot_at(sim, player, foe)
	if shot == null or not bool(shot.extra.get("heavy_bolts", false)) or shot.pierce < weapon.base_pierce + 3:
		return "heavy bolts did not travel through"
	shot.extra["pass_hits"] = 2
	if Specializations.projectile_bonus(sim, shot, foe) < 1.5:
		return "heavy bolts did not grow on later targets"
	player.gun_ranks.clear()
	_grant(player, ["crossbow_a5_robin"])
	player.ammo = 0
	player.reload_left = 1.0
	var first := _foe(2, player.x, db.config.attack_line_y, 4.0)
	var nxt := _foe(3, player.x + 20.0, db.config.attack_line_y + 140.0, 400.0)
	var bolt := ProjectileState.new()
	bolt.id = 7
	bolt.owner_id = player.id
	bolt.weapon_id = "crossbow"
	bolt.damage = 150.0
	bolt.vx = 0.0
	bolt.vy = 900.0
	bolt.pierce = 2
	bolt.extra["crit"] = true
	bolt.extra["headshot"] = true
	sim.enemies = [first, nxt]
	sim.projectiles.clear()
	Specializations.on_projectile_hit(sim, bolt, first, Vector2(first.x, first.y), true)
	bolt.extra["robin"] = true
	Masterworks.on_hit(sim, bolt, first, true)
	if int(bolt.extra.get("robin_hits", 0)) < 1:
		return "robin hood did not steer the bolt onward"
	player.gun_ranks.clear()
	_grant(player, ["crossbow_b1_barbed"])
	var bleeding := _foe(4, player.x, db.config.attack_line_y, 80.0)
	var barb := ProjectileState.new()
	barb.id = 8
	barb.owner_id = player.id
	barb.weapon_id = "crossbow"
	barb.damage = 10.0
	sim.enemies = [bleeding]
	Specializations.on_projectile_hit(sim, barb, bleeding, Vector2(bleeding.x, bleeding.y), false)
	var hp := bleeding.hp
	Specializations.tick(sim, 1.0)
	if bleeding.hp >= hp - 5.0:
		return "barbed bolts did not bleed"
	player.gun_ranks.clear()
	_grant(player, ["crossbow_b2_volatile"])
	player.ammo = 1
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	var host := _foe(5, player.x, db.config.attack_line_y, 500.0)
	var side := _foe(6, player.x + 60.0, db.config.attack_line_y, 500.0)
	sim.enemies = [host, side]
	sim.projectiles.clear()
	sim.tick(STEP)
	for _i in 90:
		if sim.projectiles.is_empty():
			break
		sim.tick(STEP)
	if side.hp >= 499.0:
		return "volatile tips did not explode"
	player.gun_ranks.clear()
	_grant(player, ["crossbow_b3_incendiary", "crossbow_b4_wider", "crossbow_b5_chain"])
	var burning := _foe(7, player.x, 760.0, 40.0)
	var crowd: Array[EnemyState] = [burning]
	for i in 5:
		crowd.append(_foe(8 + i, player.x + float((i - 2) * 36), 790.0, 40.0))
	sim.enemies = crowd
	var torch := ProjectileState.new()
	torch.id = 9
	torch.owner_id = player.id
	torch.weapon_id = "crossbow"
	torch.damage = 10.0
	Specializations.on_projectile_hit(sim, torch, burning, Vector2(burning.x, burning.y), false)
	sim.hurt_enemy(burning, 80.0, player.id, Vector2(burning.x, burning.y), "crossbow", "fireball")
	if burning.hp > 0.0:
		return "the burning zombie did not die"
	var hurt := 0
	for enemy in crowd:
		if enemy.id != burning.id and enemy.hp < 40.0:
			hurt += 1
	var stuck := ProjectileState.new()
	stuck.owner_id = player.id
	stuck.weapon_id = "crossbow"
	Masterworks.on_hit(sim, stuck, crowd[1], false)
	Masterworks.tick(sim, 4.1)
	hurt = 0
	for enemy in crowd:
		if enemy.hp < 40.0:
			hurt += 1
	if hurt < 1:
		return "chain reaction did not explode into the crowd"
	if int(sim.spec_state.get("booms", 0)) > 8:
		return "chain reaction exceeded the boom cap"
	return ""


func _check_shotgun(db: ContentDB) -> String:
	var sim := _fresh(db, 11)
	var player := _arm(sim, "shotgun")
	var weapon: WeaponData = sim.weapons["shotgun"]
	_grant(player, ["shotgun_a1_buck"])
	var foe := _foe(1, player.x, db.config.attack_line_y, 2000.0)
	var shot := _shot_at(sim, player, foe)
	if shot == null or shot.damage < weapon.damage * 1.14:
		return "buckshot did not raise pellet damage"
	var wide := sim.cone_degrees(player, foe)
	_grant(player, ["shotgun_a2_choke"])
	if sim.cone_degrees(player, foe) >= wide - 1.0:
		return "tight choke did not shrink the spread"
	player.gun_ranks.clear()
	_grant(player, ["shotgun_a3_double"])
	var spec: Dictionary = sim.spec_state["players"][str(player.id)]
	spec["shots"] = 0
	var counts: Array[int] = []
	for _n in 4:
		player.ammo = 2
		player.cooldown = 0.0
		sim.projectiles.clear()
		sim.enemies = [foe]
		foe.hp = 2000.0
		sim.tick(STEP)
		counts.append(_count(sim, "shotgun"))
	if counts[0] != 7 or counts[3] < 14:
		return "double load counts were %s" % str(counts)
	player.gun_ranks.clear()
	_grant(player, ["shotgun_a4_brutal"])
	var close := _foe(2, player.x, db.config.attack_line_y, 200.0)
	var y_before := close.y
	var pellet := ProjectileState.new()
	pellet.id = 3
	pellet.owner_id = player.id
	pellet.weapon_id = "shotgun"
	pellet.damage = 20.0
	pellet.origin_x = player.x
	pellet.origin_y = sim.muzzle_position(player).y
	sim.enemies = [close]
	Specializations.on_projectile_hit(sim, pellet, close, Vector2(close.x, close.y), false)
	if close.y <= y_before + 20.0:
		return "brutal impact did not knock the zombie back"
	player.gun_ranks.clear()
	_grant(player, ["shotgun_a5_point"])
	var killed := _foe(4, player.x, db.config.attack_line_y, 4.0)
	var bystander := _foe(5, player.x + 40.0, db.config.attack_line_y + 20.0, 200.0)
	var blast := ProjectileState.new()
	blast.id = 6
	blast.owner_id = player.id
	blast.weapon_id = "shotgun"
	blast.damage = 40.0
	blast.origin_x = sim.muzzle_position(player).x
	blast.origin_y = sim.muzzle_position(player).y
	blast.extra["shell"] = 1
	sim.enemies = [killed, bystander]
	Specializations.on_projectile_hit(sim, blast, killed, Vector2(killed.x, killed.y), true)
	if not Masterworks.intercept_fire(sim, player, killed, weapon):
		return "point-blank catastrophe did not take the shotgun"
	if bystander.hp >= 199.0 and bystander.stun_left <= 0.0:
		return "point-blank shockwave missed the neighbor"
	player.gun_ranks.clear()
	_grant(player, ["shotgun_b5_bowl"])
	var pin := _foe(7, player.x, 700.0, 80.0)
	var next := _foe(8, player.x, 736.0, 80.0)
	var ball := ProjectileState.new()
	ball.id = 9
	ball.owner_id = player.id
	ball.weapon_id = "shotgun"
	ball.damage = 20.0
	ball.vx = 0.0
	ball.vy = 400.0
	ball.origin_x = player.x
	ball.origin_y = 200.0
	sim.enemies = [pin, next]
	if not Masterworks.intercept_fire(sim, player, pin, weapon):
		return "bowling alley did not roll the skull"
	for _i in 180:
		Masterworks.tick(sim, STEP)
	if next.hp >= 79.0 and pin.hp >= 79.0:
		return "bowling alley did not knock a zombie into the next one"
	player.gun_ranks.clear()
	_grant(player, ["shotgun_b2_pellets"])
	player.ammo = 2
	player.cooldown = 0.0
	player.reload_left = 0.0
	player.reload_duration = 0.0
	sim.projectiles.clear()
	sim.enemies = [_foe(9, player.x, db.config.attack_line_y, 2000.0)]
	sim.tick(STEP)
	if _count(sim, "shotgun") != 9:
		return "extra pellets fired %d" % _count(sim, "shotgun")
	return ""


func _check_rifle(db: ContentDB) -> String:
	var sim := _fresh(db, 12)
	var player := _arm(sim, "rifle")
	var weapon: WeaponData = sim.weapons["rifle"]
	var foe := _foe(1, player.x, db.config.spawn_y, 2000.0)
	var bare := sim.cone_degrees(player, foe)
	_grant(player, ["rifle_a1_sights"])
	if sim.cone_degrees(player, foe) >= bare - 0.5:
		return "improved sights did not tighten the rifle (%.2f to %.2f)" % [bare, sim.cone_degrees(player, foe)]
	_grant(player, ["rifle_a2_acquire"])
	Specializations.prepare_fire(sim, player, weapon)
	for i in 4:
		var shot := ProjectileState.new()
		shot.id = 10 + i
		shot.owner_id = player.id
		shot.weapon_id = "rifle"
		sim.enemies = [foe]
		Specializations.on_projectile_hit(sim, shot, foe, Vector2(foe.x, foe.y), false)
	if Specializations.crit_chance_bonus(sim, player, weapon) < 0.11:
		return "target acquisition did not raise crit chance"
	_grant(player, ["rifle_a3_precision"])
	if Specializations.crit_damage_bonus(sim, player, weapon) < 0.74:
		return "precision rounds did not add crit damage"
	_grant(player, ["rifle_a4_ap"])
	var ap := _shot_at(sim, player, foe)
	if ap == null or ap.pierce < weapon.base_pierce + 1:
		return "rifle armor piercing did not add pierce"
	var heavy := _foe(2, player.x, db.config.attack_line_y, 300.0, "heavy_zombie")
	var soft := _foe(3, player.x + 40.0, db.config.attack_line_y, 300.0, "heavy_zombie")
	sim.enemies = [heavy, soft]
	player.gun_ranks.erase("rifle_a4_ap")
	sim.hurt_enemy(soft, 100.0, player.id, Vector2(soft.x, soft.y), "rifle", "rifle")
	_grant(player, ["rifle_a4_ap"])
	sim.hurt_enemy(heavy, 100.0, player.id, Vector2(heavy.x, heavy.y), "rifle", "rifle")
	if heavy.hp >= soft.hp - 1.0:
		return "rifle armor piercing did not ignore armor"
	player.gun_ranks.clear()
	_grant(player, ["rifle_a5_chain"])
	var marked := _foe(4, player.x, db.config.attack_line_y, 4.0)
	var nxt := _foe(5, player.x + 10.0, db.config.attack_line_y + 160.0, 400.0)
	var round := ProjectileState.new()
	round.id = 15
	round.owner_id = player.id
	round.weapon_id = "rifle"
	round.damage = 80.0
	round.vx = 0.0
	round.vy = 900.0
	round.pierce = 2
	round.extra["crit"] = true
	round.extra["headshot"] = true
	sim.enemies = [marked, nxt]
	sim.projectiles.clear()
	player.priority_enemy_id = marked.id
	player.priority_time = 2.0
	var hp_before := nxt.hp
	if not Masterworks.intercept_fire(sim, player, marked, weapon):
		return "deadeye chain did not fire the beam"
	Masterworks.intercept_fire(sim, player, marked, weapon)
	Masterworks.intercept_fire(sim, player, marked, weapon)
	if marked.hp > 0.0 and nxt.hp >= hp_before:
		return "deadeye chain did not mark the next zombie"
	player.gun_ranks.clear()
	_grant(player, ["rifle_b1_recoil", "rifle_b3_overdrive"])
	for _i in 6:
		Specializations.prepare_fire(sim, player, weapon)
	if Specializations.extra_tighten(sim, player, weapon) < 1.0:
		return "recoil control did not settle sustained fire"
	if Specializations.rate_scale(sim, player, weapon) < 1.15:
		return "overdrive did not speed sustained fire"
	var mag := sim.magazine_size(player, weapon)
	_grant(player, ["rifle_b2_mag"])
	if sim.magazine_size(player, weapon) <= mag:
		return "rifle extended magazine did not grow"
	_grant(player, ["rifle_b4_hollow"])
	var hollow := ProjectileState.new()
	hollow.extra["hollow"] = true
	var regular := _foe(6, player.x, 700.0, 100.0)
	if Specializations.projectile_bonus(sim, hollow, regular) < 1.15:
		return "hollow point did not bonus regular zombies"
	_grant(player, ["rifle_b5_frenzy"])
	var state: Dictionary = sim.spec_state["players"][str(player.id)]
	state["frenzy"] = 6
	state["frenzy_left"] = 4.0
	player.ammo = 4
	player.cooldown = 0.0
	sim.projectiles.clear()
	sim.enemies = [regular]
	sim.tick(STEP)
	if not Masterworks.intercept_fire(sim, player, regular, weapon) or _count(sim, "rifle") < 3:
		return "bullet frenzy did not add a burst"
	state["frenzy_left"] = 0.05
	Specializations.tick(sim, 0.2)
	if int(state.get("frenzy", 0)) != 0:
		return "the frenzy streak did not reset"
	return ""


func _check_other_guns(db: ContentDB) -> String:
	var sim := _fresh(db, 13)
	var player := sim.players[0]
	for n in 8:
		sim.rng.seed = 300 + n
		var offer := sim._roll_offer(player, [])
		for id in offer:
			if not sim.weapon_upgrades.has(id):
				continue
			var rank: WeaponUpgradeData = sim.weapon_upgrades[id]
			if rank.weapon_id != "starter_pistol":
				return "unowned %s entered the level-up pool" % rank.weapon_id
	_own(player, "revolver")
	var open := Specializations.eligible_weapon_upgrades(sim, player)
	if not open.has("revolver_a1_polish") or open.has("pumpkin_a1_gourds") or open.has("tesla_a1_welder"):
		return "revolver ownership did not open only that gun's ranks"
	sim.wave_index = 11
	_grant(player, ["revolver_a1_polish", "revolver_a2_speed", "revolver_a3_hair"])
	var next := Specializations.eligible_weapon_upgrades(sim, player)
	if next.has("revolver_a4_sixth") or next.has("revolver_b1_gleam"):
		return "revolver masterwork was still a level-up card"
	sim.phase = GameSimulation.Phase.SHOP
	sim.wave_index = 14
	player.coins = 400
	if not sim.command_buy_upgrade(player.id, "revolver_a4_sixth"):
		return "could not forge the revolver masterwork"
	if int(player.gun_ranks.get("revolver_a4_sixth", 0)) != 1:
		return "revolver masterwork was not stored"
	return ""


func _count(sim: GameSimulation, weapon_id: String) -> int:
	var count := 0
	for shot in sim.projectiles:
		if shot.weapon_id == weapon_id:
			count += 1
	return count
