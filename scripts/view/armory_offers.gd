extends RefCounted
class_name ArmoryOffers

## Turns gun, defense, survivor, and ability data into a [ShopCard] spec.
## The face stays plain language. The stats array is the before → after
## tooltip, read from the same formulas the simulation uses.
##
## A later gun can lock a rank or offer a pair without a new widget:
## - [code]requires_rank[/code] (also [code]unlock_rank[/code] / [code]min_rank[/code])
##   and an optional [code]requires_id[/code] (also [code]requires_upgrade[/code])
## - [code]lock_reason[/code] when the sentence should not be "Unlocks after rank N"
## - [code]choice_group[/code] (also [code]path_choice[/code] / [code]exclusive_group[/code])
##   so two offers share a "Pick one" row

const _GUN_SUMMARY := {
	"starter_pistol": "A steady sidearm",
	"rifle": "Slow shots that punch through",
	"smg": "A close-range spray",
	"tesla": "Five heavy arcs, then a long recharge",
	"censer": "A priest's swinging censer that breathes holy fire",
	"pumpkin": "Lobs lit jack-o'-lanterns that burst on the hillside",
	"organ": "A shoulder-mounted church organ that fires booming sound waves",
	"shotgun": "A close blast of crypt buckshot",
	"revolver": "Silver rounds that bite spirits",
	"blunderbuss": "A salt blast that staggers a crowd",
	"crossbow": "Heavy stakes that pierce a line",
	"chandelier": "Lobs hot-wax candle orbs that puddle and slow the hill",
	"phonograph": "Fires spinning cursed vinyl that ricochets between the dead",
	"toaster": "Pops sticky toast-slugs that DING and burst on the hillside",
	"cuckoo": "Spits winding brass gears that bounce, then chimes a stagger on the hour",
	"vacuum": "Sucks a cone of the dead inward, then spits them back down the hill",
}
const _UPGRADE_SUMMARY := {
	"pistol_damage": "Pistol hits harder",
	"pistol_fire_rate": "Pistol shoots faster",
	"pistol_magazine": "Pistol holds more rounds",
	"pistol_reload": "Pistol reloads faster",
	"pistol_accuracy": "Pistol aims tighter",
	"rifle_damage": "Rifle hits harder",
	"rifle_fire_rate": "Rifle shoots faster",
	"rifle_magazine": "Rifle holds another round",
	"rifle_reload": "Rifle reloads faster",
	"rifle_pierce": "Shots pierce one more enemy",
	"rifle_accuracy": "Rifle aims tighter",
	"smg_damage": "SMG hits harder",
	"smg_fire_rate": "SMG shoots faster",
	"smg_magazine": "SMG holds more rounds",
	"smg_reload": "SMG reloads faster",
	"smg_accuracy": "SMG aims tighter",
}
const _ABILITY_SUMMARY := {
	"flask": "Splash, Consecrate, and leave a holy puddle",
	"salt": "A barrier that snags banshees and feeds Lit bursts",
	"spectral": "Ghost rounds that pierce rind and grow on kills",
	"prayer": "A ward that knocks back, cleanses, and staggers",
}
const _ABILITY_TRACK := {
	"flask_brew": "The splash reaches farther",
	"prayer_vow": "The ward holds longer and hits back",
	"salt_ward": "The salt line lasts longer",
	"spectral_rite": "Ghost rounds last longer",
}
const _LEVEL_SUMMARY := {
	"damage": "Every shot hits harder",
	"fire_rate": "Every gun shoots faster",
	"crit_chance": "Crits and headshots land more often",
	"crit_damage": "Crits and headshots hit harder",
	"pierce": "Bullets pierce one more",
	"projectile_speed": "Steady Aim: faster bullets, tighter cone",
	"quick_hands": "Reloads finish faster",
	"follow_finger": "Marked targets take more from you",
	"first_impressions": "First hit on a fresh enemy hits harder",
	"hold_the_line": "Enemies on the house take more",
	"crossfire": "Allies' recent hits make yours harder",
	"can_opener": "Armor matters less",
	"overflow": "Ready abilities still bank some kills",
	"deaf_wail": "Banshee screams slow you less",
	"cold_ground": "Your hits chill the crowd",
	"chain_gang": "A stagger jumps to a neighbour",
	"study_bones": "Elites take more as you keep hitting",
	"final_rites": "Wounded elites take more",
	"handyman": "Boards and gate mend after the wave",
	"shared_prayers": "Your cast charges the others",
	"pickpocket": "Elites you hurt drop more coins",
	"coin_shot": "Earned coins briefly raise damage",
	"move_speed": "You cross the deck faster",
	"repair": "The house heals a little",
	"max_hp": "The house can take more",
	"xp_gain": "Kills level you faster",
	"reload_speed": "Reloads finish sooner",
	"spread": "The cone tightens",
	"magazine": "The magazine holds more",
	"rifle_line": "Rifle rounds pierce further",
	"smg_focus": "The SMG groups tighter",
}


static func choice_group(data: Resource) -> String:
	if data == null:
		return ""
	for key in ["choice_group", "path_choice", "exclusive_group"]:
		var value = data.get(key)
		if value is String and value != "":
			return value
	return ""


