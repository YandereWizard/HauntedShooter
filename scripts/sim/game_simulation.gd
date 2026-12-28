extends RefCounted
class_name GameSimulation

## Host-side match simulation. It has no nodes, no drawing, and no idea which
## participant is sitting at this machine. Views read the state (or a snapshot)
## and turn it into sprites. Solo play ticks this locally. In co-op the host
## ticks it and sends [method snapshot] to clients.
##
## Level-up and the shop are match-wide pauses: [method tick] does not move the
## hill during either. A menu pause can call [method set_menu_hold] and the same
## gate freezes combat and the shop's ready timeout together.

enum Phase { PREP, COMBAT, WON, LOST, LEVEL_UP, SHOP, PICK }

const STEP_HINT := 1.0 / 60.0
## Shops open after these cleared waves. Wave 30 is the win, so it does not.
const SHOP_CLEARS: Array[int] = [5, 10, 15, 20, 25]
const BANSHEE_PHASE := 0.8
const BANSHEE_PHASE_GAP := 4.4
const BANSHEE_SLOW := 0.25
const BANSHEE_SLOW_TIME := 2.0
## Backline shriek. Nearby non-boss undead haste, then the porch lights dip.
const BANSHEE_HASTE := 0.22
const BANSHEE_HASTE_TIME := 3.0
const BANSHEE_SHRIEK_RADIUS := 280.0
const BANSHEE_SHRIEK_GAP := 7.4
const BANSHEE_SHRIEK_TELEGRAPH := 0.70
const BANSHEE_PORCH_DIM := 1.35
## Coffin spill at the gate. Early kills downrange shatter the box and spill nothing.
const COFFIN_SPILL := 2
const COFFIN_FRAGILE := 0.58
const COFFIN_GATE_PAD := 28.0
## Trolls knit back together after this many seconds without a hit.
const TROLL_REGEN_DELAY := 2.2
const TROLL_REGEN_RATE := 3.5
## Crawlers scramble the last stretch of the hill.
const CRAWLER_LUNGE_RANGE := 170.0
const CRAWLER_LUNGE_SCALE := 1.45
## A wounded ghoul sprints for a short burst.
const GHOUL_FRENZY_TIME := 1.6
const GHOUL_FRENZY_SCALE := 1.28
## Shovel and slam hits chew defenses harder than a bite on the house.
const BRUTE_DEFENSE_SCALE := 1.60
const COLOSSUS_DEFENSE_SCALE := 1.45
## World pixels the banshee's hem sits above her shadow, before depth scale.
const BANSHEE_LIFT := 34.0
## Muzzle-to-body distance where the shot is already there, so the defender
## plants instead of chasing the body along the roof. A zombie on the attack
## line sits about 370px below the muzzle. This covers that porch and a short
## step to either side. A body still climbing the hill, or across the deck,
## is far enough that the defender keeps walking into the shot.
const PLANT_RANGE := 440.0
## Extra distance kept once the feet are already planted. A body that drifts
## a step past the line does not restart the walk.
const PLANT_HOLD := 80.0
## Horizontal slack. Inside this, the body is already in front of the barrel
## or the defender has reached the firing slot, so the rest is pacing.
const PLANT_ALIGN := 72.0
const PLANT_ALIGN_HOLD := 56.0

var config: MatchConfig
var enemy_defs: Dictionary = {}
var weapons: Dictionary = {}
var waves: Array = []
## Character upgrades live on each defender. XP and the level are shared.
## Weapon upgrades stay a separate set and are bought in the shop.
var upgrades: Dictionary = {}
var weapon_upgrades: Dictionary = {}
var defense_defs: Dictionary = {}
## id -> {owned: bool, hp: float}. Shared by the team.
var defense_state: Dictionary = {}
var abilities: Dictionary = {}
var ability_upgrades: Dictionary = {}
var shop_time: float = 0.0
var pick_time: float = 0.0
var purchase_log: Array[String] = []
var flasks: Array = []
var salts: Array = []
var splashes: Array = []
var bells: Array = []
var briars: Array = []
## Temporary Holy Prayer absorb. Shared by the house, snapshotted for co-op.
var house_shield: float = 0.0
var house_shield_max: float = 0.0
var house_shield_left: float = 0.0
var house_shield_duration: float = 0.0
var house_shield_slow: float = 0.0
var house_shield_stun: float = 0.0
var house_shield_repair: float = 0.0
var next_effect_id: int = 1
## Menu pause. While set, combat and the shop countdown both hold still.
var menu_hold: bool = false
var progression: ProgressionData
var level: int = 1
var xp: float = 0.0
var pending_level_ups: int = 0
var status_state: Dictionary = {}
var masterwork_state: Dictionary = {}
var house_works: Dictionary = {}
var pledges: Dictionary = {}
var masonry_bought: int = 0
var masonry_shop: int = 0
var tithe_healed: float = 0.0
var tithe_bank: int = 0
var scavenger_discount_used: bool = false
var warden_ward: float = 0.0
var warden_ward_left: float = 0.0
var warden_ward_used: bool = false
var wave_players: int = 1
var level_up_time: float = 0.0
var lantern_tier: int = 0
var drill_tier: int = 0
## Potting Shed placements. Host-owned, snapshotted for co-op.
var trap_state: Dictionary = {}
## Shared Attic Contraption. Host-owned, snapshotted for co-op.
var contraption_state: Dictionary = {}
## Devil's Bargain vote, curse, and stretch payout. Host-owned, snapshotted.
var bargain_state: Dictionary = {}
## Blood Moon mutator ids for this run. Empty is the classic night.
var mutators: Array[String] = []
## Stage this run is defending. Presentation reads it on the stats card.
var stage_id: String = "northgate"
## classic, endless, daily, or weekly. Empty stays the classic night.
var run_mode: String = "classic"
var endless_active: bool = false
## Authored table length. Endless appends generated waves after this.
var authored_wave_count: int = 30
## Challenge-only mutators. Blood Moon ids stay on [member mutators].
var challenge_mutators: Array[String] = []
var challenge_key: String = ""
var challenge_seed: int = 0
## Feat counters for badges. Snapshotted so co-op clients agree.
var feat_trap_kills: int = 0
var feat_trap_triggers: int = 0
var feat_bosses_this_wave: int = 0
## Permanent meta. Isolated tests leave enforcement off and the bonuses at 0.
var meta_enforce_unlocks: bool = false
## Sandbox Mode lifts account and wave gates so every gun can be bought from the first shop.
var sandbox_unlock_all: bool = false
var meta_house_bonus: float = 0.0
var meta_xp_bonus: float = 0.0

var phase: Phase = Phase.PREP
var phase_time: float = 0.0
var wave_index: int = 0
var house_hp: float = 1.0
var kills: int = 0
var wave_size: int = 0
var wave_killed: int = 0
## Every body that entered the hill this match, including coffin spills.
var bodies_spawned: int = 0
var damage_to_house: float = 0.0
## Window-neighbour kills. Not included in any defender's personal kill count.
var survivor_kills: int = 0
## Boards and the gate. Repairs and window survivors are not counted here.
var defenses_bought: int = 0
## Seconds the match has been running. Menu and level-up pauses do not count.
var match_time: float = 0.0
var spawn_timer: float = 0.0
var spawn_queue: Array[String] = []
## Bodies already released in the current squad. Squads of 3-4 keep the
## wave's average spawn interval, with a short gap inside and a breath after.
var spawn_in_squad: int = 0
var spawn_squad_size: int = 3
## Boss waves hold the hill quiet for 6 s before the Colossus walks on.
var boss_quiet_done: bool = false
var next_enemy_id: int = 1
var next_projectile_id: int = 1
## Shootable brass-note orbs fired by The Choirless Bishop.
var bishop_notes: Array = []
var next_note_id: int = 1

var players: Array[PlayerState] = []
var enemies: Array[EnemyState] = []
var projectiles: Array[ProjectileState] = []
## Coffin bearers who died this tick and have not opened yet.
var _pending_coffins: Array = []
## Seconds the porch lights stay dimmed after a banshee shriek.
var porch_dim_left: float = 0.0
## Coffin bearers who burst at the gate with no killer. Counted in [member kills].
var uncredited_kills: int = 0
## Shared window neighbours. Empty slots stay in the array so the shop and
## the snapshot always have one row per upper window.
var survivors: Array[SurvivorState] = []
## Coil gun runtime: charge, arc counts, balls, raised pals, and zap marks.
## Owned by TeslaGun so a gun swap stays a normal weapon id.
var tesla_state: Dictionary = {}
## Censer, pumpkin, and organ runtime. Owned by HordeGuns.
var horde_state: Dictionary = {}
## Shotgun bats, salt, stakes, gravestones, and revolver timers. Owned by BatchGuns.
var batch_state: Dictionary = {}
## Chandelier wax, phonograph vinyl, and toaster slugs. Owned by WackyGuns.
var wacky_state: Dictionary = {}
## Level-up specialization timers: streaks, burns, bleeds, and launched bodies.
var spec_state: Dictionary = {}
## Damage actually applied, by weapon id. The smoke report reads this.
var damage_by_weapon: Dictionary = {}

var rng := RandomNumberGenerator.new()
## Shot deviation only. Kept off [member rng] so a cone roll does not move spawns.
var aim_rng := RandomNumberGenerator.new()
## Shop gun offers only. Seeded from the match seed so a visit is deterministic,
## and kept off [member rng] so drawing three guns does not move later spawns.
var offer_rng := RandomNumberGenerator.new()
const GUN_OFFER_COUNT := 3
var events: Array = []

func setup(
	match_config: MatchConfig,
	enemy_map: Dictionary,
	weapon_map: Dictionary,
	wave_list: Array,
	seed_value: int,
	player_count: int = 1,
	upgrade_map: Dictionary = {},
	progression_data: ProgressionData = null,
	weapon_upgrade_map: Dictionary = {},
	defense_map: Dictionary = {},
	ability_map: Dictionary = {},
	ability_upgrade_map: Dictionary = {}
) -> void:
	config = match_config
	enemy_defs = enemy_map
	weapons = weapon_map
	waves = wave_list.duplicate()
	authored_wave_count = waves.size()
	upgrades = upgrade_map
	weapon_upgrades = weapon_upgrade_map
	defense_defs = defense_map
	abilities = ability_map
	ability_upgrades = ability_upgrade_map
	progression = progression_data
	if waves.is_empty():
		push_error("GameSimulation.setup requires at least one wave")
	rng.seed = seed_value
	aim_rng.seed = seed_value + 7919
	offer_rng.seed = seed_value + 40543
	phase = Phase.PICK if not abilities.is_empty() else Phase.PREP
	phase_time = 0.0
	wave_index = 0
	house_hp = 580.0
	clear_house_shield(false)
	kills = 0
	wave_size = 0
	wave_killed = 0
	bodies_spawned = 0
	damage_to_house = 0.0
	survivor_kills = 0
	defenses_bought = 0
	match_time = 0.0
	spawn_timer = 0.0
	spawn_queue = []
	spawn_in_squad = 0
	spawn_squad_size = 3
	boss_quiet_done = false
	next_enemy_id = 1
	next_projectile_id = 1
	ChoirlessBishop.reset(self)
	players = []
	enemies = []
	projectiles = []
	_pending_coffins = []
	porch_dim_left = 0.0
	uncredited_kills = 0
	_reset_survivors()
	events = []
	level = 1
	xp = 0.0
	pending_level_ups = 0
	shop_time = 0.0
	pick_time = 0.0
	purchase_log = []
	menu_hold = false
	flasks = []
	salts = []
	splashes = []
	bells = []
	briars = []
	next_effect_id = 1
	TeslaGun.reset(self)
	HordeGuns.reset(self)
	BatchGuns.reset(self)
	WackyGuns.reset(self)
	Specializations.reset(self)
	StatusRules.reset(self)
	Masterworks.reset(self)
	HouseWorks.reset(self)
	Traps.reset(self)
	AtticContraption.reset(self)
	DevilsBargain.reset(self)
	damage_by_weapon = {}
	defense_state = {}
	for defense_id in defense_defs.keys():
		defense_state[str(defense_id)] = {"owned": false, "hp": 0.0}
	var count := maxi(player_count, 1)
	for i in count:
		var player := PlayerState.new()
		player.id = i + 1
		player.x = _spread_x(i, count)
		player.goal_x = player.x
		player.coat = i % 4
		player.skin = -1
		player.display_name = "Defender" if count == 1 else "Defender %d" % (i + 1)
		player.active = true
		player.weapon_id = config.starting_weapon_id
		player.owned_weapons = [player.weapon_id]
		player.take_gun(player.weapon_id)
		var starter: WeaponData = weapons.get(player.weapon_id)
		player.ammo = starter.magazine_size if starter != null else 0
		player.ammo_by_gun[player.weapon_id] = player.ammo
		player.coins = 0
		player.coin_cents = 0
		player.focus_gun = player.weapon_id
		player.shop_ready = false
		player.ability_id = ""
		player.ability_charge = 0
		player.ability_left = 0.0
		player.pick_ready = false
		players.append(player)
	house_hp = house_max()
	wave_players = players.size()
	mutators = []
	stage_id = "northgate"
	run_mode = "classic"
	endless_active = false
	challenge_mutators = []
	challenge_key = ""
	challenge_seed = 0
	feat_trap_kills = 0
	feat_trap_triggers = 0
	feat_bosses_this_wave = 0
	meta_enforce_unlocks = false
	sandbox_unlock_all = false
	meta_house_bonus = 0.0
	meta_xp_bonus = 0.0
	if phase == Phase.PICK:
		events.append({"kind": "pick", "timeout": AbilityRules.PICK_TIMEOUT})
	else:
		events.append({"kind": "prep", "wave": 1})


## Apply lobby choices after [method setup]. Empty mutators leave the night unchanged.
func configure_run(mutator_ids = [], stage_key: String = "northgate") -> void:
	mutators = BloodMoon.sanitize(mutator_ids)
	stage_id = StageCatalog.resolve_id(stage_key)


## Endless, Daily, and Weekly sit on top of [method configure_run]. Classic
## nights leave this unused so the thirty-wave win stays unchanged.
func configure_mode(mode: String = "classic", card: Dictionary = {}) -> void:
	run_mode = str(mode).strip_edges()
	if run_mode == "":
		run_mode = "classic"
	endless_active = EndlessMode.is_mode(run_mode)
	challenge_mutators = []
	challenge_key = ""
	challenge_seed = 0
	if ChallengeRuns.is_mode(run_mode):
		var challenge := card if not card.is_empty() else ChallengeRuns.card_for(run_mode)
		mutators = BloodMoon.sanitize(challenge.get("blood_moon", []))
		ChallengeRuns.apply_to_sim(self, challenge)
		if int(challenge.get("seed", 0)) != 0:
			rng.seed = int(challenge.get("seed", rng.seed))
			aim_rng.seed = int(rng.seed) + 7919
			offer_rng.seed = int(rng.seed) + 40543
	if endless_active:
		EndlessMode.ensure_wave(self, authored_wave_count + 5)
	house_hp = house_max()


func note_trap_trigger() -> void:
	feat_trap_triggers += 1


## Apply permanent upgrades and weapon unlocks after [method setup].
## Isolated tests skip this and keep the classic night.
func apply_meta_loadouts(loadouts: Array) -> void:
	meta_enforce_unlocks = false
	sandbox_unlock_all = false
	meta_house_bonus = 0.0
	meta_xp_bonus = 0.0
	var house := 0.0
	var xp_bonus := 0.0
	for i in players.size():
		var player := players[i]
		var loadout: Dictionary = MetaProgression.isolated_loadout()
		if i < loadouts.size() and typeof(loadouts[i]) == TYPE_DICTIONARY:
			loadout = loadouts[i]
		if bool(loadout.get("enforce_unlocks", false)):
			meta_enforce_unlocks = true
		if bool(loadout.get("sandbox_unlock_all", false)):
			sandbox_unlock_all = true
		player.meta_damage = maxf(float(loadout.get("damage", 0.0)), 0.0)
		player.meta_reload = maxf(float(loadout.get("reload", 0.0)), 0.0)
		player.meta_coin = maxf(float(loadout.get("coin", 0.0)), 0.0)
		player.meta_start_coins = maxi(int(loadout.get("start_coins", 0)), 0)
		player.meta_unlocked = []
		for weapon_id in loadout.get("unlocked_weapons", []):
			player.meta_unlocked.append(str(weapon_id))
		house = maxf(house, maxf(float(loadout.get("house_hp", 0.0)), 0.0))
		xp_bonus = maxf(xp_bonus, maxf(float(loadout.get("xp", 0.0)), 0.0))
		if player.meta_start_coins > 0:
			player.coins = player.meta_start_coins
			player.coin_cents = player.coins * 100
	meta_house_bonus = house
	meta_xp_bonus = xp_bonus
	house_hp = house_max()


func house_max() -> float:
	var bonus := 40.0 * float(HouseWorks.tier(self, "foundations")) * RunRules.shared_scale(players.size())
	var total := float(RunRules.house_max_hp(players.size())) + bonus + meta_house_bonus
	return total * ChallengeRuns.house_scale(self)


func _prayer_covers_defenses() -> bool:
	for player in players:
		if player.ability_id != "prayer":
			continue
		var up := AbilityRules.upgrade_for(self, "prayer")
		if AbilityRules.stacks_of(player, up) >= 3:
			return true
	return false


func enemy_blend() -> float:
	if config == null:
		return RunRules.DEFAULT_ENEMY_BLEND
	return clampf(config.enemy_blend, 0.0, 1.0)


func house_shield_on() -> bool:
	return house_shield > 0.05 and house_shield_left > 0.0


