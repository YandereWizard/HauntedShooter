extends RefCounted
class_name Gunfire

## Every gun asks this file how fast it shoots, how hard it hits, and how it spreads.
## Distance scaling lives in [method range_factor] so a later change can make close
## shots faster and far shots slower without editing the reload loop.

## Off until a distance rule is switched on. Close shots then use [constant CLOSE_FACTOR]
## (faster than the written fire rate). Shots past [constant FAR_RANGE_PX] use
## [constant FAR_FACTOR], which is 33% slower.
const DISTANCE_FIRE_RATE := false
const CLOSE_RANGE_PX := 340.0
const FAR_RANGE_PX := 820.0
const CLOSE_FACTOR := 1.18
const FAR_FACTOR := 0.67
## Shared far-rate scale used when a gun keeps range slowdown and does not set its own.
const DEFAULT_FAR_SCALE := 0.67
## Cone half-angle never closes past this, so a maxed track still has a readable reticle.
const MIN_CONE_DEGREES := 0.15

static func range_factor(muzzle: Vector2, aim: Vector2) -> float:
	if not DISTANCE_FIRE_RATE:
		return 1.0
	var distance := muzzle.distance_to(aim)
	if distance <= CLOSE_RANGE_PX:
		return CLOSE_FACTOR
	if distance >= FAR_RANGE_PX:
		return FAR_FACTOR
	var t := (distance - CLOSE_RANGE_PX) / (FAR_RANGE_PX - CLOSE_RANGE_PX)
	return lerpf(CLOSE_FACTOR, FAR_FACTOR, t)


static func shots_per_second(weapon: WeaponData, rate_bonus: float, muzzle: Vector2, aim: Vector2) -> float:
	var rate := weapon.shots_per_second * (1.0 + rate_bonus) * range_factor(muzzle, aim)
	return maxf(rate, 0.05)


## Seconds between shots at [param distance_t] (0 at the house, 1 at the spawn),
## before fire-rate bonuses. A gun with [member WeaponData.far_interval_penalty]
## blends the interval itself. Everyone else keeps the rate-scale blend.
static func base_shot_interval(weapon: WeaponData, distance_t: float) -> float:
	if weapon == null:
		return 1.0
	var close_iv := 1.0 / maxf(weapon.shots_per_second, 0.05)
	if not weapon.range_slowdown:
		return close_iv
	var t := clampf(distance_t, 0.0, 1.0)
	var scale := far_rate_scale(weapon)
	if weapon.far_interval_penalty > 0.0:
		var far_iv := close_iv / maxf(scale, 0.05) + weapon.far_interval_penalty
		return lerpf(close_iv, far_iv, t)
	var rate_scale := lerpf(1.0, scale, t)
	return close_iv / maxf(rate_scale, 0.05)


## [param rate_mult] is 1 plus every fire-rate bonus. It divides the interval,
## so a percentage applies to the close rate and to the far rate alike.
static func aimed_rate(weapon: WeaponData, rate_mult: float, distance_t: float) -> float:
	var interval := base_shot_interval(weapon, distance_t) / maxf(rate_mult, 0.05)
	return 1.0 / maxf(interval, 0.02)


static func far_shots_per_second(weapon: WeaponData) -> float:
	return aimed_rate(weapon, 1.0, 1.0)


static func rank_sum(player: PlayerState, weapon_id: String, effect: WeaponUpgradeData.Effect, catalog: Dictionary) -> float:
	var total := 0.0
	if player == null:
		return 0.0
	for id in player.gun_ranks.keys():
		var data: WeaponUpgradeData = catalog.get(str(id))
		if data == null or data.weapon_id != weapon_id or data.effect != effect:
			continue
		total += data.amount * float(player.gun_ranks[id])
	return total


static func damage_factor(character_bonus: float, upgrade_bonus: float) -> float:
	return maxf(1.0 + character_bonus + upgrade_bonus, 0.05)


static func pierce_count(weapon: WeaponData, character_points: float, upgrade_points: float) -> int:
	return maxi(weapon.base_pierce + int(round(character_points + upgrade_points)), 0)


static func far_rate_scale(weapon: WeaponData) -> float:
	if weapon == null:
		return DEFAULT_FAR_SCALE
	if not weapon.range_slowdown:
		return 1.0
	if weapon.far_rate_scale > 0.0:
		return weapon.far_rate_scale
	return DEFAULT_FAR_SCALE


## Shop accuracy (and a negative spread track) summed for one gun.
static func accuracy_totals(player: PlayerState, weapon_id: String, catalog: Dictionary) -> Dictionary:
	var tighten := 0.0
	var bloom_cut := 0.0
	var cap_cut := 0.0
	var recover := 0.0
	if player == null:
		return {"tighten": tighten, "bloom_cut": bloom_cut, "cap_cut": cap_cut, "recover": recover}
	for id in player.gun_ranks.keys():
		var data: WeaponUpgradeData = catalog.get(str(id))
		if data == null or data.weapon_id != weapon_id:
			continue
		var stacks := float(player.gun_ranks[id])
		if data.effect == WeaponUpgradeData.Effect.SPREAD:
			tighten += -data.amount * stacks
		elif data.effect == WeaponUpgradeData.Effect.ACCURACY:
			tighten += data.amount * stacks
			bloom_cut += data.bloom_amount * stacks
			cap_cut += data.bloom_cap_amount * stacks
			recover += data.recovery_amount * stacks
	return {"tighten": tighten, "bloom_cut": bloom_cut, "cap_cut": cap_cut, "recover": recover}


static func bloom_kick(weapon: WeaponData, bloom_cut: float) -> float:
	if weapon == null:
		return 0.0
	return maxf(weapon.bloom_per_shot - bloom_cut, 0.0)