static func lock_reason(data: Resource, ranks: Dictionary, preview: Dictionary) -> String:
	if data == null:
		return ""
	var id := str(data.get("id"))
	if preview.has(id) and str(preview[id]) != "":
		return str(preview[id])
	var need := 0
	for key in ["requires_rank", "unlock_rank", "min_rank"]:
		var value = data.get(key)
		if value != null and int(value) > 0:
			need = int(value)
			break
	if need <= 0:
		var written = data.get("lock_reason")
		if written is String and written != "":
			return written
		return ""
	var gate := ""
	for key in ["requires_id", "requires_upgrade", "requires"]:
		var value = data.get(key)
		if value is String and value != "":
			gate = value
			break
	var have := int(ranks.get(gate if gate != "" else id, 0))
	if have >= need:
		return ""
	var custom = data.get("lock_reason")
	if custom is String and custom != "":
		return custom
	return "Unlocks after rank %d" % need


static func weapon_upgrade(sim: GameSimulation, player: PlayerState, data: WeaponUpgradeData, preview: Dictionary) -> Dictionary:
	var have := int(player.gun_ranks.get(data.id, 0)) if player != null else 0
	var max_stacks := data.max_stacks
	var cost := Economy.upgrade_price(data, have)
	var coins := player.coins if player != null else 0
	var reason := lock_reason(data, player.gun_ranks if player != null else {}, preview)
	var state := "buy"
	var action := "Buy %d" % cost
	var price := ""
	if reason != "":
		state = "locked"
		action = reason
	elif have >= max_stacks:
		state = "owned"
		action = "Maxed"
	elif coins < cost:
		state = "broke"
		action = "Not enough coins"
		price = str(cost)
	var lines := _upgrade_lines(sim, player, data, have)
	if state == "buy" or state == "broke":
		lines.append("Price %d" % cost)
	return {
		"title": data.display_name,
		"summary": _summary(_UPGRADE_SUMMARY, data.id, data.effect_text),
		"rank": have,
		"max_rank": max_stacks,
		"state": state,
		"action": action,
		"price": price,
		"capstone": _capstone(have, max_stacks, state),
		"stats": lines,
		"heading": data.display_name,
		"accent": Color("C47A32"),
		"min_size": Vector2(330, 148),
	}


static func gun(sim: GameSimulation, player: PlayerState, data: WeaponData) -> Dictionary:
	var owned := player != null and player.owned_weapons.has(data.id)
	var equipped := player != null and player.weapon_id == data.id
	var coins := player.coins if player != null else 0
	var state := "buy"
	var action := "Buy %d" % data.shop_price
	var price := ""
	if equipped:
		state = "owned"
		action = "In hand"
	elif owned:
		action = "Equip"
	elif data.shop_price <= 0:
		state = "owned"
		action = "Starter"
	elif coins < data.shop_price:
		state = "broke"
		action = "Not enough coins"
		price = str(data.shop_price)
	var lines := _gun_lines(sim, player, data)
	lines.append(_gun_tier(data))
	if sim != null and not owned:
		var trained := RunRules.field_training_ranks(sim.reached_wave())
		if trained > 0:
			lines.append("Field Training includes rank %d" % trained if trained == 1 else "Field Training includes ranks 1–%d" % trained)
	if state == "buy" and data.shop_price > 0:
		lines.append("Price %d" % data.shop_price)
	elif state == "broke":
		lines.append("Price %d" % data.shop_price)
	return {
		"title": data.display_name,
		"summary": _summary(_GUN_SUMMARY, data.id, data.display_name),
		"rank": 0,
		"max_rank": 0,
		"state": state,
		"action": action,
		"price": price,
		"capstone": false,
		"stats": lines,
		"heading": data.display_name,
		"accent": _gun_accent(data.id),
		"icon": data.id,
		"min_size": Vector2(450, 132),
	}


static func defense(sim: GameSimulation, player: PlayerState, data: DefenseData) -> Dictionary:
	var owned := sim.defense_owned(data.id)
	var coins := player.coins if player != null else 0
	var state := "buy"
	var action := "Buy %d" % data.price
	var price := ""
	if owned:
		state = "owned"
		action = "Maxed"
	elif coins < data.price:
		state = "broke"
		action = "Not enough coins"
		price = str(data.price)
	var summary := "Planks take hits before the house" if data.id == "boards" else "The horde stops at the steps"
	if data.id != "boards" and data.id != "gate":
		summary = data.blurb
	return {
		"title": data.display_name,
		"summary": summary,
		"rank": 1 if owned else 0,
		"max_rank": 1,
		"state": state,
		"action": action,
		"price": price,
		"capstone": false,
		"stats": _defense_lines(sim, data, owned),
		"heading": data.display_name,
		"accent": Color("8A5A32") if data.id == "boards" else Color("5C6A78"),
		"min_size": Vector2(440, 140),
	}


static func survivor(sim: GameSimulation, player: PlayerState) -> Dictionary:
	var owned := sim.survivor_count()
	var total := SurvivorLayout.slot_count()
	var cost := sim.survivor_price()
	var coins := player.coins if player != null else 0
	var state := "buy"
	var action := "Buy %d" % cost
	var price := ""
	if owned >= total:
		state = "owned"
		action = "Maxed"
	elif coins < cost:
		state = "broke"
		action = "Not enough coins"
		price = str(cost)
	var lines := _survivor_lines(sim, owned, total)
	if state != "owned":
		lines.append("Price %d" % cost)
	return {
		"title": "Survivor",
		"summary": "A neighbour fires from the window",
		"rank": owned,
		"max_rank": total,
		"state": state,
		"action": action,
		"price": price,
		"capstone": _capstone(owned, total, state),
		"stats": lines,
		"heading": "Survivor",
		"accent": Color("6E3A28"),
		"min_size": Vector2(440, 148),
	}