func clear_house_shield(_held: bool = false) -> void:
	house_shield = 0.0
	house_shield_max = 0.0
	house_shield_left = 0.0
	house_shield_duration = 0.0
	house_shield_slow = 0.0
	house_shield_stun = 0.0
	house_shield_repair = 0.0

func set_menu_hold(held: bool) -> void:
	menu_hold = held


func defense_owned(id: String) -> bool:
	var row: Dictionary = defense_state.get(id, {})
	return bool(row.get("owned", false))


func defense_hp(id: String) -> float:
	return float(defense_state.get(id, {}).get("hp", 0.0))


func defense_max(id: String) -> float:
	if id == "boards" or id == "gate":
		if HouseWorks.tier(self, id) > 0:
			return HouseWorks.defense_hp_for(self, id)
	var data: DefenseData = defense_defs.get(id)
	if data == null:
		return 0.0
	var hp := data.max_hp
	if id == "gate":
		hp *= BloodMoon.gate_hp_scale(mutators)
	return hp


func defense_missing(id: String) -> float:
	return maxf(defense_max(id) - defense_hp(id), 0.0)


## Wave number the hill is on, or the wave that just cleared while the shop is open.
func reached_wave() -> int:
	return wave_index + 1


func shot_range(base: float) -> float:
	if base <= 0.0:
		return base
	return base * BloodMoon.range_scale(mutators) * ChallengeRuns.range_scale(self)


func weapon_unlocked(data: WeaponData) -> bool:
	if data == null:
		return false
	if sandbox_unlock_all:
		return true
	if data.unlock_wave <= 0:
		return true
	return reached_wave() >= data.unlock_wave


func weapon_meta_unlocked(player: PlayerState, data: WeaponData) -> bool:
	if data == null:
		return false
	if sandbox_unlock_all:
		return true
	if not meta_enforce_unlocks:
		return true
	if player == null:
		return false
	if data.id == config.starting_weapon_id:
		return true
	if player.meta_unlocked.is_empty():
		return true
	return player.meta_unlocked.has(data.id)


func weapon_available(player: PlayerState, data: WeaponData) -> bool:
	return weapon_unlocked(data) and weapon_meta_unlocked(player, data)


func repair_price(id: String, full: bool) -> int:
	var data: DefenseData = defense_defs.get(id)
	if data == null or not defense_owned(id):
		return 0
	var missing := defense_missing(id)
	var heal := missing if full else missing * 0.5
	return Economy.repair_cost(heal, data.repair_per_hp)


func tick(delta: float) -> void:
	if phase == Phase.WON or phase == Phase.LOST:
		return
	# A menu pause stacks with the shop and with level-up: neither countdown
	# nor the hill advances while it is held.
	if menu_hold:
		return
	if phase == Phase.LEVEL_UP:
		match_time += delta
		_tick_level_up(delta)
		return
	if phase == Phase.SHOP:
		match_time += delta
		_tick_shop(delta)
		return
	if phase == Phase.PICK:
		match_time += delta
		_tick_pick(delta)
		return
	delta = clampf(delta, 0.0, 0.05)
	if delta <= 0.0:
		return
	match_time += delta
	if events.size() > 48:
		events = events.slice(events.size() - 24)
	if phase == Phase.PREP:
		phase_time += delta
		_tick_players(delta, false)
		_tick_survivors(delta, false)
		Traps.tick(self, delta)
		AtticContraption.tick(self, delta)
		if phase_time >= config.prep_seconds:
			_begin_combat()
		return
	phase_time += delta
	_spawn(delta)
	_tick_banshees(delta)
	LanternWisp.tick(self, delta)
	_tick_roster(delta)
	Rindwalker.tick(self, delta)
	ChoirlessBishop.tick(self, delta)
	Traps.tick(self, delta)
	AtticContraption.tick(self, delta)
	AbilityRules.tick_status(self, delta)
	StatusRules.tick(self, delta)
	Callings.tick(self, delta)
	Specializations.tick(self, delta)
	Masterworks.tick(self, delta)
	_move_enemies(delta)
	_tick_knock(delta)
	_tick_players(delta, true)
	_tick_survivors(delta, true)
	_tick_projectiles(delta)
	AbilityRules.tick_effects(self, delta)
	TeslaGun.tick_world(self, delta)
	HordeGuns.tick_world(self, delta)
	BatchGuns.tick_world(self, delta)
	WackyGuns.tick_world(self, delta)
	_flush_coffins()
	_remove_dead()
	_enemy_attacks(delta)
	if house_hp <= 0.0:
		house_hp = 0.0
		phase = Phase.LOST
		projectiles.clear()
		AbilityRules.clear_effects(self)
		DevilsBargain.settle(self, false)
		events.append({"kind": "lost", "wave": wave_index + 1, "kills": kills})
		return
	if _open_level_up_if_needed():
		return
	if spawn_queue.is_empty() and enemies.is_empty():
		_advance_after_clear()

func consume_events() -> Array:
	var out := events.duplicate()
	events.clear()
	return out

func command_priority(player_id: int, enemy_id: int) -> void:
	if phase != Phase.COMBAT:
		return
	var player := player_by_id(player_id)
	var enemy := enemy_by_id(enemy_id)
	if player == null or not player.active or enemy == null or enemy.hp <= 0.0:
		return
	if is_untargetable(enemy):
		return
	player.priority_enemy_id = enemy_id
	player.priority_gourd_id = -1
	player.gourd_aim_left = 0.0
	player.priority_time = DevilsBargain.mark_seconds(self, 2.5 if lantern_tier >= 1 else config.priority_seconds)
	if lantern_tier >= 2:
		StatusRules.mark_status(self, enemy, "marked", DevilsBargain.mark_seconds(self, config.priority_seconds), player)

func player_by_id(player_id: int) -> PlayerState:
	for player in players:
		if player.id == player_id:
			return player
	return null

func enemy_by_id(enemy_id: int) -> EnemyState:
	for enemy in enemies:
		if enemy.id == enemy_id:
			return enemy
	return null

func target_for(player: PlayerState) -> EnemyState:
	if player.priority_time > 0.0:
		var pinned := enemy_by_id(player.priority_enemy_id)
		if pinned != null and pinned.hp > 0.0 and not is_untargetable(pinned):
			return pinned
		if pinned == null or pinned.hp <= 0.0:
			player.priority_time = 0.0
			player.priority_enemy_id = -1
	return nearest_enemy(player)

## Read-only target query for views. Does not change priority timers.
func current_target(player: PlayerState) -> EnemyState:
	if player.priority_time > 0.0:
		var pinned := enemy_by_id(player.priority_enemy_id)
		if pinned != null and pinned.hp > 0.0 and not is_untargetable(pinned):
			return pinned
	return nearest_enemy(player)

func nearest_enemy(player: PlayerState) -> EnemyState:
	# Name kept for views and tests. Scoring lives in DefenderTacticalBrain:
	# bosses, house-breachers, and flankers beat distant stragglers.
	return DefenderTacticalBrain.pick_target(self, player)

func enemies_remaining() -> int:
	var alive := 0
	for enemy in enemies:
		if enemy.hp > 0.0:
			alive += 1
	return alive + spawn_queue.size()

## 1 at the house, 0.67 at the far spawn. Fire Rate stacks multiply both ends.
const AIM_FAR_SCALE := 0.67

func aimed_shots_per_second(player: PlayerState, weapon: WeaponData, target: EnemyState) -> float:
	if weapon == null:
		return 0.05
	var stacks := 1.0 + _stat_sum(player, UpgradeData.Stat.FIRE_RATE)
	stacks += Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.FIRE_RATE, weapon_upgrades)
	if WackyGuns.handles(weapon):
		return WackyGuns.shots_per_second(self, player, weapon)
	var rate := Gunfire.aimed_rate(weapon, stacks, aim_distance_t(player, target))
	rate *= Specializations.rate_scale(self, player, weapon)
	if player.fire_slow_left > 0.0:
		rate *= 1.0 - clampf(player.fire_slow_amount, 0.0, 0.8)
	return rate

func aim_rate_scale(player: PlayerState, target: EnemyState) -> float:
	return _aim_blend(player, target, AIM_FAR_SCALE)

func aim_scale_for(player: PlayerState, target: EnemyState, weapon: WeaponData) -> float:
	if weapon == null or player == null or target == null:
		return 1.0
	var close_iv := Gunfire.base_shot_interval(weapon, 0.0)
	var interval := Gunfire.base_shot_interval(weapon, aim_distance_t(player, target))
	return clampf(close_iv / maxf(interval, 0.0001), 0.05, 1.0)

## 0 at the house, 1 at the far spawn. Smoothstep, same curve as the fire-rate blend.
func aim_distance_t(player: PlayerState, target: EnemyState) -> float:
	if player == null or target == null:
		return 0.0
	return _distance_t_from(muzzle_position(player), target, player.x)