static func bloom_cap(weapon: WeaponData, cap_cut: float) -> float:
	if weapon == null:
		return 0.0
	return maxf(weapon.bloom_max - cap_cut, 0.0)


static func bloom_recover(weapon: WeaponData, extra: float) -> float:
	if weapon == null:
		return 0.0
	return maxf(weapon.bloom_recover + extra, 0.0)


## Half-angle in degrees. [param distance_t] is 0 at the house and 1 at the far spawn.
## [param character_degrees] is the level-up sum and is negative when the card tightens.
static func cone_degrees(weapon: WeaponData, character_degrees: float, tighten: float, bloom: float, distance_t: float) -> float:
	if weapon == null:
		return MIN_CONE_DEGREES
	var far_written := weapon.spread_far_degrees if weapon.spread_far_degrees > 0.0 else weapon.spread_degrees
	var shift := character_degrees - tighten
	var close := weapon.spread_degrees + shift
	var far := far_written + shift
	var cone := lerpf(close, far, clampf(distance_t, 0.0, 1.0)) + maxf(bloom, 0.0)
	return maxf(cone, MIN_CONE_DEGREES)


static func rate_blurb(weapon: WeaponData) -> String:
	if weapon == null:
		return ""
	var close := weapon.shots_per_second
	var far := far_shots_per_second(weapon)
	if far >= close - 0.01:
		return "%.2f shots/s at any range" % close
	return "%.2f close / %.2f far shots/s" % [close, far]


static func range_blurb(weapon: WeaponData) -> String:
	if weapon == null or not weapon.range_slowdown:
		return "No range slowdown"
	if weapon.far_interval_penalty > 0.0:
		return "Far %.2fs between shots" % base_shot_interval(weapon, 1.0)
	return "Range slowdown to %d%%" % int(round(far_rate_scale(weapon) * 100.0))


static func upgrade_effect_line(data: WeaponUpgradeData, stacks: int) -> String:
	if data == null:
		return ""
	var n := float(maxi(stacks, 0))
	match data.effect:
		WeaponUpgradeData.Effect.DAMAGE:
			return "+%d%% damage" % int(round(data.amount * n * 100.0))
		WeaponUpgradeData.Effect.FIRE_RATE:
			return "+%d%% fire rate" % int(round(data.amount * n * 100.0))
		WeaponUpgradeData.Effect.MAGAZINE:
			return "+%d rounds" % int(round(data.amount * n))
		WeaponUpgradeData.Effect.RELOAD:
			return "-%d%% reload" % int(round(data.amount * n * 100.0))
		WeaponUpgradeData.Effect.PIERCE:
			return "+%d pierce" % int(round(data.amount * n))
		WeaponUpgradeData.Effect.SPREAD:
			return "%+.1f° spread" % (data.amount * n)
		WeaponUpgradeData.Effect.ACCURACY:
			return "-%.2f° cone, -%.2f bloom\n-%.2f cap, +%.2f°/s" % [
				data.amount * n,
				data.bloom_amount * n,
				data.bloom_cap_amount * n,
				data.recovery_amount * n,
			]
		WeaponUpgradeData.Effect.SPECIAL:
			return data.effect_text
		_:
			return data.effect_text


static func upgrade_rank_text(data: WeaponUpgradeData, index: int) -> String:
	var cost := Economy.stack_price(data.price, index)
	var stacks := index + 1
	return "Rank %d · %d coins\n%s" % [stacks, cost, upgrade_effect_line(data, stacks)]


static func magazine_size(weapon: WeaponData, character_bonus: float, upgrade_bonus: float) -> int:
	if weapon == null or weapon.magazine_size <= 0:
		return 0
	return maxi(weapon.magazine_size + int(round(character_bonus + upgrade_bonus)), 1)


static func reload_seconds(weapon: WeaponData, character_bonus: float, upgrade_bonus: float) -> float:
	var faster := clampf(character_bonus, 0.0, 0.65)
	var extra := clampf(upgrade_bonus, 0.0, 0.5)
	return weapon.reload_seconds * (1.0 - faster) * (1.0 - extra)


## Critical hits and headshots are one roll. Weapon paths add to the same
## chance and the same multiplier; a shot is either a crit/headshot or it is not.
static func crit_chance(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	var chance := 0.0
	if player != null:
		chance = clampf(sim._stat_sum(player, UpgradeData.Stat.CRIT_CHANCE), 0.0, 0.8)
		chance += Specializations.crit_chance_bonus(sim, player, weapon)
	return clampf(chance, 0.0, 1.0)


static func crit_multiplier(sim: GameSimulation, player: PlayerState, weapon: WeaponData) -> float:
	var multiplier := 1.5
	if sim != null and sim.progression != null:
		multiplier = sim.progression.base_crit_multiplier
	if player != null:
		multiplier += sim._stat_sum(player, UpgradeData.Stat.CRIT_DAMAGE)
		multiplier += Specializations.crit_damage_bonus(sim, player, weapon)
		if player.requiem_crit_left > 0.0:
			multiplier += AbilityRules.REQUIEM_CRIT
	if sim != null:
		multiplier *= BloodMoon.crit_damage_scale(sim.mutators)
	return maxf(multiplier, 1.0)


static func roll_crit(sim: GameSimulation, player: PlayerState, weapon: WeaponData, amount: float, force: bool = false) -> Dictionary:
	var chance := crit_chance(sim, player, weapon)
	var crit := force or (chance > 0.0 and sim.rng.randf() < chance)
	if crit:
		amount *= crit_multiplier(sim, player, weapon)
	return {"damage": amount, "crit": crit, "headshot": crit}