static func ability_equipped(sim: GameSimulation, player: PlayerState, data: AbilityData) -> Dictionary:
	return {
		"title": data.display_name,
		"summary": _summary(_ABILITY_SUMMARY, data.id, data.blurb),
		"rank": 0,
		"max_rank": 0,
		"state": "owned",
		"action": "In hand",
		"price": "",
		"capstone": false,
		"stats": _ability_now(sim, player, data.id),
		"heading": data.display_name,
		"accent": Color("C47A32"),
		"min_size": Vector2(800, 150),
	}


static func ability_upgrade(sim: GameSimulation, player: PlayerState, data: AbilityUpgradeData) -> Dictionary:
	var have := int(player.ability_ranks.get(data.id, 0)) if player != null else 0
	var cost := AbilityRules.price(data, have)
	var coins := player.coins if player != null else 0
	var state := "buy"
	var action := "Buy %d" % cost
	var price := ""
	if have >= data.max_stacks:
		state = "owned"
		action = "Maxed"
	elif coins < cost:
		state = "broke"
		action = "Not enough coins"
		price = str(cost)
	var lines := _ability_delta(sim, player, data, have)
	if state != "owned":
		lines.append("Price %d" % cost)
	return {
		"title": data.display_name,
		"summary": _summary(_ABILITY_TRACK, data.id, data.effect_text),
		"rank": have,
		"max_rank": data.max_stacks,
		"state": state,
		"action": action,
		"price": price,
		"capstone": _capstone(have, data.max_stacks, state),
		"stats": lines,
		"heading": data.display_name,
		"accent": Color("3E6B8A"),
		"min_size": Vector2(800, 150),
	}


static func ability_switch(sim: GameSimulation, player: PlayerState, data: AbilityData) -> Dictionary:
	var cost := AbilityRules.SWITCH_COST
	var coins := player.coins if player != null else 0
	var state := "buy"
	var action := "Switch %d" % cost
	var price := ""
	if coins < cost:
		state = "broke"
		action = "Not enough coins"
		price = str(cost)
	var have := 0
	var max_rank := 0
	var up := AbilityRules.upgrade_for(sim, data.id)
	if up != null and player != null:
		have = int(player.ability_ranks.get(up.id, 0))
		max_rank = up.max_stacks
	var lines := _ability_now(sim, player, data.id)
	lines.append("Price %d" % cost)
	return {
		"title": data.display_name,
		"summary": _summary(_ABILITY_SUMMARY, data.id, data.blurb),
		"rank": have,
		"max_rank": max_rank,
		"state": state,
		"action": action,
		"price": price,
		"capstone": false,
		"stats": lines,
		"heading": data.display_name,
		"accent": Color("5C4030"),
		"min_size": Vector2(740, 136),
	}


static func level_card(sim: GameSimulation, player: PlayerState, id: String) -> Dictionary:
	if id.begins_with("calling_") or id.begins_with("deepen_") or id == "fallback_coins":
		var title := id
		var summary := "Fallback: 10 coins"
		if id.begins_with("calling_"):
			title = Callings.title(id.substr(8))
			summary = str(Callings.BLURBS.get(id.substr(8), ""))
		elif id.begins_with("deepen_"):
			title = "Deepen %s" % Callings.title(id.substr(7))
			summary = str(Callings.DEEPEN.get(id.substr(7), ""))
		return {
			"title": title,
			"summary": summary,
			"rank": 0,
			"max_rank": 1,
			"state": "buy",
			"action": "Choose",
			"price": "",
			"capstone": false,
			"stats": PackedStringArray([summary]),
			"heading": title,
			"accent": Color("C47A32"),
			"glyph": "damage",
			"min_size": Vector2(360, 300),
			"title_size": 30,
			"summary_size": 22,
			"action_size": 22,
			"center": true,
		}
	var gun: WeaponUpgradeData = sim.weapon_upgrades.get(id)
	if gun != null:
		return _weapon_level_card(sim, player, gun)
	var data: UpgradeData = sim.upgrades.get(id)
	var have := int(player.stacks.get(id, 0)) if player != null else 0
	var max_stacks := data.max_stacks if data != null else 1
	var title := data.display_name if data != null else id
	var summary := _summary(_LEVEL_SUMMARY, id, data.effect_text if data != null else "")
	return {
		"title": title,
		"summary": summary,
		"rank": have,
		"max_rank": max_stacks,
		"state": "buy",
		"action": "Choose",
		"price": "",
		"capstone": data != null and _capstone(have, max_stacks, "buy"),
		"stats": _level_lines(sim, player, data, have),
		"heading": title,
		"accent": Color("C47A32"),
		"glyph": data.icon if data != null else id,
		"min_size": Vector2(360, 300),
		"title_size": 30,
		"summary_size": 22,
		"action_size": 22,
		"center": true,
	}


static func _weapon_level_card(sim: GameSimulation, player: PlayerState, data: WeaponUpgradeData) -> Dictionary:
	var weapon: WeaponData = sim.weapons.get(data.weapon_id)
	var weapon_name := weapon.display_name if weapon != null else data.weapon_id
	var path_name := data.path_name if data.path_name != "" else "Path"
	var rank := data.path_rank if data.path_rank > 0 else 1
	var owned := maxi(rank - 1, 0)
	var side_b := "_b" in data.id
	var title := data.display_name
	var summary := "%s · %s · Rank %d" % [weapon_name, path_name, rank]
	if data.keystone:
		summary += " · Keystone"
	if data.is_masterwork:
		summary = "%s · %s · Masterwork" % [weapon_name, path_name]
	if data.effect_text != "":
		summary += "\n" + data.effect_text
	return {
		"title": title,
		"summary": summary,
		"rank": owned,
		"max_rank": 5,
		"state": "buy",
		"action": "Choose",
		"price": "",
		"capstone": data.keystone or data.is_masterwork,
		"stats": PackedStringArray([summary]),
		"heading": "%s · %s" % [weapon_name, path_name],
		"accent": Color("2F4C6E") if side_b else Color("8C2F39"),
		"glyph": data.weapon_id,
		"min_size": Vector2(360, 300),
		"title_size": 28,
		"summary_size": 20,
		"action_size": 22,
		"center": true,
	}


