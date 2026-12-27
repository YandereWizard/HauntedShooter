extends RefCounted
class_name ComicPerkDraft

## Between-wave 3-card perk draft. Souls pay for escalating rerolls and for
## banishing one unwanted issue out of the rest of the run.

const Catalog := preload("res://scripts/comic_perks/comic_perk_catalog.gd")
const Stats := preload("res://scripts/comic_perks/comic_perk_stats.gd")

const STARTING_SOULS := 12
const REROLL_BASE := 3
const REROLL_STEP := 2
const BANISH_COST := 4
const SPREAD_SIZE := 3

var souls: int = STARTING_SOULS
var owned: Array[String] = []
var banished: Array[String] = []
var spread: Array[String] = []
var rerolls_this_draft: int = 0
var wave: int = 0
var open: bool = false
var last_error: String = ""
var rng := RandomNumberGenerator.new()


func begin_run(seed: int = 1, starting_souls: int = STARTING_SOULS) -> void:
	rng.seed = seed
	souls = maxi(starting_souls, 0)
	owned.clear()
	banished.clear()
	spread.clear()
	rerolls_this_draft = 0
	wave = 0
	open = false
	last_error = ""


func grant_souls(amount: int) -> void:
	souls = maxi(souls + amount, 0)


func reroll_cost() -> int:
	return REROLL_BASE + rerolls_this_draft * REROLL_STEP


func banish_cost() -> int:
	return BANISH_COST


func eligible_ids() -> Array[String]:
	var out: Array[String] = []
	for perk_id in Catalog.IDS:
		if owned.has(perk_id) or banished.has(perk_id):
			continue
		out.append(perk_id)
	return out


func open_between_wave(cleared_wave: int) -> Array[String]:
	wave = maxi(cleared_wave, 0)
	rerolls_this_draft = 0
	open = true
	last_error = ""
	return deal()


func deal() -> Array[String]:
	spread.clear()
	var pool := eligible_ids()
	while spread.size() < SPREAD_SIZE and not pool.is_empty():
		var picked := _weighted_pick(pool)
		if picked == "":
			break
		spread.append(picked)
		pool.erase(picked)
	return spread.duplicate()


func force_spread(ids: Array) -> Array[String]:
	spread.clear()
	for raw in ids:
		var perk_id := str(raw)
		if not Catalog.has_perk(perk_id):
			continue
		if owned.has(perk_id) or banished.has(perk_id):
			continue
		if spread.has(perk_id):
			continue
		spread.append(perk_id)
		if spread.size() >= SPREAD_SIZE:
			break
	open = true
	return spread.duplicate()


func can_pick(perk_id: String) -> bool:
	return open and spread.has(perk_id) and not owned.has(perk_id)


func pick(perk_id: String) -> bool:
	last_error = ""
	if not can_pick(perk_id):
		last_error = "That issue is not on the table."
		return false
	owned.append(perk_id)
	spread.clear()
	open = false
	return true


func can_reroll() -> bool:
	return open and souls >= reroll_cost() and eligible_ids().size() >= 1


func reroll() -> bool:
	last_error = ""
	if not open:
		last_error = "The draft is closed."
		return false
	var cost := reroll_cost()
	if souls < cost:
		last_error = "Need %d souls to reroll." % cost
		return false
	if eligible_ids().is_empty():
		last_error = "No issues left to deal."
		return false
	souls -= cost
	rerolls_this_draft += 1
	deal()
	return true


func can_banish(perk_id: String) -> bool:
	return open and spread.has(perk_id) and souls >= banish_cost() and not banished.has(perk_id)


func banish(perk_id: String) -> bool:
	last_error = ""
	if not open:
		last_error = "The draft is closed."
		return false
	if not spread.has(perk_id):
		last_error = "Banish a card from this spread."
		return false
	if banished.has(perk_id):
		last_error = "That issue is already banished."
		return false
	if souls < banish_cost():
		last_error = "Need %d souls to banish." % banish_cost()
		return false
	souls -= banish_cost()
	banished.append(perk_id)
	spread.erase(perk_id)
	_refill_slot()
	return true


func stats() -> Dictionary:
	return Stats.sheet_for(owned)


func synergies() -> Array[Dictionary]:
	return Stats.active_synergies(owned)


func snapshot() -> Dictionary:
	return {
		"souls": souls,
		"owned": owned.duplicate(),
		"banished": banished.duplicate(),
		"spread": spread.duplicate(),
		"rerolls_this_draft": rerolls_this_draft,
		"wave": wave,
		"open": open,
		"reroll_cost": reroll_cost(),
		"banish_cost": banish_cost(),
	}


func _refill_slot() -> void:
	var pool := eligible_ids()
	for perk_id in spread:
		pool.erase(perk_id)
	while spread.size() < SPREAD_SIZE and not pool.is_empty():
		var picked := _weighted_pick(pool)
		if picked == "":
			break
		spread.append(picked)
		pool.erase(picked)


func _weighted_pick(pool: Array[String]) -> String:
	var total := 0
	for perk_id in pool:
		total += Catalog.perk_weight(perk_id)
	if total <= 0 or pool.is_empty():
		return ""
	var roll := rng.randi_range(1, total)
	var cursor := 0
	for perk_id in pool:
		cursor += Catalog.perk_weight(perk_id)
		if roll <= cursor:
			return perk_id
	return pool[pool.size() - 1]
