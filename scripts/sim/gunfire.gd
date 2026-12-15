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


static func spread_radians(weapon: WeaponData, character_degrees: float, upgrade_degrees: float) -> float:
	var degrees := weapon.spread_degrees + character_degrees + upgrade_degrees
	return maxf(degrees, 0.0) * PI / 180.0


static func magazine_size(weapon: WeaponData, character_bonus: float, upgrade_bonus: float) -> int:
	if weapon == null or weapon.magazine_size <= 0:
		return 0
	return maxi(weapon.magazine_size + int(round(character_bonus + upgrade_bonus)), 1)


static func reload_seconds(weapon: WeaponData, character_bonus: float, upgrade_bonus: float) -> float:
	var faster := clampf(character_bonus, 0.0, 0.65)
	var extra := clampf(upgrade_bonus, 0.0, 0.5)
	return weapon.reload_seconds * (1.0 - faster) * (1.0 - extra)