static func _upgrade_lines(sim: GameSimulation, player: PlayerState, data: WeaponUpgradeData, have: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var weapon: WeaponData = sim.weapons.get(data.weapon_id)
	if weapon == null:
		lines.append(data.effect_text)
		return lines
	var buying := have < data.max_stacks
	var char_damage := _char_sum(sim, player, UpgradeData.Stat.DAMAGE)
	var char_rate := _char_sum(sim, player, UpgradeData.Stat.FIRE_RATE)
	var char_mag := _char_sum(sim, player, UpgradeData.Stat.MAGAZINE)
	var char_reload := _char_sum(sim, player, UpgradeData.Stat.RELOAD_SPEED)
	var char_pierce := _char_sum(sim, player, UpgradeData.Stat.PIERCE)
	var char_spread := _char_sum(sim, player, UpgradeData.Stat.SPREAD)
	var gun_damage := Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
	var gun_rate := Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.FIRE_RATE, sim.weapon_upgrades)
	var gun_mag := Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.MAGAZINE, sim.weapon_upgrades)
	var gun_reload := Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.RELOAD, sim.weapon_upgrades)
	var gun_pierce := Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.PIERCE, sim.weapon_upgrades)
	match data.effect:
		WeaponUpgradeData.Effect.DAMAGE:
			_push_pair(lines, "Damage", weapon.damage * Gunfire.damage_factor(char_damage, gun_damage), weapon.damage * Gunfire.damage_factor(char_damage, gun_damage + (data.amount if buying else 0.0)), "", 1, true, buying)
		WeaponUpgradeData.Effect.FIRE_RATE:
			var before_mult := 1.0 + char_rate + gun_rate
			var after_mult := before_mult + (data.amount if buying else 0.0)
			_push_pair(lines, "Fire rate", Gunfire.aimed_rate(weapon, before_mult, 0.0), Gunfire.aimed_rate(weapon, after_mult, 0.0), "/s", 2, false, buying)
			var far_before := Gunfire.aimed_rate(weapon, before_mult, 1.0)
			var far_after := Gunfire.aimed_rate(weapon, after_mult, 1.0)
			if absf(far_before - Gunfire.aimed_rate(weapon, before_mult, 0.0)) > 0.01:
				_push_pair(lines, "Far rate", far_before, far_after, "/s", 2, false, buying)
		WeaponUpgradeData.Effect.MAGAZINE:
			_push_pair(lines, "Magazine", float(Gunfire.magazine_size(weapon, char_mag, gun_mag)), float(Gunfire.magazine_size(weapon, char_mag, gun_mag + (data.amount if buying else 0.0))), "", 0, false, buying)
		WeaponUpgradeData.Effect.RELOAD:
			_push_pair(lines, "Reload", Gunfire.reload_seconds(weapon, char_reload, gun_reload), Gunfire.reload_seconds(weapon, char_reload, gun_reload + (data.amount if buying else 0.0)), "s", 2, false, buying)
		WeaponUpgradeData.Effect.PIERCE:
			_push_pair(lines, "Pierce", float(Gunfire.pierce_count(weapon, char_pierce, gun_pierce)), float(Gunfire.pierce_count(weapon, char_pierce, gun_pierce + (data.amount if buying else 0.0))), "", 0, false, buying)
		WeaponUpgradeData.Effect.SPREAD, WeaponUpgradeData.Effect.ACCURACY:
			var totals := Gunfire.accuracy_totals(player, weapon.id, sim.weapon_upgrades)
			var tighten := float(totals["tighten"])
			var bloom_cut := float(totals["bloom_cut"])
			var cap_cut := float(totals["cap_cut"])
			var recover := float(totals["recover"])
			var add_tighten := 0.0
			var add_bloom := 0.0
			var add_cap := 0.0
			var add_recover := 0.0
			if buying and data.effect == WeaponUpgradeData.Effect.ACCURACY:
				add_tighten = data.amount
				add_bloom = data.bloom_amount
				add_cap = data.bloom_cap_amount
				add_recover = data.recovery_amount
			elif buying and data.effect == WeaponUpgradeData.Effect.SPREAD:
				add_tighten = -data.amount
			_push_pair(lines, "Close cone", Gunfire.cone_degrees(weapon, char_spread, tighten, 0.0, 0.0), Gunfire.cone_degrees(weapon, char_spread, tighten + add_tighten, 0.0, 0.0), _deg(), 2, false, buying)
			_push_pair(lines, "Far cone", Gunfire.cone_degrees(weapon, char_spread, tighten, 0.0, 1.0), Gunfire.cone_degrees(weapon, char_spread, tighten + add_tighten, 0.0, 1.0), _deg(), 2, false, buying)
			_push_pair(lines, "Bloom", Gunfire.bloom_kick(weapon, bloom_cut), Gunfire.bloom_kick(weapon, bloom_cut + add_bloom), _deg(), 2, false, buying)
			_push_pair(lines, "Bloom cap", Gunfire.bloom_cap(weapon, cap_cut), Gunfire.bloom_cap(weapon, cap_cut + add_cap), _deg(), 2, false, buying)
			_push_pair(lines, "Recovery", Gunfire.bloom_recover(weapon, recover), Gunfire.bloom_recover(weapon, recover + add_recover), _deg() + "/s", 2, false, buying)
		_:
			lines.append(data.effect_text)
	return lines