func _distance_t_from(muzzle: Vector2, target: EnemyState, anchor_x: float) -> float:
	if target == null:
		return 0.0
	var dist := muzzle.distance_to(_body_center(target))
	var near_d := _anchor_distance(muzzle, anchor_x, config.attack_line_y)
	var far_d := _anchor_distance(muzzle, anchor_x, config.spawn_y)
	if far_d <= near_d + 1.0:
		return 0.0
	var t := clampf((dist - near_d) / (far_d - near_d), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## Current cone half-angle in degrees. Reads sim state only; the view does not roll it.
func cone_degrees(player: PlayerState, target: EnemyState) -> float:
	var weapon: WeaponData = weapons.get(player.weapon_id) if player != null else null
	if weapon == null:
		return Gunfire.MIN_CONE_DEGREES
	var totals := Gunfire.accuracy_totals(player, weapon.id, weapon_upgrades)
	return Gunfire.cone_degrees(
		weapon,
		_stat_sum(player, UpgradeData.Stat.SPREAD),
		float(totals["tighten"]) + Specializations.extra_tighten(self, player, weapon),
		player.bloom,
		aim_distance_t(player, target)
	)

func _aim_blend(player: PlayerState, target: EnemyState, far_scale: float) -> float:
	if player == null or target == null:
		return 1.0
	return lerpf(1.0, far_scale, aim_distance_t(player, target))

func _anchor_distance(muzzle: Vector2, anchor_x: float, feet_y: float) -> float:
	var height := 108.0 * config.depth_scale(feet_y)
	var center := Vector2(anchor_x, feet_y - height * 0.45)
	return muzzle.distance_to(center)

func muzzle_position(player: PlayerState) -> Vector2:
	var weapon: WeaponData = weapons.get(player.weapon_id)
	var forward := weapon.muzzle_forward if weapon != null else 0.0
	var frac := config.muzzle_height_frac
	if weapon != null and weapon.muzzle_height_frac > 0.0:
		frac = weapon.muzzle_height_frac
	return Vector2(
		player.x + config.muzzle_x + forward,
		config.player_feet_y - config.player_height * frac
	)

## How far the hem sits above the shadow. Zero for anyone who walks.
func float_lift_of(enemy: EnemyState) -> float:
	var data: EnemyData = enemy_defs.get(enemy.type_id) if enemy != null else null
	if data == null or not data.floats:
		return 0.0
	if enemy.type_id == ChoirlessBishop.ID:
		return ChoirlessBishop.LIFT * config.depth_scale(enemy.y)
	if enemy.type_id == LanternWisp.ID:
		return LanternWisp.LIFT * config.depth_scale(enemy.y)
	return BANSHEE_LIFT * config.depth_scale(enemy.y)


## True for a banshee who has phased out. Shots, clicks, and chains miss her.
func is_untargetable(enemy: EnemyState) -> bool:
	return enemy != null and enemy.phase_left > 0.0


## The silver revolver (and anything else that cares) reads this.
func enemy_is_spirit(enemy: EnemyState) -> bool:
	var data: EnemyData = enemy_defs.get(enemy.type_id) if enemy != null else null
	return data != null and data.is_spirit


func body_height_of(enemy: EnemyState) -> float:
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null:
		return 100.0
	return data.body_height * config.depth_scale(enemy.y)

func body_radius_of(enemy: EnemyState) -> float:
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null:
		return 20.0
	return data.body_radius * config.depth_scale(enemy.y)

func snapshot() -> Dictionary:
	var player_rows: Array = []
	for player in players:
		player_rows.append(player.to_dict())
	var enemy_rows: Array = []
	for enemy in enemies:
		enemy_rows.append(enemy.to_dict())
	var shot_rows: Array = []
	for shot in projectiles:
		shot_rows.append(shot.to_dict())
	return {
		"phase": phase,
		"phase_time": phase_time,
		"wave_index": wave_index,
		"house_hp": house_hp,
		"house_shield": house_shield,
		"house_shield_max": house_shield_max,
		"house_shield_left": house_shield_left,
		"house_shield_duration": house_shield_duration,
		"house_shield_slow": house_shield_slow,
		"house_shield_stun": house_shield_stun,
		"house_shield_repair": house_shield_repair,
		"kills": kills,
		"wave_size": wave_size,
		"wave_killed": wave_killed,
		"bodies_spawned": bodies_spawned,
		"damage_to_house": damage_to_house,
		"survivor_kills": survivor_kills,
		"defenses_bought": defenses_bought,
		"match_time": match_time,
		"spawn_timer": spawn_timer,
		"spawn_queue": spawn_queue.duplicate(),
		"spawn_in_squad": spawn_in_squad,
		"spawn_squad_size": spawn_squad_size,
		"boss_quiet_done": boss_quiet_done,
		"next_enemy_id": next_enemy_id,
		"next_projectile_id": next_projectile_id,
		"bishop": ChoirlessBishop.snapshot(self),
		"rng_seed": rng.seed,
		"rng_state": rng.state,
		"aim_rng_seed": aim_rng.seed,
		"aim_rng_state": aim_rng.state,
		"offer_rng_seed": offer_rng.seed,
		"offer_rng_state": offer_rng.state,
		"level": level,
		"xp": xp,
		"pending_level_ups": pending_level_ups,
		"shop_time": shop_time,
		"pick_time": pick_time,
		"next_effect_id": next_effect_id,
		"flasks": AbilityRules._copy_rows(flasks),
		"salts": AbilityRules._copy_rows(salts),
		"splashes": AbilityRules._copy_rows(splashes),
		"bells": AbilityRules._copy_rows(bells),
		"briars": AbilityRules._copy_rows(briars),
		"defenses": _defense_rows(),
		"survivors": _survivor_rows(),
		"tesla": TeslaGun.snapshot(self),
		"horde": HordeGuns.snapshot(self),
		"batch": BatchGuns.snapshot(self),
		"wacky": WackyGuns.snapshot(self),
		"spec": Specializations.snapshot(self),
		"status": StatusRules.snapshot(self),
		"masterworks": Masterworks.snapshot(self),
		"traps": Traps.snapshot(self),
		"contraption": AtticContraption.snapshot(self),
		"bargain": DevilsBargain.snapshot(self),
		"house_works": house_works.duplicate(true),
		"pledges": pledges.duplicate(true),
		"masonry_bought": masonry_bought,
		"masonry_shop": masonry_shop,
		"tithe_healed": tithe_healed,
		"tithe_bank": tithe_bank,
		"scavenger_discount_used": scavenger_discount_used,
		"warden_ward": warden_ward,
		"warden_ward_left": warden_ward_left,
		"warden_ward_used": warden_ward_used,
		"wave_players": wave_players,
		"level_up_time": level_up_time,
		"lantern_tier": lantern_tier,
		"drill_tier": drill_tier,
		"porch_dim_left": porch_dim_left,
		"uncredited_kills": uncredited_kills,
		"mutators": BloodMoon.packed(mutators),
		"stage_id": stage_id,
		"run_mode": run_mode,
		"endless_active": endless_active,
		"authored_wave_count": authored_wave_count,
		"challenge_mutators": ChallengeRuns.packed(challenge_mutators),
		"challenge_key": challenge_key,
		"challenge_seed": challenge_seed,
		"feat_trap_kills": feat_trap_kills,
		"feat_trap_triggers": feat_trap_triggers,
		"feat_bosses_this_wave": feat_bosses_this_wave,
		"meta_enforce_unlocks": meta_enforce_unlocks,
		"sandbox_unlock_all": sandbox_unlock_all,
		"meta_house_bonus": meta_house_bonus,
		"meta_xp_bonus": meta_xp_bonus,
		"players": player_rows,
		"enemies": enemy_rows,
		"projectiles": shot_rows,
	}

func apply_snapshot(data: Dictionary) -> void:
	phase = int(data["phase"]) as Phase
	phase_time = float(data["phase_time"])
	wave_index = int(data["wave_index"])
	house_hp = float(data["house_hp"])
	house_shield = float(data.get("house_shield", 0.0))
	house_shield_max = float(data.get("house_shield_max", 0.0))
	house_shield_left = float(data.get("house_shield_left", 0.0))
	house_shield_duration = float(data.get("house_shield_duration", 0.0))
	house_shield_slow = float(data.get("house_shield_slow", 0.0))
	house_shield_stun = float(data.get("house_shield_stun", 0.0))
	house_shield_repair = float(data.get("house_shield_repair", 0.0))
	kills = int(data["kills"])
	wave_size = int(data["wave_size"])
	wave_killed = int(data["wave_killed"])
	bodies_spawned = int(data.get("bodies_spawned", 0))
	damage_to_house = float(data["damage_to_house"])
	survivor_kills = int(data.get("survivor_kills", 0))
	defenses_bought = int(data.get("defenses_bought", 0))
	match_time = float(data.get("match_time", 0.0))
	spawn_timer = float(data["spawn_timer"])
	spawn_queue = []
	for entry in data["spawn_queue"]:
		spawn_queue.append(str(entry))
	spawn_in_squad = int(data.get("spawn_in_squad", 0))
	spawn_squad_size = int(data.get("spawn_squad_size", 3))
	boss_quiet_done = bool(data.get("boss_quiet_done", false))
	next_enemy_id = int(data["next_enemy_id"])
	next_projectile_id = int(data["next_projectile_id"])
	ChoirlessBishop.apply_snapshot(self, data.get("bishop", {}))
	rng.seed = int(data["rng_seed"])
	rng.state = int(data["rng_state"])
	if data.has("aim_rng_state"):
		aim_rng.seed = int(data.get("aim_rng_seed", aim_rng.seed))
		aim_rng.state = int(data["aim_rng_state"])
	if data.has("offer_rng_state"):
		offer_rng.seed = int(data.get("offer_rng_seed", offer_rng.seed))
		offer_rng.state = int(data["offer_rng_state"])
	level = int(data.get("level", 1))
	xp = float(data.get("xp", 0.0))
	pending_level_ups = int(data.get("pending_level_ups", 0))
	shop_time = float(data.get("shop_time", 0.0))
	AbilityRules.apply_effects(self, data)
	if data.has("defenses"):
		for row in data["defenses"]:
			var defense_id := str(row.get("id", ""))
			if defense_id == "":
				continue
			if not defense_state.has(defense_id):
				defense_state[defense_id] = {"owned": false, "hp": 0.0}
			defense_state[defense_id]["owned"] = bool(row.get("owned", false))
			defense_state[defense_id]["hp"] = float(row.get("hp", 0.0))
	_reset_survivors()
	if data.has("survivors"):
		for row in data["survivors"]:
			var state := SurvivorState.from_dict(row)
			if state.slot >= 0 and state.slot < survivors.size():
				survivors[state.slot] = state
	players = []
	for row in data["players"]:
		players.append(PlayerState.from_dict(row))
	enemies = []
	for row in data["enemies"]:
		enemies.append(EnemyState.from_dict(row))
	projectiles = []
	for row in data["projectiles"]:
		projectiles.append(ProjectileState.from_dict(row))
	TeslaGun.apply(self, data.get("tesla", {}))
	HordeGuns.apply(self, data.get("horde", {}))
	BatchGuns.apply(self, data.get("batch", {}))
	WackyGuns.apply(self, data.get("wacky", {}))
	Specializations.apply(self, data.get("spec", {}))
	StatusRules.apply_snapshot(self, data.get("status", {}))
	Masterworks.apply_snapshot(self, data.get("masterworks", {}))
	Traps.apply_snapshot(self, data.get("traps", {}))
	AtticContraption.apply_snapshot(self, data.get("contraption", {}))
	DevilsBargain.apply_snapshot(self, data.get("bargain", {}))
	house_works = (data.get("house_works", {}) as Dictionary).duplicate(true)
	pledges = (data.get("pledges", {}) as Dictionary).duplicate(true)
	masonry_bought = int(data.get("masonry_bought", 0))
	masonry_shop = int(data.get("masonry_shop", 0))
	tithe_healed = float(data.get("tithe_healed", 0.0))
	tithe_bank = int(data.get("tithe_bank", 0))
	scavenger_discount_used = bool(data.get("scavenger_discount_used", false))
	warden_ward = float(data.get("warden_ward", 0.0))
	warden_ward_left = float(data.get("warden_ward_left", 0.0))
	warden_ward_used = bool(data.get("warden_ward_used", false))
	wave_players = int(data.get("wave_players", players.size()))
	level_up_time = float(data.get("level_up_time", 0.0))
	lantern_tier = int(data.get("lantern_tier", 0))
	drill_tier = int(data.get("drill_tier", 0))
	porch_dim_left = float(data.get("porch_dim_left", 0.0))
	uncredited_kills = int(data.get("uncredited_kills", 0))
	mutators = BloodMoon.sanitize(data.get("mutators", []))
	stage_id = StageCatalog.resolve_id(str(data.get("stage_id", stage_id)))
	run_mode = str(data.get("run_mode", run_mode))
	endless_active = bool(data.get("endless_active", endless_active))
	authored_wave_count = int(data.get("authored_wave_count", authored_wave_count))
	challenge_mutators = ChallengeRuns.sanitize(data.get("challenge_mutators", []))
	challenge_key = str(data.get("challenge_key", challenge_key))
	challenge_seed = int(data.get("challenge_seed", challenge_seed))
	feat_trap_kills = int(data.get("feat_trap_kills", feat_trap_kills))
	feat_trap_triggers = int(data.get("feat_trap_triggers", feat_trap_triggers))
	feat_bosses_this_wave = int(data.get("feat_bosses_this_wave", feat_bosses_this_wave))
	if endless_active:
		EndlessMode.ensure_wave(self, wave_index + 1)
	meta_enforce_unlocks = bool(data.get("meta_enforce_unlocks", false))
	sandbox_unlock_all = bool(data.get("sandbox_unlock_all", false))
	meta_house_bonus = float(data.get("meta_house_bonus", 0.0))
	meta_xp_bonus = float(data.get("meta_xp_bonus", 0.0))
	events.clear()

func waves_cleared() -> int:
	if phase == Phase.WON:
		return authored_wave_count if authored_wave_count > 0 else waves.size()
	return wave_index


func wave_reached() -> int:
	if EndlessMode.is_active(self):
		return wave_index + 1
	return mini(wave_index + 1, maxi(authored_wave_count if authored_wave_count > 0 else waves.size(), 1))


func _enter_prep() -> void:
	phase = Phase.PREP
	phase_time = 0.0
	spawn_queue = []
	spawn_timer = 0.0
	spawn_in_squad = 0
	spawn_squad_size = 3
	boss_quiet_done = false
	feat_bosses_this_wave = 0
	_reset_streaks()
	AbilityRules.clear_effects(self)
	events.append({"kind": "prep", "wave": wave_index + 1})

func _begin_combat() -> void:
	phase = Phase.COMBAT
	phase_time = 0.0
	if EndlessMode.is_active(self):
		EndlessMode.ensure_wave(self, wave_index + 1)
	var wave: WaveData = waves[wave_index]
	wave_players = maxi(players.size(), 1)
	spawn_queue = _build_queue(wave)
	wave_size = spawn_queue.size()
	wave_killed = 0
	spawn_in_squad = 0
	spawn_squad_size = 3 + (wave_index % 2)
	boss_quiet_done = false
	spawn_timer = 0.0
	if _queue_is_boss():
		spawn_timer = 6.0
	DevilsBargain.on_wave_started(self)
	AtticContraption.on_wave_started(self)
	events.append({"kind": "wave_started", "wave": wave_index + 1, "size": wave_size})

func _build_queue(wave: WaveData) -> Array[String]:
	var buckets: Array = []
	var lead: Array[String] = []
	for i in wave.enemy_ids.size():
		var type_id := str(wave.enemy_ids[i])
		var count := int(wave.enemy_counts[i]) if i < wave.enemy_counts.size() else 0
		count = _scaled_count(count)
		if count <= 0 or not enemy_defs.has(type_id):
			continue
		var bucket: Array[String] = []
		for _n in count:
			bucket.append(type_id)
		if type_id == wave.lead_with:
			lead = bucket
		else:
			buckets.append(bucket)
	_shuffle(buckets)
	var queue: Array[String] = []
	for type_id in lead:
		queue.append(type_id)
	var pending := true
	while pending:
		pending = false
		for bucket in buckets:
			if bucket.size() > 0:
				queue.append(bucket.pop_back())
				pending = true
	if BloodMoon.has(mutators, BloodMoon.RESTLESS_DEAD):
		var mix_rng := RandomNumberGenerator.new()
		mix_rng.seed = BloodMoon.mix_seed(int(rng.seed), reached_wave())
		queue = BloodMoon.mix_queue(queue, reached_wave(), mix_rng, enemy_defs, waves)
	queue = ChallengeRuns.remix_queue(queue, self)
	return queue

func _shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = items[i]
		items[i] = items[j]
		items[j] = tmp

func _spawn(delta: float) -> void:
	if spawn_queue.is_empty():
		return
	var wave: WaveData = waves[wave_index]
	if _queue_is_boss() and not boss_quiet_done:
		spawn_timer -= delta
		if spawn_timer > 0.0:
			return
		boss_quiet_done = true
		spawn_timer = 0.0
	else:
		spawn_timer -= delta
	var guard := 0
	var cap := live_cap()
	while spawn_timer <= 0.0 and not spawn_queue.is_empty() and guard < 6:
		if _queue_is_boss() and not boss_quiet_done:
			spawn_timer = 6.0
			return
		if not _promote_spawnable():
			spawn_timer = 0.0
			return
		if _live_enemy_count() >= cap:
			# The interval already elapsed. Hold the next body until a slot
			# opens, without letting a long wait dump several at once.
			spawn_timer = 0.0
			return
		guard += 1
		_spawn_one(spawn_queue.pop_front())
		spawn_timer += _next_spawn_gap(wave)
	if spawn_timer < 0.0:
		spawn_timer = 0.0


func _next_spawn_gap(wave: WaveData) -> float:
	var average := wave.spawn_interval if wave != null else 0.8
	average *= BloodMoon.spawn_interval_scale(mutators)
	if average <= 0.12:
		return average
	spawn_in_squad += 1
	var size := clampi(spawn_squad_size, 3, 4)
	if spawn_in_squad < size and not spawn_queue.is_empty():
		return minf(0.42, maxf(average * 0.32, 0.16))
	spawn_in_squad = 0
	spawn_squad_size = 4 if size == 3 else 3
	var intra := minf(0.42, maxf(average * 0.32, 0.16))
	var gap := float(size) * average - float(size - 1) * intra
	return maxf(gap, intra)

func _queue_is_boss() -> bool:
	if spawn_queue.is_empty():
		return false
	var data: EnemyData = enemy_defs.get(str(spawn_queue[0]))
	return data != null and data.is_boss


func _live_enemy_count() -> int:
	var alive := 0
	for enemy in enemies:
		if enemy.hp > 0.0:
			alive += 1
	return alive


## Keep a Rindwalker waiting when two (three from wave 21) are already walking.
## Later bodies in the queue can still come out, so the hill does not stall.
func _promote_spawnable() -> bool:
	if spawn_queue.is_empty():
		return false
	if spawn_queue[0] != Rindwalker.ID:
		return true
	if Rindwalker.live_count(self) < Rindwalker.live_cap(reached_wave()):
		return true
	for i in range(1, spawn_queue.size()):
		if spawn_queue[i] == Rindwalker.ID:
			continue
		var pick := spawn_queue[i]
		spawn_queue.remove_at(i)
		spawn_queue.insert(0, pick)
		return true
	return false

func _spawn_one(type_id: String) -> void:
	var data: EnemyData = enemy_defs.get(type_id)
	if data == null:
		return
	var enemy := EnemyState.new()
	enemy.id = next_enemy_id
	next_enemy_id += 1
	enemy.type_id = type_id
	var spawn_style := "center"
	var stage := StageCatalog.by_id(stage_id)
	if stage != null:
		spawn_style = str(stage.spawn_style)
	var spot := SpawnLanes.pick(config, rng, enemies, spawn_style)
	enemy.x = spot.x
	enemy.y = spot.y
	enemy.hp = _spawn_hp(data, type_id)
	enemy.slot_x = _pick_slot_x()
	_arm_special(enemy)
	Rindwalker.arm(self, enemy)
	ChoirlessBishop.arm(self, enemy)
	enemies.append(enemy)
	bodies_spawned += 1
	events.append({"kind": "spawned", "enemy_id": enemy.id, "type_id": type_id})

func _pick_slot_x() -> float:
	var left := config.house_front_x_min
	var right := config.house_front_x_max
	if right <= left:
		return config.mansion_center_x
	var used: Array[float] = []
	for enemy in enemies:
		if enemy.slot_x >= left and enemy.slot_x <= right:
			used.append(enemy.slot_x)
	if used.is_empty():
		return rng.randf_range(left, right)
	used.sort()
	var best_gap := used[0] - left
	var best_x := left + best_gap * 0.5
	for i in used.size() - 1:
		var gap := used[i + 1] - used[i]
		if gap > best_gap:
			best_gap = gap
			best_x = used[i] + gap * 0.5
	var tail := right - used[used.size() - 1]
	if tail > best_gap:
		best_x = used[used.size() - 1] + tail * 0.5
	return clampf(best_x, left, right)

func _attack_goal(enemy: EnemyState, data: EnemyData) -> Vector2:
	var x := enemy.slot_x
	if x < config.house_front_x_min or x > config.house_front_x_max:
		x = clampf(enemy.x, config.house_front_x_min, config.house_front_x_max)
	var reach := maxf(data.attack_range, 0.0)
	if _gate_up():
		return DefenseLayout.gate_goal(config, x, reach)
	var y := config.house_contact_y(x) + reach
	y = minf(y, config.spawn_y - 4.0)
	return Vector2(x, y)

func _impact_point(enemy: EnemyState, data: EnemyData) -> Vector2:
	var goal := _attack_goal(enemy, data)
	var contact_y := goal.y - maxf(data.attack_range, 0.0)
	# Strike the boards at chest height so the chips land on the wall, not the shoes.
	return Vector2(goal.x, contact_y - body_height_of(enemy) * 0.58)

func _move_enemies(delta: float) -> void:
	for enemy in enemies:
		if enemy.hp <= 0.0:
			continue
		if enemy.stun_left > 0.0:
			continue
		if ChoirlessBishop.is_bishop(enemy):
			continue
		LanternWisp.dart(self, enemy, delta)
		var lure := Traps.lure_goal(self, enemy)
		if lure != Vector2.INF:
			enemy.attacking = false
			enemy.attack_timer = 0.0
		elif enemy.attacking:
			continue
		if BatchGuns.impede(self, enemy, delta):
			continue
		var data: EnemyData = enemy_defs.get(enemy.type_id)
		if data == null or data.move_speed <= 0.0:
			continue
		var goal := _attack_goal(enemy, data)
		if lure != Vector2.INF:
			goal = lure
			var step_lure := data.move_speed * _roster_speed_scale(enemy, data) * _wave_speed_scale() * AbilityRules.move_scale(enemy) * delta
			var to_lure := goal - Vector2(enemy.x, enemy.y)
			if to_lure.length() <= step_lure:
				enemy.x = goal.x
				enemy.y = goal.y
			elif to_lure.length() > 0.01:
				var walk := to_lure.normalized() * step_lure
				enemy.x += walk.x
				enemy.y += walk.y
			AbilityRules.hold_salt(self, enemy)
			continue
		var y_left := enemy.y - goal.y
		var x_left := goal.x - enemy.x
		var step := data.move_speed * _roster_speed_scale(enemy, data) * _wave_speed_scale() * AbilityRules.move_scale(enemy) * delta
		# Climb at full move_speed. Close the slot sideways over the same
		# climb so reaching the house does not add a long detour, and so they
		# are spread across the front when they get there.
		# Step climbers keep that sideways close aimed at the old step front,
		# then walk the last stretch up to the door.
		var path_span := enemy.y - _path_line_y(enemy, data, goal)
		if y_left <= step:
			enemy.y = goal.y
			if absf(x_left) <= step:
				enemy.x = goal.x
				enemy.attacking = true
				enemy.attack_timer = data.attack_windup
				enemy.swing = maxf(data.attack_windup, 0.18)
			else:
				enemy.x += signf(x_left) * step
		else:
			enemy.y -= step
			if path_span > 0.5:
				enemy.x += x_left * (step / path_span)
			elif absf(x_left) > 0.01:
				enemy.x += signf(x_left) * minf(step, absf(x_left))
		AbilityRules.hold_salt(self, enemy)

func _enemy_attacks(delta: float) -> void:
	var gate_up := _gate_up()
	for enemy in enemies:
		if enemy.stun_left > 0.0 or not enemy.attacking or enemy.hp <= 0.0:
			continue
		if ChoirlessBishop.is_bishop(enemy):
			continue
		var data: EnemyData = enemy_defs.get(enemy.type_id)
		if data == null:
			continue
		enemy.swing = maxf(enemy.swing - delta, 0.0)
		enemy.attack_timer -= delta
		var wind := maxf(data.attack_windup, 0.0)
		if enemy.swing <= 0.0 and wind > 0.0 and enemy.attack_timer <= wind and enemy.attack_timer > 0.0:
			enemy.swing = enemy.attack_timer
		if enemy.attack_timer > 0.0:
			continue
		var follow := clampf(data.attack_interval * 0.4, 0.16, 0.32)
		enemy.attack_timer = data.attack_interval
		enemy.swing = maxf(enemy.swing, follow)
		if AbilityRules.deafened_blocks_bite(enemy):
			events.append({
				"kind": "deafened_miss",
				"enemy_id": enemy.id,
				"pos": Vector2(enemy.x, enemy.y),
			})
			continue
		if enemy.type_id == "banshee":
			_scream(enemy)
		if HouseWorks.tier(self, "gate") >= 3 and _gate_up():
			StatusRules.apply_slow(self, enemy, 0.15, 0.6, null)
		if gate_up:
			# Every bite this frame lands on the gate. A hit that breaks it
			# does not also reach the house; the crowd starts walking next tick.
			if _gate_up():
				_hurt_defense("gate", _defense_hit(enemy, data) * Callings.structure_taken_scale(self), _gate_impact(enemy), enemy.type_id)
			if enemy.type_id == "coffin_bearer" and enemy.hp > 0.0:
				_burst_coffin_open(enemy)
			continue
		var left := data.attack_damage * Callings.structure_taken_scale(self)
		if _boards_up():
			var blow := _defense_hit(enemy, data) * Callings.structure_taken_scale(self)
			var soaked := minf(defense_hp("boards"), blow)
			_hurt_defense("boards", soaked, _impact_point(enemy, data), enemy.type_id)
			if HouseWorks.tier(self, "boards") >= 3:
				hurt_enemy(enemy, 6.0, 0, Vector2(enemy.x, enemy.y), "", "boards")
			# A shovel or slam spends the swing on the boards. Leftover house
			# damage still uses the authored bite, so a broken board does not
			# turn a 14-damage brute into a 22-damage house hit.
			left -= minf(left, soaked)
		if left <= 0.0:
			if enemy.type_id == "coffin_bearer" and enemy.hp > 0.0:
				_burst_coffin_open(enemy)
			continue
		left = AbilityRules.absorb_house_hit(self, enemy, left)
		if left <= 0.0:
			if enemy.type_id == "coffin_bearer" and enemy.hp > 0.0:
				_burst_coffin_open(enemy)
			continue
		if warden_ward > 0.0:
			var soaked_ward := minf(warden_ward, left)
			warden_ward -= soaked_ward
			left -= soaked_ward
		if left <= 0.0:
			if enemy.type_id == "coffin_bearer" and enemy.hp > 0.0:
				_burst_coffin_open(enemy)
			continue
		house_hp -= left
		damage_to_house += left
		events.append({
			"kind": "house_hit",
			"damage": left,
			"enemy_id": enemy.id,
			"type_id": enemy.type_id,
			"pos": _impact_point(enemy, data),
		})
		if enemy.type_id == "coffin_bearer" and enemy.hp > 0.0:
			_burst_coffin_open(enemy)
	if gate_up and not _gate_up():
		_release_from_gate()
	_flush_coffins()
	_remove_dead()

func _tick_players(delta: float, allow_fire: bool) -> void:
	var targets := {}
	for player in players:
		if not player.active:
			player.goal_x = player.x
			continue
		player.cooldown = maxf(player.cooldown - delta, 0.0)
		player.swap_left = 0.0
		if player.fire_slow_left > 0.0:
			player.fire_slow_left = maxf(player.fire_slow_left - delta, 0.0)
			if player.fire_slow_left <= 0.0:
				player.fire_slow_amount = 0.0
		if player.priority_time > 0.0:
			player.priority_time = maxf(player.priority_time - delta, 0.0)
		targets[player.id] = target_for(player) if allow_fire else null
	var destinations := _destinations(targets, allow_fire)
	for player in players:
		if not player.active:
			continue
		var destination: float = float(destinations[player.id])
		player.goal_x = destination
		var move_speed := config.player_move_speed * (1.0 + _stat_sum(player, UpgradeData.Stat.MOVE_SPEED))
		player.x = move_toward(player.x, destination, move_speed * delta)
		player.x = clampf(player.x, config.walk_x_min, config.walk_x_max)
		var weapon: WeaponData = weapons.get(player.weapon_id)
		if weapon == null or weapon.shots_per_second <= 0.0:
			continue
		_cool_bloom(player, weapon, delta)
		var gourd := Traps.aimed_gourd(self, player)
		var target: EnemyState = targets.get(player.id)
		if gourd.is_empty() and target == null:
			player.no_target_time += delta
		else:
			player.no_target_time = 0.0
		var ghost := AbilityRules.spectral_on(player)
		if allow_fire and not ghost and player.reload_left <= 0.0 and player.ammo > 0:
			if DefenderTacticalBrain.wants_early_reload(self, player):
				_begin_reload(player, weapon)
				continue
		if allow_fire and gourd.is_empty() and target != null and player.cooldown <= 0.0 and player.reload_left <= 0.0 and (player.ammo > 0 or _magazine_size(player, weapon) <= 0):
			if Masterworks.intercept_fire(self, player, target, weapon):
				var mw_rate := aimed_shots_per_second(player, weapon, target) * Masterworks.rate_scale(self, player, weapon)
				player.cooldown = 1.0 / maxf(mw_rate, 0.01)
				continue
		if TeslaGun.handles(weapon):
			if allow_fire and not gourd.is_empty() and player.cooldown <= 0.0:
				Traps.pop_aimed(self, player)
				player.cooldown = 1.0 / maxf(weapon.shots_per_second, 0.01)
				continue
			TeslaGun.tick_holder(self, player, weapon, target, delta, allow_fire)
			continue
		if HordeGuns.handles(weapon):
			if allow_fire and not gourd.is_empty() and player.cooldown <= 0.0:
				Traps.pop_aimed(self, player)
				player.cooldown = 1.0 / maxf(weapon.shots_per_second, 0.01)
				continue
			HordeGuns.tick_holder(self, player, weapon, target, delta, allow_fire)
			continue
		if WackyGuns.handles(weapon):
			if allow_fire and not gourd.is_empty() and player.cooldown <= 0.0 and player.swap_left <= 0.0:
				Traps.pop_aimed(self, player)
				player.cooldown = 1.0 / maxf(weapon.shots_per_second, 0.01)
				continue
			WackyGuns.tick_holder(self, player, weapon, target, delta, allow_fire)
			continue
		if ghost and player.reload_left > 0.0:
			_finish_reload(player, weapon)
		if not ghost and player.reload_left > 0.0:
			player.reload_left = maxf(player.reload_left - delta, 0.0)
			if player.reload_left > 0.0:
				continue
			_finish_reload(player, weapon)
		var mag := _magazine_size(player, weapon)
		if not ghost and mag > 0 and player.ammo <= 0:
			_begin_reload(player, weapon)
			continue
		if not ghost and mag > 0 and player.ammo < mag and player.no_target_time >= weapon.idle_reload_seconds:
			_begin_reload(player, weapon)
			continue
		if not allow_fire or player.cooldown > 0.0:
			continue
		if not gourd.is_empty():
			_fire_gourd(player, gourd, weapon)
			var gourd_rate := weapon.shots_per_second
			player.cooldown = 1.0 / maxf(gourd_rate, 0.01)
			var gourd_mag := _magazine_size(player, weapon)
			if not ghost and gourd_mag > 0:
				player.ammo -= 1
				if player.ammo <= 0:
					_begin_reload(player, weapon)
			continue
		if target == null:
			continue
		var rate := aimed_shots_per_second(player, weapon, target) * BatchGuns.rate_scale(self, player, weapon) * Masterworks.rate_scale(self, player, weapon)
		if Masterworks.intercept_fire(self, player, target, weapon):
			player.cooldown = 1.0 / maxf(rate, 0.01)
			continue
		if BatchGuns.handles(weapon):
			var fired: Dictionary = BatchGuns.fire(self, player, target, weapon)
			player.cooldown = 1.0 / maxf(rate, 0.01) + float(fired.get("pause", 0.0))
			if not ghost and mag > 0:
				player.ammo -= int(fired.get("ammo", 1))
				if player.ammo <= 0:
					_begin_reload(player, weapon)
			continue
		_fire(player, target, weapon)
		player.cooldown = 1.0 / maxf(rate, 0.01)
		if not ghost and mag > 0:
			player.ammo -= 1
			if player.ammo <= 0:
				_begin_reload(player, weapon)


func _tick_survivors(delta: float, allow_fire: bool) -> void:
	var weapon := _survivor_weapon()
	if weapon == null:
		return
	for survivor in survivors:
		if not survivor.owned:
			continue
		survivor.cooldown = maxf(survivor.cooldown - delta, 0.0)
		var recover := Gunfire.bloom_recover(weapon, 0.0)
		survivor.bloom = maxf(survivor.bloom - recover * delta, 0.0)
		var target: EnemyState = survivor_target(survivor) if allow_fire else null
		if target == null:
			survivor.no_target_time += delta
		else:
			survivor.no_target_time = 0.0
		if survivor.reload_left > 0.0:
			survivor.reload_left = maxf(survivor.reload_left - delta, 0.0)
			if survivor.reload_left > 0.0:
				continue
			_finish_survivor_reload(survivor, weapon)
		var mag := weapon.magazine_size
		if mag > 0 and survivor.ammo <= 0:
			_begin_survivor_reload(survivor, weapon)
			continue
		if mag > 0 and survivor.ammo < mag and survivor.no_target_time >= weapon.idle_reload_seconds:
			_begin_survivor_reload(survivor, weapon)
			continue
		if not allow_fire or target == null or survivor.cooldown > 0.0:
			continue
		var muzzle := SurvivorLayout.muzzle_position(config, survivor.slot)
		var distance_t := _distance_t_from(muzzle, target, SurvivorLayout.feet_position(config, survivor.slot).x)
		var rate := Gunfire.aimed_rate(weapon, 1.0, distance_t)
		_fire_survivor(survivor, target, weapon, muzzle, distance_t)
		survivor.cooldown = 1.0 / maxf(rate, 0.01)
		if mag > 0:
			survivor.ammo -= 1
			if survivor.ammo <= 0:
				_begin_survivor_reload(survivor, weapon)


func _fire_survivor(survivor: SurvivorState, target: EnemyState, weapon: WeaponData, muzzle: Vector2, distance_t: float) -> void:
	var velocity := _aim_velocity(muzzle, target, weapon.projectile_speed)
	var spread := deg_to_rad(Gunfire.cone_degrees(weapon, 0.0, 0.0, survivor.bloom, distance_t))
	if spread > 0.0:
		velocity = velocity.rotated(aim_rng.randf_range(-spread, spread))
	var shot := ProjectileState.new()
	shot.id = next_projectile_id
	next_projectile_id += 1
	shot.owner_id = SurvivorState.owner_id_for(survivor.slot)
	shot.x = muzzle.x
	shot.y = muzzle.y
	shot.origin_x = muzzle.x
	shot.origin_y = muzzle.y
	shot.vx = velocity.x
	shot.vy = velocity.y
	shot.damage = weapon.damage * BatchGuns.survivor_mult(self, target)
	if drill_tier >= 2:
		shot.damage *= 1.25
	if lantern_tier >= 2 and StatusRules._marked(self, target):
		shot.damage *= 1.08
	shot.pierce = weapon.base_pierce
	shot.max_range = shot_range(weapon.max_range)
	shot.kind = weapon.flash_style if weapon.flash_style != "" else "pistol"
	shot.weapon_id = weapon.id
	projectiles.append(shot)
	var cap := Gunfire.bloom_cap(weapon, 0.0)
	survivor.bloom = minf(survivor.bloom + Gunfire.bloom_kick(weapon, 0.0), cap)
	events.append({
		"kind": "shot",
		"player_id": shot.owner_id,
		"pos": muzzle,
		"dir": velocity,
		"crit": false,
		"sound": weapon.shot_sound if weapon.shot_sound != "" else "shot",
		"flash": shot.kind,
		"spectral": false,
		"weapon_id": weapon.id,
	})


func _begin_survivor_reload(survivor: SurvivorState, weapon: WeaponData) -> void:
	if survivor.reload_left > 0.0 or weapon.magazine_size <= 0:
		return
	var duration := weapon.reload_seconds
	if duration <= 0.0:
		survivor.ammo = weapon.magazine_size
		return
	survivor.reload_duration = duration
	survivor.reload_left = duration
	events.append({"kind": "reload_started", "player_id": SurvivorState.owner_id_for(survivor.slot)})


func _finish_survivor_reload(survivor: SurvivorState, weapon: WeaponData) -> void:
	survivor.reload_left = 0.0
	survivor.reload_duration = 0.0
	survivor.ammo = weapon.magazine_size
	survivor.no_target_time = 0.0
	events.append({"kind": "reload_finished", "player_id": SurvivorState.owner_id_for(survivor.slot)})


func _cool_bloom(player: PlayerState, weapon: WeaponData, delta: float) -> void:
	var totals := Gunfire.accuracy_totals(player, weapon.id, weapon_upgrades)
	var recover := Gunfire.bloom_recover(weapon, float(totals["recover"]))
	player.bloom = maxf(player.bloom - recover * delta, 0.0)


func _fire_gourd(player: PlayerState, gourd: Dictionary, weapon: WeaponData) -> void:
	var muzzle := muzzle_position(player)
	var aim := Vector2(float(gourd.get("x", player.x)), float(gourd.get("y", config.attack_line_y)) - 16.0)
	var direction := aim - muzzle
	if direction.length_squared() < 0.001:
		direction = Vector2(0.0, 1.0)
	var speed := weapon.projectile_speed * (1.0 + _stat_sum(player, UpgradeData.Stat.PROJECTILE_SPEED))
	var velocity := direction.normalized() * speed
	var shot := ProjectileState.new()
	shot.id = next_projectile_id
	next_projectile_id += 1
	shot.owner_id = player.id
	shot.x = muzzle.x
	shot.y = muzzle.y
	shot.origin_x = muzzle.x
	shot.origin_y = muzzle.y
	shot.vx = velocity.x
	shot.vy = velocity.y
	shot.damage = weapon.damage
	shot.max_range = shot_range(weapon.max_range)
	shot.kind = weapon.flash_style if weapon.flash_style != "" else "pistol"
	shot.weapon_id = weapon.id
	projectiles.append(shot)
	player.stat_shots += 1
	events.append({
		"kind": "shot",
		"player_id": player.id,
		"pos": muzzle,
		"dir": velocity,
		"crit": false,
		"headshot": false,
		"sound": weapon.shot_sound if weapon.shot_sound != "" else "shot",
		"flash": shot.kind,
		"spectral": false,
		"weapon_id": weapon.id,
	})


func _fire(player: PlayerState, target: EnemyState, weapon: WeaponData) -> void:
	Specializations.prepare_fire(self, player, weapon)
	var execution := Specializations.take_execution(self, player, weapon)
	var muzzle := muzzle_position(player)
	var speed := weapon.projectile_speed * (1.0 + _stat_sum(player, UpgradeData.Stat.PROJECTILE_SPEED))
	var velocity := _aim_velocity(muzzle, target, speed)
	var spread := deg_to_rad(cone_degrees(player, target))
	if spread > 0.0:
		velocity = velocity.rotated(aim_rng.randf_range(-spread, spread))
	var shot := ProjectileState.new()
	shot.id = next_projectile_id
	next_projectile_id += 1
	shot.owner_id = player.id
	shot.x = muzzle.x
	shot.y = muzzle.y
	shot.origin_x = muzzle.x
	shot.origin_y = muzzle.y
	shot.vx = velocity.x
	shot.vy = velocity.y
	shot.damage = weapon.damage * Gunfire.damage_factor(
		_stat_sum(player, UpgradeData.Stat.DAMAGE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.DAMAGE, weapon_upgrades)
	)
	shot.damage *= 1.0 + WeaponPaths.keystone_bonus(player, weapon.id, weapon_upgrades)
	shot.damage *= _spectral_ally_scale(player)
	shot.pierce = Gunfire.pierce_count(
		weapon,
		_stat_sum(player, UpgradeData.Stat.PIERCE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.PIERCE, weapon_upgrades)
	) + Specializations.bonus_pierce(self, player, weapon)
	shot.max_range = shot_range(weapon.max_range)
	shot.kind = weapon.flash_style if weapon.flash_style != "" else "pistol"
	shot.weapon_id = weapon.id
	if AbilityRules.spectral_on(player):
		var ghost_stats := AbilityRules.stats_for(self, player)
		shot.damage *= float(ghost_stats.get("mult", 1.0))
		shot.pierce += int(ghost_stats.get("pierce", 0))
		shot.spectral = true
	var rolled := Gunfire.roll_crit(self, player, weapon, shot.damage)
	shot.damage = float(rolled["damage"])
	var crit := bool(rolled["crit"])
	if execution:
		shot.extra["execution"] = true
		shot.damage *= 1.35
		crit = true
		shot.extra["crit"] = true
		shot.extra["headshot"] = true
	Specializations.stamp_shot(self, player, weapon, shot, crit)
	Masterworks.modify_shot(self, player, weapon, shot)
	projectiles.append(shot)
	Masterworks.sweep_barrage(self, player, weapon, target, shot)
	if not execution:
		Specializations.spawn_frenzy(self, player, weapon, muzzle, velocity, shot.damage)
	player.stat_shots += 1
	var totals := Gunfire.accuracy_totals(player, weapon.id, weapon_upgrades)
	var cap := Gunfire.bloom_cap(weapon, float(totals["cap_cut"]))
	player.bloom = minf(player.bloom + Gunfire.bloom_kick(weapon, float(totals["bloom_cut"])), cap)
	events.append({
		"kind": "shot",
		"player_id": player.id,
		"pos": muzzle,
		"dir": velocity,
		"crit": crit,
		"headshot": crit,
		"sound": weapon.shot_sound if weapon.shot_sound != "" else "shot",
		"flash": shot.kind,
		"spectral": shot.spectral,
		"weapon_id": weapon.id,
	})

func _approach_velocity(enemy: EnemyState) -> Vector2:
	if enemy.attacking or enemy.hp <= 0.0:
		return Vector2.ZERO
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null or data.move_speed <= 0.0:
		return Vector2.ZERO
	var speed := data.move_speed * _roster_speed_scale(enemy, data) * _wave_speed_scale() * AbilityRules.move_scale(enemy)
	var goal := _attack_goal(enemy, data)
	var y_left := enemy.y - goal.y
	var x_left := goal.x - enemy.x
	if y_left <= 0.5:
		if absf(x_left) <= 0.5:
			return Vector2.ZERO
		return Vector2(signf(x_left) * speed, 0.0)
	# Full speed up the slope, and inward only as fast as that climb needs.
	# The cap keeps a nearly-arrived flanker from darting sideways along the wall.
	var path_span := maxf(enemy.y - _path_line_y(enemy, data, goal), 0.5)
	var vx := clampf(x_left / path_span * speed, -speed * 1.75, speed * 1.75)
	return Vector2(vx, -speed)

## Sideways closing stays aimed at the old step front while a porch climber is
## still on the hill. Past that line the remaining span is the door itself.
func _path_line_y(enemy: EnemyState, data: EnemyData, goal: Vector2) -> float:
	if _gate_up() or data == null:
		return goal.y
	var reach := maxf(data.attack_range, 0.0)
	var contact := goal.y - reach
	if contact > config.house_door_y + 0.5:
		return goal.y
	var step_front := config.attack_line_y + reach
	if enemy.y > step_front:
		return step_front
	return goal.y

func _aim_velocity(muzzle: Vector2, enemy: EnemyState, speed: float) -> Vector2:
	var center := _body_center(enemy)
	var travel := _approach_velocity(enemy)
	var to_target := center - muzzle
	var a := travel.dot(travel) - speed * speed
	var b := 2.0 * to_target.dot(travel)
	var c := to_target.dot(to_target)
	var lead_time := -1.0
	if absf(a) < 0.0001:
		if absf(b) > 0.0001:
			lead_time = -c / b
	else:
		var disc := b * b - 4.0 * a * c
		if disc >= 0.0:
			var root := sqrt(disc)
			var t1 := (-b - root) / (2.0 * a)
			var t2 := (-b + root) / (2.0 * a)
			if t1 > 0.001 and (t2 <= 0.001 or t1 < t2):
				lead_time = t1
			elif t2 > 0.001:
				lead_time = t2
	var aim := center
	if lead_time > 0.0 and lead_time < 2.0:
		aim = center + travel * lead_time
	var direction := aim - muzzle
	if direction.length_squared() < 0.001:
		direction = Vector2(0.0, 1.0)
	return direction.normalized() * speed

func _tick_projectiles(delta: float) -> void:
	var keep: Array[ProjectileState] = []
	for shot in projectiles:
		BatchGuns.steer(self, shot, delta)
		var previous := Vector2(shot.x, shot.y)
		shot.x += shot.vx * delta
		shot.y += shot.vy * delta
		shot.age += delta
		var hit := Traps.projectile_hits_gourd(self, shot, previous) or ChoirlessBishop.note_hit_by_shot(self, shot, previous) or _projectile_hit(shot, previous)
		var life_cap := 1.6
		var role := str(shot.extra.get("role", ""))
		if float(shot.extra.get("homing", 0.0)) > 0.0 or role == "stake" or role == "pellet" or role == "bat" or bool(shot.extra.get("robin", false)):
			life_cap = 3.4
		var leave := shot.age > life_cap or shot.y > SpawnLanes.FEET_Y + 80.0 or shot.y < -120.0
		leave = leave or shot.x < -220.0 or shot.x > 2140.0
		if shot.max_range > 0.0:
			var traveled := Vector2(shot.x - shot.origin_x, shot.y - shot.origin_y).length()
			if traveled >= shot.max_range:
				leave = true
		if bool(shot.extra.get("robin", false)) and int(shot.extra.get("robin_hits", 0)) >= 8:
			var owner := player_by_id(shot.owner_id)
			if owner != null and Vector2(shot.x, shot.y).distance_to(Vector2(owner.x, config.player_feet_y)) <= 48.0:
				owner.reload_left = 0.5
				owner.reload_duration = 0.5
				leave = true
		if leave and not hit:
			BatchGuns.on_expire(self, shot)
			Specializations.on_expire(self, shot)
		if not hit and not leave:
			keep.append(shot)
	projectiles = keep

func _projectile_hit(shot: ProjectileState, previous: Vector2) -> bool:
	var current := Vector2(shot.x, shot.y)
	var best: EnemyState = null
	var best_d := INF
	for enemy in enemies:
		if enemy.hp <= 0.0 or is_untargetable(enemy) or shot.hit_ids.has(enemy.id):
			continue
		var distance := _swept_distance(previous, current, enemy)
		var limit := config.projectile_hit_radius + body_radius_of(enemy) * 0.85
		if distance <= limit and distance < best_d:
			best_d = distance
			best = enemy
	if best == null:
		return false
	var guard := 0
	while best != null and guard < 8:
		guard += 1
		var first_contact := shot.hit_ids.is_empty()
		shot.hit_ids.append(best.id)
		if first_contact:
			_note_shot_hit(shot)
		var hp_before := best.hp
		var style := str(shot.extra.get("style", ""))
		var crit_hit := bool(shot.extra.get("crit", false)) or bool(shot.extra.get("headshot", false))
		hurt_enemy(best, BatchGuns.outgoing_damage(self, shot, best), shot.owner_id, current, shot.weapon_id, style, crit_hit)
		var killed_now := hp_before > 0.0 and best.hp <= 0.0
		BatchGuns.on_struck(self, shot, best, current)
		Specializations.on_projectile_hit(self, shot, best, current, killed_now)
		Masterworks.on_hit(self, shot, best, killed_now)
		if killed_now:
			BatchGuns.on_killed(self, shot, best, current)
		if shot.pierce <= 0:
			return true
		shot.pierce -= 1
		best = null
		best_d = INF
		for enemy in enemies:
			if enemy.hp <= 0.0 or is_untargetable(enemy) or shot.hit_ids.has(enemy.id):
				continue
			var distance := _swept_distance(previous, current, enemy)
			var limit := config.projectile_hit_radius + body_radius_of(enemy) * 0.85
			if distance <= limit and distance < best_d:
				best_d = distance
				best = enemy
	return false

func _swept_distance(start: Vector2, finish: Vector2, enemy: EnemyState) -> float:
	var best := INF
	for i in 5:
		var point := start.lerp(finish, float(i) / 4.0)
		best = minf(best, _distance_to_body(point, enemy))
	return best

func _distance_to_body(point: Vector2, enemy: EnemyState) -> float:
	var feet_y := enemy.y - float_lift_of(enemy)
	var feet := Vector2(enemy.x, feet_y)
	var head := Vector2(enemy.x, feet_y - body_height_of(enemy))
	var span := head - feet
	var length_sq := span.length_squared()
	var t := 0.0
	if length_sq > 0.001:
		t = clampf((point - feet).dot(span) / length_sq, 0.0, 1.0)
	return point.distance_to(feet + span * t)

func _body_center(enemy: EnemyState) -> Vector2:
	return Vector2(enemy.x, enemy.y - float_lift_of(enemy) - body_height_of(enemy) * 0.45)

func _remove_dead() -> void:
	var keep: Array[EnemyState] = []
	for enemy in enemies:
		if enemy.hp > 0.0:
			keep.append(enemy)
	enemies = keep

## Credits the kill immediately. The HUD may draw the bar behind the real total
## while XP orbs are still scattering and magnetizing; that delay is presentation only.
func hurt_enemy(enemy: EnemyState, amount: float, owner_id: int, at: Vector2, weapon_id: String = "", style: String = "", crit: bool = false) -> void:
	if enemy == null or enemy.hp <= 0.0 or amount <= 0.0 or is_untargetable(enemy):
		return
	amount *= ChallengeRuns.damage_scale(self)
	amount *= TeslaGun.taken_multiplier(self, enemy, owner_id)
	amount *= WackyGuns.taken_multiplier(self, enemy, owner_id, weapon_id, style)
	amount *= 1.0 + StatusRules.taken_bonus(self, enemy, player_by_id(owner_id))
	amount *= 1.0 + StatusRules.consecrated_bonus(self, enemy)
	amount *= AbilityRules.spectral_punch(self, enemy, owner_id, weapon_id)
	amount *= ChoirlessBishop.spectral_scale(self, enemy, owner_id)
	amount = ChoirlessBishop.on_hurt(self, enemy, amount, crit)
	amount *= _flask_ally_scale(enemy, owner_id)
	amount *= Specializations.armor_factor(self, player_by_id(owner_id), weapon_id, enemy)
	amount *= CombatJuice.front_armor_scale(self, enemy, weapon_id, crit, at)
	if style != "rind_burst":
		amount *= Rindwalker.shelter_factor(self, enemy)
	if owner_id != 0:
		StatusRules.note_touch(self, enemy, owner_id, "hit")
		Callings.armor_strip(self, player_by_id(owner_id), enemy)
	if amount <= 0.0:
		return
	if Rindwalker.is_shut(enemy):
		var soaked := Rindwalker.absorb_rind(self, enemy, amount, owner_id, weapon_id)
		var rind_shooter := player_by_id(owner_id)
		if rind_shooter != null:
			rind_shooter.stat_damage += soaked
			if weapon_id != "":
				rind_shooter.stat_weapon_damage[weapon_id] = float(rind_shooter.stat_weapon_damage.get(weapon_id, 0.0)) + soaked
		if weapon_id != "":
			damage_by_weapon[weapon_id] = float(damage_by_weapon.get(weapon_id, 0.0)) + soaked
		CombatJuice.apply_knock(self, enemy, at, weapon_id, style, crit, amount)
		events.append({
			"kind": "hit",
			"enemy_id": enemy.id,
			"pos": at,
			"amount": amount,
			"killed": false,
			"style": style,
			"weapon_id": weapon_id,
			"crit": crit,
			"headshot": crit,
			"heavy": CombatJuice.is_heavy(weapon_id, amount, crit),
		})
		return
	var applied := minf(amount, enemy.hp)
	enemy.hp -= applied
	enemy.quiet_time = 0.0
	ChoirlessBishop.after_hurt(self, enemy)
	Masterworks.share_tether(self, enemy, applied, owner_id, style)
	if enemy.type_id == "ghoul" and enemy.hp > 0.0:
		enemy.frenzy_left = GHOUL_FRENZY_TIME
	var shooter := player_by_id(owner_id)
	if shooter != null:
		shooter.stat_damage += applied
		if weapon_id != "":
			shooter.stat_weapon_damage[weapon_id] = float(shooter.stat_weapon_damage.get(weapon_id, 0.0)) + applied
	if weapon_id != "":
		damage_by_weapon[weapon_id] = float(damage_by_weapon.get(weapon_id, 0.0)) + applied
	var killed := enemy.hp <= 0.0
	if not killed:
		CombatJuice.apply_knock(self, enemy, at, weapon_id, style, crit, amount)
	events.append({
		"kind": "hit",
		"enemy_id": enemy.id,
		"pos": at,
		"amount": amount,
		"killed": killed,
		"style": style,
		"weapon_id": weapon_id,
		"owner_id": owner_id,
		"crit": crit,
		"headshot": crit,
		"heavy": CombatJuice.is_heavy(weapon_id, amount, crit),
	})
	StatusRules.try_combos(self, enemy, player_by_id(owner_id), style in ["splash", "burst", "spirit", "pillar"], bool(style == "high_noon" or style == "beam"))
	if killed:
		_note_kill(enemy, owner_id, weapon_id, style)
	Masterworks.grow_great_pumpkin(self, enemy, owner_id)


func _note_shot_hit(shot: ProjectileState) -> void:
	var shooter := player_by_id(shot.owner_id)
	if shooter != null:
		shooter.stat_hits += 1
		if bool(shot.extra.get("crit", false)) or bool(shot.extra.get("headshot", false)):
			shooter.stat_crits += 1


func note_connected_shot(player_id: int, crit: bool) -> void:
	var shooter := player_by_id(player_id)
	if shooter == null:
		return
	shooter.stat_hits += 1
	if crit:
		shooter.stat_crits += 1


func _note_kill(enemy: EnemyState, owner_id: int, weapon_id: String = "", style: String = "") -> void:
	enemy.hp = 0.0
	kills += 1
	wave_killed += 1
	_credit_kill(enemy, owner_id, weapon_id)
	if style == "gourd_burst":
		feat_trap_kills += 1
	if enemy.type_id == "grave_colossus" or enemy.type_id == "choirless_bishop":
		feat_bosses_this_wave += 1
	_clear_priority(enemy.id)
	var gained := _grant_xp(enemy, owner_id)
	var coins := _grant_coins(enemy, owner_id)
	AbilityRules.grant_charge(self, enemy, owner_id)
	AbilityRules.extend_spectral(player_by_id(owner_id))
	AbilityRules.on_kill(self, enemy, owner_id)
	var shown := owner_id
	var payer := _coin_player(owner_id)
	if payer != null:
		shown = payer.id
	events.append({
		"kind": "died",
		"enemy_id": enemy.id,
		"type_id": enemy.type_id,
		"pos": Vector2(enemy.x, enemy.y),
		"height": body_height_of(enemy),
		"xp": gained,
		"orbs": XpOrbs.drops(enemy.type_id, gained),
		"coins": coins,
		"owner_id": shown,
	})
	TeslaGun.on_kill(self, enemy, owner_id)
	HordeGuns.on_kill(self, enemy, owner_id)
	WackyGuns.on_kill(self, enemy, owner_id, weapon_id, style)
	Specializations.on_kill(self, enemy, owner_id, weapon_id)
	Masterworks.note_kill_for_frenzy(self, player_by_id(owner_id))
	Masterworks.note_burn_death(self, enemy)
	Callings.on_elite_kill(self, enemy)
	if enemy.type_id == "coffin_bearer":
		_pending_coffins.append({
			"x": enemy.x,
			"y": enemy.y,
			"slot_x": enemy.slot_x,
			"spill": coffin_in_gate_zone(enemy),
		})
	Rindwalker.on_death(self, enemy, owner_id, weapon_id, style)


func _credit_kill(enemy: EnemyState, owner_id: int, weapon_id: String) -> void:
	var player := player_by_id(owner_id)
	if player == null:
		if survivor_by_owner(owner_id) != null:
			survivor_kills += 1
			_reset_streaks()
		return
	player.stat_kills += 1
	match enemy.type_id:
		"regular_zombie":
			player.stat_kills_regular += 1
		"heavy_zombie":
			player.stat_kills_heavy += 1
		"fast_skeleton":
			player.stat_kills_skeleton += 1
		"banshee":
			player.stat_kills_banshee += 1
		"coffin_bearer":
			player.stat_kills_coffin += 1
		"troll":
			player.stat_kills_troll += 1
		"crawler":
			player.stat_kills_crawler += 1
		"ghoul":
			player.stat_kills_ghoul += 1
		"grave_brute":
			player.stat_kills_brute += 1
		"grave_colossus":
			player.stat_kills_colossus += 1
		"rindwalker":
			player.stat_kills_rindwalker += 1
		"choirless_bishop":
			player.stat_kills_colossus += 1
		"lantern_wisp":
			player.stat_kills_wisp += 1
		"gargoyle_brute":
			player.stat_kills_gargoyle += 1
	if weapon_id != "":
		player.stat_weapon_kills[weapon_id] = int(player.stat_weapon_kills.get(weapon_id, 0)) + 1
	player.stat_streak += 1
	if player.stat_streak > player.stat_best_streak:
		player.stat_best_streak = player.stat_streak
	for other in players:
		if other.id != player.id:
			other.stat_streak = 0


func _reset_streaks() -> void:
	for player in players:
		player.stat_streak = 0


func _sync_wallet(player: PlayerState) -> void:
	if player == null:
		return
	if player.coin_cents / 100 != player.coins:
		player.coin_cents = player.coins * 100
	player.coins = player.coin_cents / 100


func _spend(player: PlayerState, cost: int) -> void:
	_sync_wallet(player)
	player.coin_cents -= cost * 100
	player.coins = player.coin_cents / 100
	player.stat_coins_spent += cost


func magazine_size(player: PlayerState, weapon: WeaponData) -> int:
	return _magazine_size(player, weapon)


func _grant_xp(enemy: EnemyState, _owner_id: int) -> float:
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null:
		return 0.0
	var gained := data.xp_reward * _wave_xp_mult() * 10.0 / float(RunRules.count_tenths(wave_players))
	gained *= 1.0 + meta_xp_bonus
	xp += gained
	if progression == null:
		return gained
	while true:
		var need := progression.xp_to_reach(level + 1)
		if is_inf(need) and EndlessMode.is_active(self):
			need = EndlessMode.xp_to_reach(progression, level + 1, wave_players)
		if is_inf(need) or xp + 0.001 < need:
			break
		level += 1
		pending_level_ups += 1
	return gained

func _open_level_up_if_needed() -> bool:
	if pending_level_ups <= 0:
		return false
	var anyone := false
	for player in players:
		player.offer_ids = []
		player.reroll_available = false
		player.choosing = false
		player.resolved = false
		if not player.active:
			continue
		var offer := _roll_offer(player, [])
		if offer.is_empty():
			player.resolved = true
			continue
		player.offer_ids = offer
		player.reroll_available = not _calling_level()
		player.choosing = true
		anyone = true
	if not anyone:
		pending_level_ups = 0
		events.append({"kind": "level_skipped", "level": level})
		return false
	pending_level_ups -= 1
	phase = Phase.LEVEL_UP
	level_up_time = 0.0
	events.append({
		"kind": "level_up",
		"level": level,
		"waiting": _choosing_name_list(),
	})
	return true

## Marks a dropped or returning defender. A reconnect during a level-up still
## owes a card. A drop stops blocking the rest of the team.
func set_player_active(player_id: int, active: bool) -> void:
	var player := player_by_id(player_id)
	if player == null or player.active == active:
		if player != null and active and phase == Phase.LEVEL_UP and not player.resolved and not player.choosing:
			_offer_returning_player(player)
		return
	player.active = active
	if not active:
		player.choosing = false
		player.shop_ready = false
		player.priority_time = 0.0
		player.priority_enemy_id = -1
		if phase == Phase.LEVEL_UP and not _someone_choosing():
			_resume_after_cards()
		elif phase == Phase.SHOP and _everyone_ready():
			_close_shop(false)
		return
	if phase == Phase.LEVEL_UP and not player.resolved:
		_offer_returning_player(player)
	elif phase == Phase.SHOP:
		player.shop_ready = false

func choosing_names() -> PackedStringArray:
	var names := PackedStringArray()
	for entry in _choosing_name_list():
		names.append(str(entry))
	return names

func command_choose(player_id: int, index: int) -> bool:
	if phase != Phase.LEVEL_UP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active or not player.choosing:
		return false
	if index < 0 or index >= player.offer_ids.size():
		return false
	var id := player.offer_ids[index]
	if not _apply_upgrade(player, id):
		return false
	player.choosing = false
	player.resolved = true
	player.reroll_available = false
	player.offer_ids = []
	var stacks := int(player.stacks.get(id, 0))
	if stacks <= 0:
		stacks = int(player.gun_ranks.get(id, 0))
	events.append({
		"kind": "upgrade_picked",
		"id": id,
		"player_id": player.id,
		"stacks": stacks,
	})
	if not _someone_choosing():
		_resume_after_cards()
	return true

func command_reroll(player_id: int) -> bool:
	if phase != Phase.LEVEL_UP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active or not player.choosing or not player.reroll_available:
		return false
	player.reroll_available = false
	var previous: Array = []
	for id in player.offer_ids:
		previous.append(id)
	player.offer_ids = _roll_offer(player, previous)
	events.append({
		"kind": "reroll",
		"player_id": player.id,
		"offer": player.offer_ids.duplicate(),
	})
	return true

func _offer_returning_player(player: PlayerState) -> void:
	var offer := _roll_offer(player, [])
	if offer.is_empty():
		player.resolved = true
		player.choosing = false
		player.offer_ids = []
		if not _someone_choosing():
			_resume_after_cards()
		return
	player.offer_ids = offer
	player.reroll_available = true
	player.choosing = true

func _someone_choosing() -> bool:
	for player in players:
		if player.active and player.choosing:
			return true
	return false

func _choosing_name_list() -> Array:
	var names: Array = []
	for player in players:
		if not player.active or not player.choosing:
			continue
		var label := player.display_name if player.display_name != "" else "Player %d" % player.id
		names.append(label)
	return names

func _resume_after_cards() -> void:
	for player in players:
		if not player.choosing:
			player.offer_ids = []
			player.reroll_available = false
	if _open_level_up_if_needed():
		return
	if house_hp <= 0.0:
		house_hp = 0.0
		phase = Phase.LOST
		projectiles.clear()
		AbilityRules.clear_effects(self)
		DevilsBargain.settle(self, false)
		events.append({"kind": "lost", "wave": wave_index + 1, "kills": kills})
		return
	if spawn_queue.is_empty() and enemies.is_empty():
		_advance_after_clear()
		return
	phase = Phase.COMBAT

func _apply_upgrade(player: PlayerState, id: String) -> bool:
	if id == "fallback_coins":
		_sync_wallet(player)
		player.coin_cents += RunRules.FALLBACK_COINS * 100
		player.coins = player.coin_cents / 100
		player.stat_coins_earned += RunRules.FALLBACK_COINS
		return true
	if id.begins_with("calling_"):
		var calling_id := id.substr(8)
		if not Callings.IDS.has(calling_id):
			return false
		if player.calling == "":
			player.calling = calling_id
			return true
		if player.second_calling == "" and calling_id != player.calling:
			player.second_calling = calling_id
			return true
		return false
	if id.begins_with("deepen_"):
		if player.calling == "" or player.calling_deepened:
			return false
		player.calling_deepened = true
		return true
	var data: UpgradeData = upgrades.get(id)
	if data != null:
		if data.stat == UpgradeData.Stat.MOVE_SPEED:
			return false
		var have := int(player.stacks.get(id, 0))
		if have >= data.max_stacks:
			return false
		if data.kind == "fundamental" and reached_wave() < RunRules.fundamental_unlock_wave(id, have):
			return false
		player.stacks[id] = have + 1
		return true
	var gun: WeaponUpgradeData = weapon_upgrades.get(id)
	if gun != null and gun.is_masterwork:
		return false
	return _grant_weapon_upgrade(player, id)


## Level-up grants the next owned-weapon rank. No coins, and no shop visit.
func _grant_weapon_upgrade(player: PlayerState, id: String) -> bool:
	var data: WeaponUpgradeData = weapon_upgrades.get(id)
	if data == null or not player.owned_weapons.has(data.weapon_id):
		return false
	if WeaponPaths.block_reason(player, data, weapon_upgrades) != "":
		return false
	var have := int(player.gun_ranks.get(id, 0))
	if have >= data.max_stacks:
		return false
	player.gun_ranks[id] = have + 1
	var weapon: WeaponData = weapons.get(player.weapon_id)
	if weapon != null and weapon.id == data.weapon_id:
		var cap := _magazine_size(player, weapon)
		if cap > 0 and player.reload_left <= 0.0 and data.behavior == "mag_percent":
			player.ammo = mini(cap, player.ammo + Specializations.magazine_bonus(self, player, weapon))
		elif cap > 0:
			player.ammo = mini(player.ammo, cap)
	return true


func _calling_level() -> bool:
	return level == RunRules.CALLING_LEVEL + 1 or level == RunRules.SECOND_CALLING_LEVEL + 1


func _roll_offer(player: PlayerState, avoid: Array) -> Array[String]:
	if level == RunRules.CALLING_LEVEL + 1 and player.calling == "":
		return OfferBuilder.calling_offer(false, player)
	if level == RunRules.SECOND_CALLING_LEVEL + 1 and player.calling != "" and not player.calling_deepened and player.second_calling == "":
		return OfferBuilder.calling_offer(true, player)
	if avoid.is_empty():
		return OfferBuilder.build(self, player, avoid)
	return OfferBuilder.reroll(self, player, avoid)

func _magazine_size(player: PlayerState, weapon: WeaponData) -> int:
	var override := Masterworks.magazine_override(self, player, weapon)
	if override >= 0:
		return override
	var wacky := WackyGuns.magazine_size(self, player, weapon)
	if wacky >= 0:
		return wacky
	return Gunfire.magazine_size(
		weapon,
		_stat_sum(player, UpgradeData.Stat.MAGAZINE),
		Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.MAGAZINE, weapon_upgrades)
	) + BatchGuns.magazine_bonus(self, player, weapon) + Specializations.magazine_bonus(self, player, weapon)

