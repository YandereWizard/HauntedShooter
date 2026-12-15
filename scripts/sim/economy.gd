extends RefCounted
class_name Economy

## Coins and shop prices. The killing bullet's defender is paid the whole
## drop. Wallets are not split: each player spends only what they earned.

## Waves 1–8 pay the authored drop. Every eight waves after that adds one
## coin, so a heavy stays worth more than a walker without a late-wave flood.
static func coins_for(data: EnemyData, wave_index: int) -> int:
	if data == null:
		return 0
	var base := maxi(data.coin_reward, 0)
	if base <= 0:
		return 0
	return base + maxi(wave_index, 0) / 8


static func upgrade_price(data: WeaponUpgradeData, have: int) -> int:
	if data == null:
		return 0
	return stack_price(data.price, have)


static func stack_price(base: int, have: int) -> int:
	return maxi(base, 0) * (maxi(have, 0) + 1)


static func repair_cost(missing_hp: float, per_hp: float) -> int:
	if missing_hp <= 0.5 or per_hp <= 0.0:
		return 0
	return maxi(int(ceil(missing_hp * per_hp)), 1)