static func _horde_lines(sim: GameSimulation, player: PlayerState, data: WeaponData) -> PackedStringArray:
	var lines := PackedStringArray()
	var owned := player != null and player.owned_weapons.has(data.id)
	var subject := player if owned else null
	var char_damage := _char_sum(sim, player, UpgradeData.Stat.DAMAGE) if owned else 0.0
	var char_rate := _char_sum(sim, player, UpgradeData.Stat.FIRE_RATE) if owned else 0.0
	var char_mag := _char_sum(sim, player, UpgradeData.Stat.MAGAZINE) if owned else 0.0
	var char_reload := _char_sum(sim, player, UpgradeData.Stat.RELOAD_SPEED) if owned else 0.0
	var gun_damage := Gunfire.rank_sum(subject, data.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
	var gun_rate := Gunfire.rank_sum(subject, data.id, WeaponUpgradeData.Effect.FIRE_RATE, sim.weapon_upgrades)
	var gun_mag := Gunfire.rank_sum(subject, data.id, WeaponUpgradeData.Effect.MAGAZINE, sim.weapon_upgrades)
	var gun_reload := Gunfire.rank_sum(subject, data.id, WeaponUpgradeData.Effect.RELOAD, sim.weapon_upgrades)
	var damage := data.damage * Gunfire.damage_factor(char_damage, gun_damage)
	var rate := Gunfire.aimed_rate(data, 1.0 + char_rate + gun_rate, 0.0)
	var mag := Gunfire.magazine_size(data, char_mag, gun_mag)
	var reload := Gunfire.reload_seconds(data, char_reload, gun_reload)
	if data.id == "censer":
		lines.append(_now("Flame", damage, " per tick", 0, true))
		lines.append(_now("Ticks", rate, "/s", 1, false))
		lines.append("Fuel %d" % mag)
		lines.append(_now("Refuel", reload, "s", 1, false))
		lines.append("Stream ±%.0f°" % data.spread_degrees)
		var reach := data.max_range
		if HordeGuns.has_behavior(sim, subject, data.id, "long_chain"):
			reach += HordeGuns.CHAIN_BONUS
		lines.append("Reach %.0f px down the hill" % reach)
		if HordeGuns.has_behavior(sim, subject, data.id, "holy_fire"):
			lines.append("Burn %.0f/s for %.0fs" % [HordeGuns.HOLY_DPS, HordeGuns.HOLY_TIME])
		else:
			lines.append("Burn %.0f/s for %.0fs" % [HordeGuns.BURN_DPS, HordeGuns.BURN_TIME])
		return lines
	if data.id == "pumpkin":
		lines.append(_now("Splash", damage, "", 0, true))
		lines.append(_now("Shots", rate, "/s", 2, false))
		lines.append("Pumpkins %d" % mag)
		if HordeGuns.has_behavior(sim, subject, data.id, "pumpkin_rack"):
			reload *= 0.9
		lines.append(_now("Reload", reload, "s", 1, false))
		var radius := HordeGuns.SPLASH_RADIUS
		if HordeGuns.has_behavior(sim, subject, data.id, "wider_burst"):
			radius += HordeGuns.BURST_BONUS
		lines.append("Radius %.0f px" % radius)
		lines.append("Lands where it is aimed")
		return lines
	lines.append(_now("Wave", damage, "", 0, true))
	lines.append(_now("Notes", rate, "/s", 2, false))
	lines.append("Notes held %d" % mag)
	if HordeGuns.has_behavior(sim, subject, data.id, "bellows"):
		reload *= 0.9
	lines.append(_now("Reload", reload, "s", 1, false))
	lines.append("Wave ±%.0f°" % HordeGuns.ORGAN_CONE)
	if HordeGuns.has_behavior(sim, subject, data.id, "grand_finale"):
		lines.append("Grand Finale ×%.1f, +%.0f push" % [HordeGuns.FINALE_MULT, HordeGuns.FINALE_PUSH])
	var push := HordeGuns.ORGAN_PUSH
	if HordeGuns.has_behavior(sim, subject, data.id, "deep_bass"):
		push += HordeGuns.BASS_PUSH
	lines.append("Push %.0f px down the hill" % push)
	return lines


static func _gun_lines(sim: GameSimulation, player: PlayerState, data: WeaponData) -> PackedStringArray:
	if data.id == "censer" or data.id == "pumpkin" or data.id == "organ":
		return _horde_lines(sim, player, data)
	var lines := PackedStringArray()
	var owned := player != null and player.owned_weapons.has(data.id)
	var subject := player if owned else null
	var char_damage := _char_sum(sim, player, UpgradeData.Stat.DAMAGE) if owned else 0.0
	var char_rate := _char_sum(sim, player, UpgradeData.Stat.FIRE_RATE) if owned else 0.0
	var char_mag := _char_sum(sim, player, UpgradeData.Stat.MAGAZINE) if owned else 0.0
	var char_reload := _char_sum(sim, player, UpgradeData.Stat.RELOAD_SPEED) if owned else 0.0
	var char_pierce := _char_sum(sim, player, UpgradeData.Stat.PIERCE) if owned else 0.0
	var char_spread := _char_sum(sim, player, UpgradeData.Stat.SPREAD) if owned else 0.0
	var gun_damage := Gunfire.rank_sum(subject, data.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
	var gun_rate := Gunfire.rank_sum(subject, data.id, WeaponUpgradeData.Effect.FIRE_RATE, sim.weapon_upgrades)
	var gun_mag := Gunfire.rank_sum(subject, data.id, WeaponUpgradeData.Effect.MAGAZINE, sim.weapon_upgrades)
	var gun_reload := Gunfire.rank_sum(subject, data.id, WeaponUpgradeData.Effect.RELOAD, sim.weapon_upgrades)
	var gun_pierce := Gunfire.rank_sum(subject, data.id, WeaponUpgradeData.Effect.PIERCE, sim.weapon_upgrades)
	var rate_mult := 1.0 + char_rate + gun_rate
	var close := Gunfire.aimed_rate(data, rate_mult, 0.0)
	var far := Gunfire.aimed_rate(data, rate_mult, 1.0)
	lines.append(_now("Damage", data.damage * Gunfire.damage_factor(char_damage, gun_damage), "", 1, true))
	lines.append(_now("Fire rate", close, "/s", 2, false))
	if absf(far - close) > 0.01:
		lines.append(_now("Far rate", far, "/s", 2, false))
	lines.append(_now("Magazine", float(Gunfire.magazine_size(data, char_mag, gun_mag)), "", 0, false))
	lines.append(_now("Reload", Gunfire.reload_seconds(data, char_reload, gun_reload), "s", 2, false))
	lines.append(_now("Pierce", float(Gunfire.pierce_count(data, char_pierce, gun_pierce)), "", 0, false))
	var totals := Gunfire.accuracy_totals(subject, data.id, sim.weapon_upgrades)
	var tighten := float(totals["tighten"])
	var close_cone := Gunfire.cone_degrees(data, char_spread, tighten, 0.0, 0.0)
	var far_cone := Gunfire.cone_degrees(data, char_spread, tighten, 0.0, 1.0)
	if data.id == "smg":
		# The card font has no arrow glyph. The same " → " token the other
		# rows use is drawn as an arrow, so this reads "2° near → 12° far".
		lines.append("Spread %s%s near → %s%s far" % [_fmt(close_cone, 2, false), _deg(), _fmt(far_cone, 2, false), _deg()])
	else:
		lines.append("Close cone %s%s%s" % [_pm(), _fmt(close_cone, 2, false), _deg()])
		lines.append("Far cone %s%s%s" % [_pm(), _fmt(far_cone, 2, false), _deg()])
	if data.id == "shotgun":
		lines.append("Pellets 7")
		lines.append("Any range. Spread opens and pellet damage falls off down the hill")
	elif data.id == "revolver":
		lines.append("Spirit bonus +25%")
	elif data.id == "blunderbuss":
		lines.append("Cone blast, stagger 0.3s")
		lines.append("Any range. Full salt on the steps; weaker and less steady far down the hill")
	elif data.id == "crossbow":
		lines.append("Stake flies straight")
	return lines


static func _defense_lines(sim: GameSimulation, data: DefenseData, owned: bool) -> PackedStringArray:
	var lines := PackedStringArray()
	if owned:
		lines.append("Health %d / %d" % [int(round(sim.defense_hp(data.id))), int(round(data.max_hp))])
		var half := sim.repair_price(data.id, false)
		var full := sim.repair_price(data.id, true)
		lines.append("Half repair %d" % half)
		lines.append("Full repair %d" % full)
	else:
		lines.append("Health %d" % int(round(data.max_hp)))
		lines.append("Price %d" % data.price)
		lines.append("Repair %.2f coins per HP" % data.repair_per_hp)
	return lines


static func _survivor_lines(sim: GameSimulation, owned: int, total: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var weapon: WeaponData = sim.weapons.get(sim.config.starting_weapon_id)
	if weapon == null:
		lines.append("Windows %d / %d" % [owned, total])
		return lines
	var close := weapon.shots_per_second
	var far := Gunfire.far_shots_per_second(weapon)
	lines.append(_now("Damage", weapon.damage, "", 0, false))
	lines.append(_now("Fire rate", close, "/s", 2, false))
	if absf(far - close) > 0.01:
		lines.append(_now("Far rate", far, "/s", 2, false))
	lines.append("Magazine %d" % weapon.magazine_size)
	lines.append(_now("Reload", weapon.reload_seconds, "s", 2, false))
	lines.append("Windows %d / %d" % [owned, total])
	lines.append("Starter pistol only")
	return lines


static func _ability_now(sim: GameSimulation, player: PlayerState, ability_id: String) -> PackedStringArray:
	var stats := _stats_as(sim, player, ability_id)
	return _ability_rows(ability_id, stats, {}, false)


static func _ability_delta(sim: GameSimulation, player: PlayerState, data: AbilityUpgradeData, have: int) -> PackedStringArray:
	if player == null or have >= data.max_stacks:
		return _ability_now(sim, player, data.ability_id)
	var before := _stats_at(sim, player, data.id, have)
	var after := _stats_at(sim, player, data.id, have + 1)
	return _ability_rows(data.ability_id, before, after, true)


static func _ability_rows(ability_id: String, before: Dictionary, after: Dictionary, paired: bool) -> PackedStringArray:
	var lines := PackedStringArray()
	var keys: Array[String] = []
	match ability_id:
		"flask":
			keys = ["cost", "damage", "radius", "slow", "duration"]
		"salt":
			keys = ["cost", "duration", "width", "dps"]
		"spectral":
			keys = ["cost", "duration", "mult", "pierce"]
		"prayer":
			keys = ["cost", "shield", "duration", "slow", "stun", "repair"]
		_:
			keys = ["cost", "damage", "radius", "duration"]
	for key in keys:
		if not before.has(key):
			continue
		var label := _ability_label(key)
		var suffix := _ability_suffix(key)
		var decimals := _ability_decimals(key)
		var b := float(before[key])
		if key == "slow" or key == "shield":
			b *= 100.0
		if not paired or not after.has(key):
			lines.append(_now(label, b, suffix, decimals, key == "slow" or key == "shield" or key == "damage" or key == "radius" or key == "width" or key == "knock" or key == "repair"))
			continue
		var a := float(after[key])
		if key == "slow" or key == "shield":
			a *= 100.0
		_push_pair(lines, label, b, a, suffix, decimals, key != "duration" and key != "stun" and key != "mult", true)
	return lines


static func _ability_label(key: String) -> String:
	match key:
		"cost":
			return "Charge"
		"damage":
			return "Damage"
		"radius":
			return "Radius"
		"slow":
			return "Slow"
		"duration":
			return "Duration"
		"width":
			return "Width"
		"dps":
			return "Damage"
		"mult":
			return "Damage"
		"pierce":
			return "Pierce"
		"stun":
			return "Stun"
		"knock":
			return "Knockback"
		"shield":
			return "Shield"
		"repair":
			return "Repair"
		_:
			return key


static func _ability_suffix(key: String) -> String:
	match key:
		"cost":
			return " kills"
		"slow", "shield":
			return "%"
		"duration", "stun":
			return "s"
		"dps":
			return "/s"
		"mult":
			return "x"
		_:
			return ""


static func _ability_decimals(key: String) -> int:
	match key:
		"duration", "stun", "mult":
			return 2
		"slow", "shield", "dps", "repair":
			return 0
		_:
			return 0


static func _level_lines(sim: GameSimulation, player: PlayerState, data: UpgradeData, have: int) -> PackedStringArray:
	var lines := PackedStringArray()
	if data == null or player == null:
		return lines
	var weapon: WeaponData = sim.weapons.get(player.weapon_id)
	if data.requires_weapon != "":
		weapon = sim.weapons.get(data.requires_weapon)
	var buying := have < data.max_stacks
	var amount := data.amount if buying else 0.0
	match data.stat:
		UpgradeData.Stat.DAMAGE:
			if weapon != null:
				var before := _char_sum(sim, player, data.stat)
				var gun := Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.DAMAGE, sim.weapon_upgrades)
				_push_pair(lines, "Damage", weapon.damage * Gunfire.damage_factor(before, gun), weapon.damage * Gunfire.damage_factor(before + amount, gun), "", 1, true, buying)
		UpgradeData.Stat.FIRE_RATE:
			if weapon != null:
				var before := 1.0 + _char_sum(sim, player, data.stat) + Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.FIRE_RATE, sim.weapon_upgrades)
				var after := before + amount
				_push_pair(lines, "Fire rate", Gunfire.aimed_rate(weapon, before, 0.0), Gunfire.aimed_rate(weapon, after, 0.0), "/s", 2, false, buying)
				var far_b := Gunfire.aimed_rate(weapon, before, 1.0)
				if absf(far_b - Gunfire.aimed_rate(weapon, before, 0.0)) > 0.01:
					_push_pair(lines, "Far rate", far_b, Gunfire.aimed_rate(weapon, after, 1.0), "/s", 2, false, buying)
		UpgradeData.Stat.CRIT_CHANCE:
			var before := _char_sum(sim, player, data.stat)
			_push_pair(lines, "Crit chance", before * 100.0, (before + amount) * 100.0, "%", 0, false, buying)
		UpgradeData.Stat.CRIT_DAMAGE:
			var base := sim.progression.base_crit_multiplier if sim.progression != null else 1.5
			var before := base + _char_sum(sim, player, data.stat)
			_push_pair(lines, "Crit damage", before, before + amount, "x", 2, false, buying)
		UpgradeData.Stat.PIERCE:
			if weapon != null:
				var before := _char_sum(sim, player, data.stat)
				var gun := Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.PIERCE, sim.weapon_upgrades)
				_push_pair(lines, "Pierce", float(Gunfire.pierce_count(weapon, before, gun)), float(Gunfire.pierce_count(weapon, before + amount, gun)), "", 0, false, buying)
		UpgradeData.Stat.PROJECTILE_SPEED:
			if weapon != null:
				var before := _char_sum(sim, player, data.stat)
				_push_pair(lines, "Bullet speed", weapon.projectile_speed * (1.0 + before), weapon.projectile_speed * (1.0 + before + amount), "", 0, false, buying)
		UpgradeData.Stat.MOVE_SPEED:
			var before := _char_sum(sim, player, data.stat)
			var speed := sim.config.player_move_speed
			_push_pair(lines, "Move speed", speed * (1.0 + before), speed * (1.0 + before + amount), "", 0, false, buying)
		UpgradeData.Stat.RELOAD_SPEED:
			if weapon != null:
				var before := _char_sum(sim, player, data.stat)
				var gun := Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.RELOAD, sim.weapon_upgrades)
				_push_pair(lines, "Reload", Gunfire.reload_seconds(weapon, before, gun), Gunfire.reload_seconds(weapon, before + amount, gun), "s", 2, false, buying)
		UpgradeData.Stat.MAGAZINE:
			if weapon != null:
				var before := _char_sum(sim, player, data.stat)
				var gun := Gunfire.rank_sum(player, weapon.id, WeaponUpgradeData.Effect.MAGAZINE, sim.weapon_upgrades)
				_push_pair(lines, "Magazine", float(Gunfire.magazine_size(weapon, before, gun)), float(Gunfire.magazine_size(weapon, before + amount, gun)), "", 0, false, buying)
		UpgradeData.Stat.SPREAD:
			if weapon != null:
				var before := _char_sum(sim, player, data.stat)
				var totals := Gunfire.accuracy_totals(player, weapon.id, sim.weapon_upgrades)
				var tighten := float(totals["tighten"])
				_push_pair(lines, "Close cone", Gunfire.cone_degrees(weapon, before, tighten, 0.0, 0.0), Gunfire.cone_degrees(weapon, before + amount, tighten, 0.0, 0.0), _deg(), 2, false, buying)
				_push_pair(lines, "Far cone", Gunfire.cone_degrees(weapon, before, tighten, 0.0, 1.0), Gunfire.cone_degrees(weapon, before + amount, tighten, 0.0, 1.0), _deg(), 2, false, buying)
		UpgradeData.Stat.MAX_HP:
			var before := sim.house_max()
			_push_pair(lines, "House max", before, before + amount, "", 0, false, buying)
		UpgradeData.Stat.REPAIR:
			var healed := minf(sim.house_hp + data.amount, sim.house_max())
			_push_pair(lines, "House HP", sim.house_hp, healed, "", 0, false, true)
		UpgradeData.Stat.XP_GAIN:
			var before := _char_sum(sim, player, data.stat)
			_push_pair(lines, "XP from kills", (1.0 + before) * 100.0, (1.0 + before + amount) * 100.0, "%", 0, false, buying)
		_:
			lines.append(data.effect_text)
	if lines.is_empty():
		lines.append(data.effect_text)
	return lines