func _reload_seconds(player: PlayerState, weapon: WeaponData) -> float:
	var override := Masterworks.reload_override(self, player, weapon)
	if override >= 0.0:
		return override
	var wacky := WackyGuns.reload_seconds(self, player, weapon)
	var seconds := 0.0
	if wacky >= 0.0:
		seconds = wacky
	else:
		seconds = Gunfire.reload_seconds(
			weapon,
			_stat_sum(player, UpgradeData.Stat.RELOAD_SPEED),
			Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.RELOAD, weapon_upgrades)
		) * BatchGuns.reload_scale(self, player, weapon)
	# Quick Hands used to refill a holstered gun on swap. With one gun it shortens the reload.
	var hands := int(player.stacks.get("quick_hands", 0))
	if hands > 0:
		seconds *= pow(0.75, float(hands))
	seconds *= ChallengeRuns.reload_scale(self)
	return seconds

func _begin_reload(player: PlayerState, weapon: WeaponData) -> void:
	if player.reload_left > 0.0 or _magazine_size(player, weapon) <= 0:
		return
	var duration := _reload_seconds(player, weapon)
	if duration <= 0.0:
		player.ammo = _magazine_size(player, weapon)
		return
	Specializations.on_reload_started(self, player, weapon)
	player.reload_duration = duration
	player.reload_left = duration
	events.append({"kind": "reload_started", "player_id": player.id})

func _finish_reload(player: PlayerState, weapon: WeaponData) -> void:
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.ammo = _magazine_size(player, weapon)
	player.no_target_time = 0.0
	events.append({"kind": "reload_finished", "player_id": player.id})
	TeslaGun.on_recharged(self, player, weapon)
	BatchGuns.on_reload(self, player, weapon)
	Specializations.on_reload_finished(self, player, weapon)
	Masterworks.on_swap(self, player)

func _stat_sum(player: PlayerState, stat: UpgradeData.Stat) -> float:
	var total := 0.0
	if player == null:
		return 0.0
	for id in player.stacks.keys():
		var data: UpgradeData = upgrades.get(id)
		if data == null or data.stat != stat or data.stat == UpgradeData.Stat.MOVE_SPEED:
			continue
		if data.requires_weapon != "" and data.requires_weapon != player.weapon_id:
			continue
		total += data.amount * float(player.stacks[id])
	if stat == UpgradeData.Stat.DAMAGE:
		total += player.meta_damage
	elif stat == UpgradeData.Stat.RELOAD_SPEED:
		total += player.meta_reload
	return total

func _quantity_multiplier() -> float:
	var extra := maxi(players.size() - 1, 0)
	return 1.0 + float(extra) * config.quantity_scale_per_extra_player