static func _stats_as(sim: GameSimulation, player: PlayerState, ability_id: String) -> Dictionary:
	if player == null:
		return {}
	var saved := player.ability_id
	player.ability_id = ability_id
	var stats := AbilityRules.stats_for(sim, player)
	player.ability_id = saved
	return stats


static func _stats_at(sim: GameSimulation, player: PlayerState, upgrade_id: String, stacks: int) -> Dictionary:
	var saved = player.ability_ranks.get(upgrade_id, null)
	if stacks <= 0:
		player.ability_ranks.erase(upgrade_id)
	else:
		player.ability_ranks[upgrade_id] = stacks
	var stats := AbilityRules.stats_for(sim, player)
	if saved == null:
		player.ability_ranks.erase(upgrade_id)
	else:
		player.ability_ranks[upgrade_id] = saved
	return stats


static func _char_sum(sim: GameSimulation, player: PlayerState, stat: UpgradeData.Stat) -> float:
	var total := 0.0
	if player == null:
		return 0.0
	for id in player.stacks.keys():
		var data: UpgradeData = sim.upgrades.get(str(id))
		if data == null or data.stat != stat:
			continue
		if data.requires_weapon != "" and data.requires_weapon != player.weapon_id:
			continue
		total += data.amount * float(player.stacks[id])
	return total