func _health_multiplier() -> float:
	var extra := maxi(players.size() - 1, 0)
	return 1.0 + float(extra) * config.health_scale_per_extra_player

func live_cap() -> int:
	var cap := config.max_live_enemies
	if wave_index >= 0 and wave_index < waves.size():
		var wave: WaveData = waves[wave_index]
		if wave.live_cap > 0:
			cap = wave.live_cap
	return maxi(cap, 1)


func _wave_speed_scale() -> float:
	if wave_index < 0 or wave_index >= waves.size():
		return 1.0
	var wave: WaveData = waves[wave_index]
	if wave.speed_scale <= 0.0:
		return 1.0
	return wave.speed_scale


func _tick_knock(delta: float) -> void:
	for enemy in enemies:
		if enemy.hp <= 0.0:
			continue
		CombatJuice.tick_knock(self, enemy, delta)


func _arm_special(enemy: EnemyState) -> void:
	LanternWisp.arm(enemy)
	if enemy.type_id != "banshee":
		return
	# Stagger the first phase so a pack does not vanish on the same tick.
	enemy.phase_left = 0.0
	enemy.phase_gap = 1.5 + float(posmod(enemy.id, 5)) * 0.55
	# First shriek waits long enough to read the telegraph, then staggers.
	enemy.shriek_gap = 2.6 + float(posmod(enemy.id, 4)) * 0.45
	enemy.shriek_windup = 0.0


func _roster_speed_scale(enemy: EnemyState, data: EnemyData) -> float:
	var scale := 1.0
	if enemy.type_id == "crawler":
		var goal := _attack_goal(enemy, data)
		if enemy.y - goal.y <= CRAWLER_LUNGE_RANGE:
			scale = CRAWLER_LUNGE_SCALE
	if enemy.type_id == "ghoul" and enemy.frenzy_left > 0.0:
		scale *= GHOUL_FRENZY_SCALE
	if enemy.haste_left > 0.0:
		scale *= 1.0 + clampf(enemy.haste_amount, 0.0, 0.4)
	scale *= ChoirlessBishop.speed_scale(enemy)
	return scale


func _defense_hit(enemy: EnemyState, data: EnemyData) -> float:
	if enemy.type_id == "grave_brute":
		return data.attack_damage * BRUTE_DEFENSE_SCALE
	if enemy.type_id == "grave_colossus":
		return data.attack_damage * COLOSSUS_DEFENSE_SCALE
	return data.attack_damage


func _enemy_health_cap(enemy: EnemyState) -> float:
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null:
		return enemy.hp
	return _spawn_hp(data, enemy.type_id)


func _tick_roster(delta: float) -> void:
	for enemy in enemies:
		if enemy.hp <= 0.0:
			continue
		enemy.quiet_time += delta
		if enemy.frenzy_left > 0.0:
			enemy.frenzy_left = maxf(enemy.frenzy_left - delta, 0.0)
		if enemy.haste_left > 0.0:
			enemy.haste_left = maxf(enemy.haste_left - delta, 0.0)
			if enemy.haste_left <= 0.0:
				enemy.haste_amount = 0.0
		if enemy.type_id != "troll" or enemy.quiet_time < TROLL_REGEN_DELAY:
			continue
		var cap := _enemy_health_cap(enemy)
		if enemy.hp < cap:
			enemy.hp = minf(cap, enemy.hp + TROLL_REGEN_RATE * delta)


func _tick_banshees(delta: float) -> void:
	if porch_dim_left > 0.0:
		porch_dim_left = maxf(porch_dim_left - delta, 0.0)
	for enemy in enemies:
		if enemy.hp <= 0.0 or enemy.type_id != "banshee":
			continue
		if enemy.phase_left > 0.0:
			enemy.phase_left = maxf(enemy.phase_left - delta, 0.0)
			if enemy.phase_left <= 0.0:
				enemy.phase_gap = BANSHEE_PHASE_GAP
			continue
		_tick_shriek(enemy, delta)
		if enemy.phase_gap <= 0.0:
			continue
		enemy.phase_gap = maxf(enemy.phase_gap - delta, 0.0)
		if enemy.phase_gap <= 0.0:
			enemy.phase_left = BANSHEE_PHASE
			events.append({"kind": "phased", "enemy_id": enemy.id})


func _tick_shriek(enemy: EnemyState, delta: float) -> void:
	if AbilityRules.salt_holds_banshee(self, enemy):
		enemy.shriek_windup = 0.0
		enemy.shriek_gap = maxf(enemy.shriek_gap, 1.2)
		return
	if enemy.shriek_windup > 0.0:
		enemy.shriek_windup = maxf(enemy.shriek_windup - delta, 0.0)
		if enemy.shriek_windup <= 0.0:
			_release_shriek(enemy)
		return
	if enemy.shriek_gap <= 0.0:
		# Planted fixtures that never armed a shriek stay quiet.
		return
	enemy.shriek_gap = maxf(enemy.shriek_gap - delta, 0.0)
	if enemy.shriek_gap > 0.0:
		return
	enemy.shriek_windup = BANSHEE_SHRIEK_TELEGRAPH
	var mouth_y := enemy.y - float_lift_of(enemy) - body_height_of(enemy) * 0.62
	events.append({
		"kind": "shriek_telegraph",
		"enemy_id": enemy.id,
		"pos": Vector2(enemy.x, mouth_y),
		"radius": BANSHEE_SHRIEK_RADIUS,
	})


func _release_shriek(enemy: EnemyState) -> void:
	enemy.shriek_gap = BANSHEE_SHRIEK_GAP
	enemy.shriek_windup = 0.0
	var origin := Vector2(enemy.x, enemy.y)
	var radius_sq := BANSHEE_SHRIEK_RADIUS * BANSHEE_SHRIEK_RADIUS
	for other in enemies:
		if other.hp <= 0.0 or other.id == enemy.id:
			continue
		var data: EnemyData = enemy_defs.get(other.type_id)
		if data != null and data.is_boss:
			continue
		if origin.distance_squared_to(Vector2(other.x, other.y)) > radius_sq:
			continue
		# Refresh the timer. A second shriek does not raise the haste.
		other.haste_amount = BANSHEE_HASTE
		other.haste_left = BANSHEE_HASTE_TIME
	porch_dim_left = BANSHEE_PORCH_DIM
	var mouth_y := enemy.y - float_lift_of(enemy) - body_height_of(enemy) * 0.62
	events.append({
		"kind": "shriek",
		"enemy_id": enemy.id,
		"pos": Vector2(enemy.x, mouth_y),
		"radius": BANSHEE_SHRIEK_RADIUS,
		"haste": BANSHEE_HASTE,
		"duration": BANSHEE_HASTE_TIME,
		"porch_dim": BANSHEE_PORCH_DIM,
	})


func _scream(enemy: EnemyState) -> void:
	for player in players:
		var slow := BANSHEE_SLOW
		if int(player.stacks.get("deaf_wail", 0)) > 0:
			slow *= 0.5
		player.fire_slow_amount = slow
		player.fire_slow_left = BANSHEE_SLOW_TIME
	var mouth_y := enemy.y - float_lift_of(enemy) - body_height_of(enemy) * 0.62
	events.append({
		"kind": "scream",
		"enemy_id": enemy.id,
		"pos": Vector2(enemy.x, mouth_y),
		"radius": 220.0,
	})


func coffin_in_gate_zone(enemy: EnemyState) -> bool:
	if enemy == null or enemy.type_id != "coffin_bearer":
		return false
	if enemy.attacking:
		return true
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	if data == null:
		return false
	var goal := _attack_goal(enemy, data)
	return enemy.y <= goal.y + COFFIN_GATE_PAD


func _burst_coffin_open(enemy: EnemyState) -> void:
	if enemy == null or enemy.hp <= 0.0 or enemy.type_id != "coffin_bearer":
		return
	enemy.hp = 0.0
	kills += 1
	wave_killed += 1
	uncredited_kills += 1
	_clear_priority(enemy.id)
	events.append({
		"kind": "died",
		"enemy_id": enemy.id,
		"type_id": enemy.type_id,
		"pos": Vector2(enemy.x, enemy.y),
		"height": body_height_of(enemy),
		"xp": 0.0,
		"orbs": [],
		"coins": 0,
		"owner_id": 0,
	})
	_pending_coffins.append({
		"x": enemy.x,
		"y": enemy.y,
		"slot_x": enemy.slot_x,
		"spill": true,
	})


func _flush_coffins() -> void:
	if _pending_coffins.is_empty():
		return
	var pending: Array = _pending_coffins.duplicate()
	_pending_coffins.clear()
	for row in pending:
		if bool(row.get("spill", false)):
			_release_spill(float(row["x"]), float(row["y"]), float(row["slot_x"]))
		else:
			_shatter_coffin(float(row["x"]), float(row["y"]))


func _shatter_coffin(origin_x: float, origin_y: float) -> void:
	events.append({
		"kind": "coffin_shatter",
		"pos": Vector2(origin_x, origin_y - body_height_of_id("coffin_bearer", origin_y) * 0.55),
	})