static func _push_pair(lines: PackedStringArray, label: String, before: float, after: float, suffix: String, decimals: int, trim: bool, paired: bool) -> void:
	if not paired:
		lines.append(_now(label, before, suffix, decimals, trim))
		return
	var left := _fmt(before, decimals, trim)
	var right := _fmt(after, decimals, trim)
	if left == right:
		lines.append(_now(label, before, suffix, decimals, trim))
		return
	lines.append("%s %s%s%s%s%s" % [label, left, suffix, _arrow(), right, suffix])


static func _now(label: String, value: float, suffix: String, decimals: int, trim: bool) -> String:
	return "%s %s%s" % [label, _fmt(value, decimals, trim), suffix]


static func _fmt(value: float, decimals: int, trim: bool) -> String:
	if decimals <= 0:
		return str(int(round(value)))
	var text := ("%." + str(decimals) + "f") % value
	if not trim or not text.contains("."):
		return text
	while text.ends_with("0"):
		text = text.substr(0, text.length() - 1)
	if text.ends_with("."):
		text = text.substr(0, text.length() - 1)
	return text


static func _capstone(have: int, max_stacks: int, state: String) -> bool:
	# The last step of a one-rank track is just the upgrade. Capstone is the
	# final rank of a track with room to climb.
	return max_stacks >= 3 and state != "owned" and state != "locked" and have + 1 == max_stacks