func _release_spill(origin_x: float, origin_y: float, slot_x: float) -> void:
	events.append({
		"kind": "coffin_burst",
		"pos": Vector2(origin_x, origin_y - body_height_of_id("coffin_bearer", origin_y) * 0.55),
	})
	var offsets: Array[float] = [-28.0, 28.0, 0.0]
	var kinds: Array[String] = ["crawler", "fast_skeleton", "crawler"]
	for i in COFFIN_SPILL:
		var type_id := kinds[i] if i < kinds.size() else "fast_skeleton"
		var data: EnemyData = enemy_defs.get(type_id)
		if data == null:
			continue
		var enemy := EnemyState.new()
		enemy.id = next_enemy_id
		next_enemy_id += 1
		enemy.type_id = type_id
		var side := offsets[i] if i < offsets.size() else 0.0
		enemy.x = origin_x + side
		enemy.y = origin_y + float(i) * 6.0
		enemy.hp = _spawn_hp(data, type_id) * COFFIN_FRAGILE
		var slot := slot_x + side
		enemy.slot_x = clampf(slot, config.house_front_x_min, config.house_front_x_max)
		enemies.append(enemy)
		wave_size += 1
		bodies_spawned += 1
		events.append({"kind": "spawned", "enemy_id": enemy.id, "type_id": type_id})


func body_height_of_id(type_id: String, y: float) -> float:
	var data: EnemyData = enemy_defs.get(type_id)
	if data == null:
		return 100.0
	return data.body_height * config.depth_scale(y)


func _wave_health_scale() -> float:
	if wave_index < 0 or wave_index >= waves.size():
		return 1.0
	var wave: WaveData = waves[wave_index]
	if wave.health_scale <= 0.0:
		return 1.0
	return wave.health_scale

func _scaled_count(count: int) -> int:
	if count <= 0:
		return 0
	return maxi(int(round(float(count) * _quantity_multiplier())), 1)

func _spread_x(index: int, count: int) -> float:
	if count <= 1:
		return config.walk_center()
	var left := config.walk_x_min + 28.0
	var right := config.walk_x_max - 28.0
	return lerpf(left, right, float(index) / float(count - 1))

func _player_index(player: PlayerState) -> int:
	for i in players.size():
		if players[i].id == player.id:
			return i
	return 0

func _home_x(player: PlayerState) -> float:
	return _spread_x(_player_index(player), players.size())

func _formation_offset(player: PlayerState) -> float:
	var count := players.size()
	if count <= 1:
		return 0.0
	var center := (float(count) - 1.0) * 0.5
	return (float(_player_index(player)) - center) * 170.0

func _destinations(targets: Dictionary, allow_fire: bool) -> Dictionary:
	var desired := DefenderTacticalBrain.plan_destinations(self, targets, allow_fire)
	# Movement stays automatic. A click only marks a priority target; nothing
	# in the fight is a move order. A threat on the far side of the roof still
	# draws the defender across. Once that body is in front of the barrel, or
	# the defender has reached the firing slot, hold the deck instead of
	# pacing onto the body's x. Reloading defenders keep walking so the brain
	# can step them off the hottest plank.
	for player in players:
		if not player.active or not allow_fire:
			player.planted = false
			continue
		if player.reload_left > 0.0:
			player.planted = false
			continue
		if not desired.has(player.id):
			desired[player.id] = player.x
		if _refresh_plant(player, float(desired[player.id])):
			desired[player.id] = player.x
	return desired


func _refresh_plant(player: PlayerState, slot_x: float) -> bool:
	var limit := PLANT_RANGE
	var align := PLANT_ALIGN
	if player.planted:
		limit += PLANT_HOLD
		align += PLANT_ALIGN_HOLD
	var muzzle := muzzle_position(player)
	var near := INF
	var in_front := false
	for enemy in enemies:
		if enemy.hp <= 0.0 or is_untargetable(enemy) or not _engageable(enemy):
			continue
		var dist := muzzle.distance_to(_body_center(enemy))
		if dist < near:
			near = dist
		if dist <= limit and absf(enemy.x - player.x) <= align:
			in_front = true
	var lined_up := absf(player.x - slot_x) <= align
	player.planted = near <= limit and (in_front or lined_up)
	return player.planted

func _clear_priority(enemy_id: int) -> void:
	for player in players:
		if player.priority_enemy_id == enemy_id:
			player.priority_enemy_id = -1
			player.priority_time = 0.0


func _engageable(enemy: EnemyState) -> bool:
	# The lift is part of the silhouette, so a floating head counts once it
	# clears the bottom of the frame.
	var height := body_height_of(enemy) + float_lift_of(enemy)
	return SpawnLanes.engageable(enemy, body_radius_of(enemy), height)


func _rate_bonus(player: PlayerState, weapon: WeaponData) -> float:
	return _stat_sum(player, UpgradeData.Stat.FIRE_RATE) + Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.FIRE_RATE, weapon_upgrades)


func _wave_xp_mult() -> float:
	if wave_index < 0 or wave_index >= waves.size():
		return 1.0
	var wave: WaveData = waves[wave_index]
	return wave.xp_mult if wave.xp_mult > 0.0 else 1.0


func _wave_coin_mult() -> float:
	if wave_index < 0 or wave_index >= waves.size():
		return 1.0
	var wave: WaveData = waves[wave_index]
	return wave.coin_mult if wave.coin_mult > 0.0 else 1.0


func _grant_coins(enemy: EnemyState, owner_id: int) -> int:
	var data: EnemyData = enemy_defs.get(enemy.type_id)
	var amount := float(Economy.coins_for(data, wave_index)) * _wave_coin_mult()
	amount *= BloodMoon.coin_multiplier(mutators)
	if ChallengeRuns.has(challenge_mutators, ChallengeRuns.HEAVY_FOG):
		amount *= 1.08
	if ChoirlessBishop.is_bishop(enemy):
		amount = float(ChoirlessBishop.coins_for(self, data))
	if amount <= 0.0:
		return 0
	if RunRules.is_elite(enemy.type_id):
		amount *= BloodMoon.elite_coin_scale(mutators)
	var killer := _coin_player(owner_id)
	if killer != null and Callings.has_calling(killer, "scavenger"):
		amount *= 1.10
	var bonus := Callings.coin_bonus(self)
	if bonus > 0.0:
		amount *= 1.0 + minf(bonus, RunRules.COIN_BONUS_CAP)
	if RunRules.is_elite(enemy.type_id):
		for player in players:
			var stacks := int(player.stacks.get("pickpocket", 0))
			if stacks <= 0:
				continue
			var touch: Dictionary = StatusRules.row(self, enemy).get("touch", {})
			if float(touch.get(str(player.id), 0.0)) > 0.0:
				amount += float(stacks)
	var killer_index := -1
	if killer != null and player_by_id(owner_id) != null:
		killer_index = _player_index(killer)
	var cents := int(round(amount * 100.0))
	var shares := RunRules.split_coin_cents(cents, killer_index, players.size())
	var shown := 0
	for i in players.size():
		var player := players[i]
		_sync_wallet(player)
		var before := player.coin_cents
		var share := int(shares[i]) if i < shares.size() else 0
		if player.meta_coin > 0.0 and share > 0:
			share = int(round(float(share) * (1.0 + player.meta_coin)))
		player.coin_cents += share
		player.coins = player.coin_cents / 100
		player.stat_coins_earned += maxi(player.coins - before / 100, 0)
		Callings.on_coins(self, player, before)
		shown += int(shares[i]) if i < shares.size() else 0
	HouseWorks.apply_tithe(self, shown)
	DevilsBargain.note_coins(self, shown)
	return int(round(amount))


## A survivor's kill pays the defender who bought that window. Ability charge
## stays with a real shooter: [method _note_kill] still passes the shot owner.
func _coin_player(owner_id: int) -> PlayerState:
	var owner := player_by_id(owner_id)
	if owner != null:
		return owner
	var survivor := survivor_by_owner(owner_id)
	if survivor == null:
		return null
	return player_by_id(survivor.buyer_id)


func _gate_up() -> bool:
	return defense_owned("gate") and defense_hp("gate") > 0.0


func _boards_up() -> bool:
	return defense_owned("boards") and defense_hp("boards") > 0.0


func _hurt_defense(id: String, amount: float, at: Vector2, type_id: String = "") -> void:
	if amount <= 0.0 or not defense_state.has(id):
		return
	var row: Dictionary = defense_state[id]
	var before := float(row["hp"])
	if house_shield_on() and _prayer_covers_defenses():
		amount = AbilityRules.absorb_house_hit(self, null, amount)
	row["hp"] = maxf(before - amount, 0.0)
	var broke := before > 0.0 and float(row["hp"]) <= 0.0
	events.append({
		"kind": "defense_hit",
		"id": id,
		"damage": amount,
		"pos": at,
		"broken": broke,
		"type_id": type_id,
	})


func _gate_impact(enemy: EnemyState) -> Vector2:
	return Vector2(enemy.x, enemy.y - body_height_of(enemy) * 0.42)


func _release_from_gate() -> void:
	for enemy in enemies:
		if not enemy.attacking:
			continue
		enemy.attacking = false
		enemy.attack_timer = 0.0
		enemy.swing = 0.0


func _defense_rows() -> Array:
	var ids: Array = defense_state.keys()
	ids.sort()
	var rows: Array = []
	for id in ids:
		var row: Dictionary = defense_state[id]
		rows.append({
			"id": str(id),
			"owned": bool(row.get("owned", false)),
			"hp": float(row.get("hp", 0.0)),
		})
	return rows


func _advance_after_clear() -> void:
	if EndlessMode.is_active(self):
		EndlessMode.prepare_next(self)
		var endless_cleared := wave_index + 1
		if phase != Phase.SHOP and EndlessMode.shop_after(endless_cleared):
			_open_shop(endless_cleared)
			return
		Callings.after_wave(self)
		wave_index += 1
		EndlessMode.ensure_current(self)
		_enter_prep()
		return
	if wave_index >= waves.size() - 1:
		phase = Phase.WON
		projectiles.clear()
		AbilityRules.clear_effects(self)
		DevilsBargain.settle(self, true)
		events.append({"kind": "won", "kills": kills})
		return
	var cleared := wave_index + 1
	# phase is still SHOP while the shop is closing, so this does not reopen it.
	if phase != Phase.SHOP and SHOP_CLEARS.has(cleared):
		_open_shop(cleared)
		return
	Callings.after_wave(self)
	wave_index += 1
	_enter_prep()


## Classic victory can keep the same hill going as Endless. Wave 30 stays
## cleared, the wave-30 shop opens, then wave 31 walks on.
func continue_endless() -> bool:
	if phase != Phase.WON:
		return false
	run_mode = EndlessMode.MODE
	endless_active = true
	EndlessMode.ensure_wave(self, authored_wave_count + 1)
	_open_shop(authored_wave_count)
	return true


func _tick_pick(delta: float) -> void:
	pick_time += delta
	if pick_time >= AbilityRules.PICK_TIMEOUT:
		_close_pick(true)
		return
	if _everyone_picked():
		_close_pick(false)


func _close_pick(timed_out: bool) -> void:
	if phase != Phase.PICK:
		return
	for player in players:
		if player.ability_id == "" or not abilities.has(player.ability_id):
			if abilities.has(AbilityRules.DEFAULT_ID):
				player.ability_id = AbilityRules.DEFAULT_ID
		player.pick_ready = false
		player.ability_charge = 0
		player.ability_left = 0.0
	pick_time = 0.0
	events.append({"kind": "pick_closed", "timed_out": timed_out})
	_enter_prep()


func _everyone_picked() -> bool:
	var any := false
	for player in players:
		if not player.active:
			continue
		any = true
		if player.ability_id == "" or not player.pick_ready:
			return false
	return any


func choosing_pick_names() -> PackedStringArray:
	var names := PackedStringArray()
	for player in players:
		if not player.active:
			continue
		var label := player.display_name if player.display_name != "" else "Player %d" % player.id
		var state := "ready" if player.pick_ready else ("picked" if player.ability_id != "" else "choosing")
		names.append("%s|%s" % [label, state])
	return names


func command_pick(player_id: int, ability_id: String) -> bool:
	if phase != Phase.PICK:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active or not abilities.has(ability_id):
		return false
	player.ability_id = ability_id
	player.pick_ready = false
	events.append({"kind": "pick_choice", "player_id": player.id, "id": ability_id})
	return true


func command_pick_ready(player_id: int) -> bool:
	if phase != Phase.PICK:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active or player.ability_id == "":
		return false
	player.pick_ready = true
	events.append({"kind": "pick_ready", "player_id": player.id})
	if _everyone_picked():
		_close_pick(false)
	return true


func command_cast(player_id: int) -> bool:
	return AbilityRules.cast(self, player_by_id(player_id))


func command_switch_ability(player_id: int, ability_id: String) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active or not abilities.has(ability_id):
		return false
	if player.ability_id == ability_id:
		return true
	if player.coins < AbilityRules.SWITCH_COST:
		return false
	_spend(player, AbilityRules.SWITCH_COST)
	var refund := _ability_spend_refund(player)
	if refund > 0:
		player.coins += refund
		player.coin_cents += refund * 100
	player.ability_id = ability_id
	player.ability_charge = 0
	player.ability_left = 0.0
	purchase_log.append("switch %s" % ability_id)
	events.append({"kind": "purchase", "player_id": player.id, "id": ability_id, "what": "ability"})
	return true


func command_buy_ability(player_id: int, upgrade_id: String) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	var data: AbilityUpgradeData = ability_upgrades.get(upgrade_id)
	if player == null or not player.active or data == null:
		return false
	if data.ability_id != player.ability_id:
		return false
	var have := int(player.ability_ranks.get(upgrade_id, 0))
	if have >= data.max_stacks:
		return false
	var cost := AbilityRules.price(data, have)
	if cost <= 0 or player.coins < cost:
		return false
	_spend(player, cost)
	player.ability_ranks[upgrade_id] = have + 1
	var cap := AbilityRules.charge_cost(self, player)
	if cap > 0:
		player.ability_charge = mini(player.ability_charge, cap)
	purchase_log.append("ability %s" % upgrade_id)
	events.append({"kind": "purchase", "player_id": player.id, "id": upgrade_id, "what": "ability_upgrade"})
	return true


func command_ability(player_id: int, action: String, id: String = "") -> bool:
	match action:
		"pick":
			return command_pick(player_id, id)
		"ready":
			return command_pick_ready(player_id)
		"cast":
			return command_cast(player_id)
		_:
			return false


## Guns this defender is not holding, weighted, up to [constant GUN_OFFER_COUNT].
## Called once per shop visit. Buying does not roll again.
func _roll_gun_offers(player: PlayerState) -> void:
	if player == null:
		return
	_ensure_loadout(player)
	var held := {}
	if player.weapon_id != "":
		held[player.weapon_id] = true
	var ids: Array = weapons.keys()
	ids.sort()
	var pool: Array[String] = []
	var weights: Array[float] = []
	for id in ids:
		var data: WeaponData = weapons[id]
		if data == null or held.has(str(id)):
			continue
		if not _gun_offerable(player, data):
			continue
		pool.append(str(id))
		var weight := data.offer_weight
		if weight <= 0.0:
			weight = 1.0
		weights.append(weight)
	# Sandbox lists every gun the defender is not holding, so the first shop
	# can put the late wacky guns on the counter without waiting for wave 16.
	if sandbox_unlock_all:
		pool.sort_custom(func(a: String, b: String) -> bool:
			var aw := WackyGuns.is_wacky(a)
			var bw := WackyGuns.is_wacky(b)
			if aw != bw:
				return aw
			return MetaProgression.WEAPON_ORDER.find(a) < MetaProgression.WEAPON_ORDER.find(b)
		)
		player.gun_offers = pool
		return
	var picked: Array[String] = []
	var want := mini(GUN_OFFER_COUNT, pool.size())
	while picked.size() < want and not pool.is_empty():
		var total := 0.0
		for weight in weights:
			total += weight
		if total <= 0.0:
			break
		var cursor := offer_rng.randf() * total
		var index := weights.size() - 1
		var acc := 0.0
		for i in weights.size():
			acc += weights[i]
			if cursor < acc:
				index = i
				break
		picked.append(pool[index])
		pool.remove_at(index)
		weights.remove_at(index)
	# The pistol cannot hold the hill. The first shop shows the rifle whenever
	# the defender owns no core gun, including when the SMG is already offered.
	if not player.owned_weapons.has("rifle") and not player.owned_weapons.has("smg") and not picked.is_empty():
		if not picked.has("rifle") and weapons.has("rifle") and _gun_offerable(player, weapons["rifle"]) and not held.has("rifle"):
			picked[_specialty_offer_slot(picked)] = "rifle"
		elif not picked.has("smg") and weapons.has("smg") and _gun_offerable(player, weapons["smg"]) and not held.has("smg"):
			picked[picked.size() - 1] = "smg"
	# Odd seeds each meet a different specialty from the wave-10 shop on, so the
	# four new guns are on a counter instead of losing the roll to the SMG.
	var featured := _featured_special()
	if wave_index >= 9 and featured != "" and not picked.is_empty():
		var holds_core := player.owned_weapons.has("rifle") or player.owned_weapons.has("smg")
		var holds_special := false
		for sid in ["shotgun", "revolver", "blunderbuss", "crossbow"]:
			if player.owned_weapons.has(sid) or held.has(sid):
				holds_special = true
				break
		if holds_core and not holds_special and not picked.has(featured):
			var data: WeaponData = weapons.get(featured)
			if data != null and _gun_offerable(player, data) and not held.has(featured):
				var slot := _specialty_offer_slot(picked)
				var kicking := str(picked[slot])
				if kicking != "rifle" and kicking != "smg" and kicking != "tesla":
					picked[slot] = featured
	player.gun_offers = picked