static func _summary(table: Dictionary, id: String, fallback: String) -> String:
	if table.has(id):
		return str(table[id])
	var line := fallback.replace("\n", " ")
	var dot := line.find(". ")
	if dot > 0:
		line = line.substr(0, dot)
	return line


static func _gun_tier(data: WeaponData) -> String:
	if data == null:
		return ""
	if data.shop_price >= 90:
		return "Tier III · whole-hill weapon"
	if data.shop_price >= 60:
		return "Tier II · specialist"
	if data.shop_price > 0:
		return "Tier I · first real gun"
	return "Starter sidearm"


static func _gun_accent(weapon_id: String) -> Color:
	match weapon_id:
		"rifle":
			return Color("8C3A2A")
		"smg":
			return Color("2E5A86")
		"tesla":
			return Color("1F8A4C")
		"censer":
			return Color("C4922A")
		"pumpkin":
			return Color("E06A14")
		"organ":
			return Color("6E3A8C")
		"shotgun":
			return Color("6B3A22")
		"revolver":
			return Color("8A8F98")
		"blunderbuss":
			return Color("C4B49A")
		"crossbow":
			return Color("5C4030")
		_:
			return Color("C47A32")


static func _arrow() -> String:
	# The game font has no arrow glyph. The card draws one in its place.
	return " → "


static func _deg() -> String:
	if ThemeDB.fallback_font.has_char(0x00B0):
		return "°"
	return " deg"


static func _pm() -> String:
	if ThemeDB.fallback_font.has_char(0x00B1):
		return "±"
	return "+/-"