## Last offer that is not a core gun. Core guns stay on the counter.
func _specialty_offer_slot(picked: Array[String]) -> int:
	for i in range(picked.size() - 1, -1, -1):
		var id := str(picked[i])
		if id != "rifle" and id != "smg" and id != "tesla":
			return i
	return picked.size() - 1


## Seeds 1, 3, 5 and 7. Empty for even seeds, which keep the rifle and the SMG.
func _featured_special() -> String:
	var seed := int(rng.seed)
	if seed % 2 == 0:
		return ""
	# Seed 1 takes the shotgun. Seeds 3 and 7 take the crossbow, because a stake
	# is the right shot only while a heavy is the body in front, and one of
	# those runs cannot show the gun on its own.
	var order: Array[String] = ["shotgun", "crossbow", "blunderbuss", "crossbow"]
	return order[int((seed - 1) / 2) % order.size()]


func _gun_offerable(player: PlayerState, data: WeaponData) -> bool:
	if player.owned_weapons.has(data.id):
		return true
	if data.unlock_wave > 0 and not weapon_unlocked(data):
		return false
	if not weapon_meta_unlocked(player, data):
		return false
	if data.shop_price > 0:
		return weapon_unlocked(data)
	return config != null and data.id == config.starting_weapon_id


func _open_shop(cleared: int) -> void:
	phase = Phase.SHOP
	shop_time = 0.0
	projectiles.clear()
	AbilityRules.clear_effects(self)
	BatchGuns.clear_field(self)
	masonry_shop = 0
	scavenger_discount_used = false
	for player in players:
		player.shop_ready = false
		player.forged_this_shop = false
		_sync_wallet(player)
		if cleared == 5 and player.coins < RunRules.STRONGBOX_FLOOR:
			var top := RunRules.STRONGBOX_FLOOR - player.coins
			player.coins += top
			player.coin_cents += top * 100
			player.stat_coins_earned += top
		_roll_gun_offers(player)
		Traps.roll_offers(self, player)
		if player.layaway_gun != "" and not player.gun_offers.has(player.layaway_gun) and not player.gun_offers.is_empty():
			player.gun_offers[player.gun_offers.size() - 1] = player.layaway_gun
		player.layaway_gun = ""
	_reset_streaks()
	DevilsBargain.on_shop_opened(self, cleared)
	purchase_log.append("shop after wave %d" % cleared)
	events.append({
		"kind": "shop_opened",
		"wave": cleared,
		"timeout": config.shop_timeout_seconds,
	})


func _close_shop(timed_out: bool) -> void:
	if phase != Phase.SHOP:
		return
	HouseWorks.refund_open(self)
	AtticContraption.refund_open(self)
	DevilsBargain.on_shop_closed(self)
	for player in players:
		player.shop_ready = false
	shop_time = 0.0
	events.append({"kind": "shop_closed", "timed_out": timed_out})
	_advance_after_clear()


func _tick_shop(delta: float) -> void:
	shop_time += delta
	var limit := config.shop_timeout_seconds
	if limit <= 0.0:
		limit = 45.0
	if shop_time >= limit:
		purchase_log.append("shop timeout")
		_close_shop(true)
		return
	if _everyone_ready():
		_close_shop(false)


func _everyone_ready() -> bool:
	var any := false
	for player in players:
		if not player.active:
			continue
		any = true
		if not player.shop_ready:
			return false
	return any


func choosing_shop_names() -> PackedStringArray:
	var names := PackedStringArray()
	for player in players:
		if not player.active:
			continue
		var label := player.display_name if player.display_name != "" else "Player %d" % player.id
		names.append("%s|%s" % [label, "ready" if player.shop_ready else "shopping"])
	return names


func command_shop_ready(player_id: int, ready: bool) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active:
		return false
	player.shop_ready = ready
	events.append({"kind": "shop_ready", "player_id": player.id, "ready": ready})
	if _everyone_ready():
		_close_shop(false)
	return true


func command_equip(player_id: int, weapon_id: String, _replace_slot: int = -1) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active:
		return false
	if not player.owned_weapons.has(weapon_id) or not weapons.has(weapon_id):
		return false
	_ensure_loadout(player)
	return _hold_gun(player, weapon_id)


## Mid-wave swapping is disabled. Kept so old co-op clients do not error.
func command_weapon_slot(_player_id: int, _slot: int) -> bool:
	return false


func command_swap(_player_id: int) -> bool:
	return false


func _ensure_loadout(player: PlayerState) -> void:
	var held := player.weapon_id
	if held == "":
		for gun_id in player.loadout:
			if str(gun_id) != "":
				held = str(gun_id)
				break
	if held == "" and player.owned_weapons.size() > 0:
		held = player.owned_weapons[0]
	player.take_gun(held)


func _hold_gun(player: PlayerState, weapon_id: String) -> bool:
	_ensure_loadout(player)
	if weapon_id == "" or not weapons.has(weapon_id):
		return false
	if player.weapon_id == weapon_id:
		player.take_gun(weapon_id)
		return true
	if player.weapon_id != "":
		player.ammo_by_gun[player.weapon_id] = player.ammo
	player.reload_left = 0.0
	player.reload_duration = 0.0
	player.no_target_time = 0.0
	player.bloom = 0.0
	player.take_gun(weapon_id)
	var weapon: WeaponData = weapons[weapon_id]
	if player.ammo_by_gun.has(weapon_id):
		player.ammo = int(player.ammo_by_gun[weapon_id])
	else:
		player.ammo = _magazine_size(player, weapon)
	var cap := _magazine_size(player, weapon)
	if cap > 0:
		player.ammo = mini(player.ammo, cap)
	player.ammo_by_gun[weapon_id] = player.ammo
	player.swap_left = 0.0
	TeslaGun.clear_charge(self, player.id)
	HordeGuns.on_swap(self, player.id)
	Masterworks.on_swap(self, player)
	events.append({"kind": "weapon_swap", "player_id": player.id, "weapon_id": weapon_id})
	return true


func command_buy_weapon(player_id: int, weapon_id: String, replace_slot: int = -1) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	var data: WeaponData = weapons.get(weapon_id)
	if player == null or not player.active or data == null:
		return false
	if not player.gun_offers.has(weapon_id):
		return false
	if player.owned_weapons.has(weapon_id):
		return command_equip(player_id, weapon_id, replace_slot)
	_ensure_loadout(player)
	if data.shop_price <= 0 or player.coins < data.shop_price:
		return false
	if not weapon_available(player, data):
		return false
	_spend(player, data.shop_price)
	player.owned_weapons.append(weapon_id)
	player.ammo_by_gun[weapon_id] = data.magazine_size
	_grant_field_training(player, weapon_id)
	if player.focus_gun == "":
		player.focus_gun = weapon_id
	purchase_log.append("buy %s" % weapon_id)
	events.append({"kind": "purchase", "player_id": player.id, "id": weapon_id, "what": "weapon"})
	return command_equip(player_id, weapon_id, replace_slot)


func grant_rank(player_id: int, upgrade_id: String) -> bool:
	var player := player_by_id(player_id)
	if player == null:
		return false
	return _grant_weapon_upgrade(player, upgrade_id)


func command_buy_upgrade(player_id: int, upgrade_id: String) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	var data: WeaponUpgradeData = weapon_upgrades.get(upgrade_id)
	if player == null or not player.active or data == null or not data.is_masterwork:
		return false
	if reached_wave() < RunRules.MASTERWORK_SHOP_WAVE:
		return false
	if player.forged_this_shop:
		return false
	if not player.owned_weapons.has(data.weapon_id):
		return false
	if not WeaponPaths.path_complete(player, data.weapon_id, weapon_upgrades):
		return false
	if WeaponPaths.locked_path(player, data.weapon_id, weapon_upgrades) != data.path_id:
		return false
	var have := int(player.gun_ranks.get(upgrade_id, 0))
	if have >= data.max_stacks:
		return false
	var cost := RunRules.masterwork_price(data.weapon_id, player.masterworks_forged)
	if player.coins < cost:
		return false
	_spend(player, cost)
	player.gun_ranks[upgrade_id] = have + 1
	player.masterworks_forged += 1
	player.forged_this_shop = true
	var weapon: WeaponData = weapons.get(player.weapon_id)
	if weapon != null and weapon.id == data.weapon_id:
		var cap := _magazine_size(player, weapon)
		if cap > 0:
			player.ammo = mini(player.ammo, cap)
	purchase_log.append("upgrade %s" % upgrade_id)
	events.append({"kind": "purchase", "player_id": player.id, "id": upgrade_id, "what": "upgrade"})
	return true


func command_buy_defense(player_id: int, defense_id: String) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active:
		return false
	_sync_wallet(player)
	var need := HouseWorks.next_price(self, defense_id)
	if need <= 0:
		return false
	var room := need - HouseWorks.pledged(self, defense_id)
	return HouseWorks.pledge(self, player, defense_id, mini(player.coins, room))


func command_repair(player_id: int, defense_id: String, full: bool) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	var data: DefenseData = defense_defs.get(defense_id)
	if player == null or not player.active or data == null or not defense_owned(defense_id):
		return false
	var missing := defense_missing(defense_id)
	if missing <= 0.5:
		return false
	var heal := missing if full else missing * 0.5
	var cost := Economy.repair_cost(heal, data.repair_per_hp)
	if cost <= 0 or player.coins < cost:
		return false
	_spend(player, cost)
	var row: Dictionary = defense_state[defense_id]
	row["hp"] = minf(float(row["hp"]) + heal, defense_max(defense_id))
	purchase_log.append("repair %s %d" % [defense_id, cost])
	events.append({"kind": "purchase", "player_id": player.id, "id": defense_id, "what": "repair"})
	return true


func survivor_count() -> int:
	var count := 0
	for survivor in survivors:
		if survivor.owned:
			count += 1
	return count


func survivor_price() -> int:
	return SurvivorLayout.price_for_count(survivor_count())


func survivor_by_owner(owner_id: int) -> SurvivorState:
	var slot := SurvivorState.slot_from_owner(owner_id)
	if slot < 0 or slot >= survivors.size():
		return null
	var survivor := survivors[slot]
	if not survivor.owned:
		return null
	return survivor


## Closest to the house among enemies this window can reach.
## Ties go to the body nearer the window, so two at the same depth can split.
func survivor_target(survivor: SurvivorState) -> EnemyState:
	if survivor == null or not survivor.owned:
		return null
	var weapon := _survivor_weapon()
	if weapon == null:
		return null
	var muzzle := SurvivorLayout.muzzle_position(config, survivor.slot)
	var reach := weapon.max_range if weapon.max_range > 0.0 else 1500.0
	var best: EnemyState = null
	var best_y := INF
	var best_d := INF
	for enemy in enemies:
		if enemy.hp <= 0.0 or not _engageable(enemy):
			continue
		var dist := muzzle.distance_to(_body_center(enemy))
		if dist > reach:
			continue
		if drill_tier >= 2 and StatusRules._marked(self, enemy):
			best = enemy
			best_y = -INF
			best_d = dist
			continue
		if enemy.y < best_y - 0.01 or (absf(enemy.y - best_y) <= 0.01 and dist < best_d):
			best = enemy
			best_y = enemy.y
			best_d = dist
	return best


func command_buy_survivor(player_id: int) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.active:
		return false
	var slot := -1
	for survivor in survivors:
		if not survivor.owned:
			slot = survivor.slot
			break
	if slot < 0:
		return false
	_sync_wallet(player)
	var need := HouseWorks.next_price(self, "survivors")
	if need <= 0:
		return false
	var room := need - HouseWorks.pledged(self, "survivors")
	return HouseWorks.pledge(self, player, "survivors", mini(player.coins, room))


func _survivor_weapon() -> WeaponData:
	if drill_tier >= 1 and weapons.has("rifle"):
		return weapons.get("rifle") as WeaponData
	return weapons.get(config.starting_weapon_id) as WeaponData


func _reset_survivors() -> void:
	survivors = []
	var weapon := _survivor_weapon()
	var mag := weapon.magazine_size if weapon != null else 8
	for i in SurvivorLayout.slot_count():
		var state := SurvivorState.new()
		state.slot = i
		state.ammo = mag
		survivors.append(state)


func _survivor_rows() -> Array:
	var rows: Array = []
	for survivor in survivors:
		rows.append(survivor.to_dict())
	return rows


func command_respec(player_id: int, weapon_id: String) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	var data: WeaponData = weapons.get(weapon_id)
	if player == null or not player.active or data == null:
		return false
	return WeaponPaths.respec(self, player, data)


func command_shop(player_id: int, action: String, id: String, full: bool = true, slot: int = -1) -> bool:
	match action:
		"weapon":
			return command_buy_weapon(player_id, id, slot)
		"upgrade":
			return command_buy_upgrade(player_id, id)
		"defense":
			return command_buy_defense(player_id, id)
		"repair":
			return command_repair(player_id, id, full)
		"survivor":
			return command_buy_survivor(player_id)
		"ability":
			return command_switch_ability(player_id, id)
		"ability_upgrade":
			return command_buy_ability(player_id, id)
		"respec":
			return command_respec(player_id, id)
		"masterwork":
			return command_buy_upgrade(player_id, id)
		"pledge":
			return HouseWorks.pledge(self, player_by_id(player_id), id, 10 if not full else player_by_id(player_id).coins)
		"masonry":
			return HouseWorks.buy_masonry(self, player_by_id(player_id))
		"layaway":
			return command_layaway(player_id, id)
		"focus":
			return command_focus(player_id, id)
		"field_path":
			return command_field_path(player_id, id)
		"ready":
			return command_shop_ready(player_id, true)
		"equip":
			return command_equip(player_id, id, slot)
		"trap":
			return command_buy_trap(player_id, id)
		"contraption":
			var buyer := player_by_id(player_id)
			if buyer == null:
				return false
			return AtticContraption.pledge(self, buyer, id, 10 if not full else buyer.coins)
		"bargain":
			return DevilsBargain.vote(self, player_by_id(player_id), id)
		_:
			return false


func command_buy_trap(player_id: int, trap_id: String) -> bool:
	return Traps.buy(self, player_by_id(player_id), trap_id)


func command_place_trap(player_id: int, x: float, y: float) -> bool:
	return Traps.place(self, player_by_id(player_id), x, y)


func command_aim_gourd(player_id: int, trap_uid: int) -> bool:
	return Traps.aim_gourd(self, player_by_id(player_id), trap_uid)

func _spawn_hp(data: EnemyData, type_id: String) -> float:
	if data == null:
		return 1.0
	var hp := RunRules.enemy_hp(data.max_health, type_id, reached_wave(), players.size(), _wave_health_scale(), enemy_blend())
	if RunRules.is_elite(type_id):
		hp *= BloodMoon.elite_hp_scale(mutators)
	return hp


func _tick_level_up(delta: float) -> void:
	level_up_time += delta
	if level_up_time < RunRules.LEVEL_UP_TIMEOUT:
		return
	for player in players:
		if player.active and player.choosing and not player.offer_ids.is_empty():
			command_choose(player.id, 0)


func _grant_field_training(player: PlayerState, weapon_id: String) -> void:
	var ranks := RunRules.field_training_ranks(reached_wave())
	if ranks <= 0:
		return
	var ids := WeaponPaths.path_ids(weapon_upgrades, weapon_id)
	if ids.is_empty():
		return
	var path := player.field_path_choice
	if path == "" or not ids.has(path):
		path = ids[0]
	for rank in range(1, ranks + 1):
		for id in weapon_upgrades.keys():
			var data: WeaponUpgradeData = weapon_upgrades[id]
			if data == null or data.weapon_id != weapon_id or data.path_id != path or data.path_rank != rank or data.is_masterwork:
				continue
			_grant_weapon_upgrade(player, data.id)
			break


func command_focus(player_id: int, weapon_id: String) -> bool:
	var player := player_by_id(player_id)
	if player == null or not player.owned_weapons.has(weapon_id):
		return false
	player.focus_gun = weapon_id
	return true


func command_field_path(player_id: int, path_id: String) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	if player == null or path_id == "":
		return false
	for id in weapon_upgrades.keys():
		var data: WeaponUpgradeData = weapon_upgrades[id]
		if data != null and data.path_id == path_id:
			player.field_path_choice = path_id
			return true
	return false


func command_layaway(player_id: int, weapon_id: String) -> bool:
	if phase != Phase.SHOP:
		return false
	var player := player_by_id(player_id)
	if player == null or not player.gun_offers.has(weapon_id):
		return false
	player.layaway_gun = weapon_id
	return true


func _ability_spend_refund(player: PlayerState) -> int:
	var data := AbilityRules.upgrade_for(self, player.ability_id)
	if data == null:
		return 0
	var have := int(player.ability_ranks.get(data.id, 0))
	var spent := 0
	for i in have:
		spent += AbilityRules.price(data, i)
	return spent / 2


func _spectral_ally_scale(player: PlayerState) -> float:
	for other in players:
		if other.id == player.id:
			continue
		if other.ability_id == "spectral" and other.ability_left > 0.05:
			var up := AbilityRules.upgrade_for(self, "spectral")
			if AbilityRules.stacks_of(other, up) >= 3:
				var stats := AbilityRules.stats_for(self, other)
				return 1.0 + (float(stats.get("mult", 1.0)) - 1.0) * 0.5
	return 1.0


func _flask_ally_scale(enemy: EnemyState, owner_id: int) -> float:
	if enemy == null or enemy.slow_left <= 0.0:
		return 1.0
	for player in players:
		if player.id == owner_id or player.ability_id != "flask":
			continue
		var up := AbilityRules.upgrade_for(self, "flask")
		if AbilityRules.stacks_of(player, up) >= 3:
			return 1.08
	return 1.0

