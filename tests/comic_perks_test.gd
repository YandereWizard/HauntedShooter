extends SceneTree

## Comic perk draft: rarity weights, synergy activation, reroll cost scaling,
## banish exclusion, stat modifiers, and 3-card layout.
##   godot --headless --path . -s res://tests/comic_perks_test.gd

const Catalog := preload("res://scripts/comic_perks/comic_perk_catalog.gd")
const DraftScript := preload("res://scripts/comic_perks/comic_perk_draft.gd")
const Stats := preload("res://scripts/comic_perks/comic_perk_stats.gd")
const ScreenScene := preload("res://scenes/comic_perks/comic_perk_draft_screen.tscn")
const DemoScene := preload("res://scenes/comic_perks/comic_perk_demo.tscn")


func _init() -> void:
	call_deferred("_start")


func _start() -> void:
	var checks := [
		["catalog", _check_catalog()],
		["rarity_weights", _check_rarity_weights()],
		["synergy", _check_synergy()],
		["reroll", _check_reroll()],
		["banish", _check_banish()],
		["stats", _check_stats()],
		["draft_flow", _check_draft_flow()],
		["ui", await _check_ui()],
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
	if failed:
		quit(1)
		return
	print("COMIC PERKS PASS")
	quit(0)


func _check_catalog() -> String:
	var completeness := Catalog.completeness_error()
	if completeness != "":
		return completeness
	if Catalog.IDS.size() != 18:
		return "expected 18 perk ids"
	if Catalog.rarity_weight(Catalog.COMMON) != 70:
		return "common weight should be 70"
	if Catalog.rarity_weight(Catalog.RARE) != 25:
		return "rare weight should be 25"
	if Catalog.rarity_weight(Catalog.MYTHIC) != 5:
		return "mythic weight should be 5"
	if Catalog.ids_for_tag(Catalog.TAG_PYRO).size() < 3:
		return "pyro/salt needs a full synergy set"
	if Catalog.ids_for_tag(Catalog.TAG_SOUL).size() < 3:
		return "vampiric/soul needs a full synergy set"
	if Catalog.ids_for_tag(Catalog.TAG_CRIT).size() < 3:
		return "ricochet/crit needs a full synergy set"
	if Catalog.ids_for_tag(Catalog.TAG_TRAP).size() < 3:
		return "trap/turret needs a full synergy set"
	if Catalog.display_name("chain_lightning_buckshot") != "Chain-Lightning Buckshot":
		return "chain-lightning buckshot name mismatch"
	if Catalog.display_name("double_tap_reload") != "Double-Tap Reload":
		return "double-tap reload name mismatch"
	if Catalog.display_name("ghostbuster_magnet") != "Ghostbuster Magnet":
		return "ghostbuster magnet name mismatch"
	if Catalog.display_name("silver_lined_boots") != "Silver-Lined Boots":
		return "silver-lined boots name mismatch"
	if Catalog.display_name("explosive_headshots") != "Explosive Headshots":
		return "explosive headshots name mismatch"
	if Catalog.callout_of("ghostbuster_magnet").find("\n") >= 0:
		return "callouts must stay on one line"
	if Catalog.perk_row("nope").size() != 0:
		return "unknown perk should return an empty row"
	return ""


func _check_rarity_weights() -> String:
	if Catalog.rarity_weight(Catalog.COMMON) <= Catalog.rarity_weight(Catalog.RARE):
		return "common should weigh more than rare"
	if Catalog.rarity_weight(Catalog.RARE) <= Catalog.rarity_weight(Catalog.MYTHIC):
		return "rare should weigh more than mythic"
	var counts := {Catalog.COMMON: 0, Catalog.RARE: 0, Catalog.MYTHIC: 0}
	var draft: ComicPerkDraft = DraftScript.new()
	draft.begin_run(42, 99)
	for i in 900:
		draft.owned.clear()
		draft.banished.clear()
		draft.rng.seed = 1000 + i
		var spread := draft.deal()
		if spread.size() != 3:
			return "deal %d should offer 3 cards, got %d" % [i, spread.size()]
		var seen := {}
		for perk_id in spread:
			if seen.has(perk_id):
				return "spread should not repeat %s" % perk_id
			seen[perk_id] = true
			var rarity := Catalog.rarity_of(perk_id)
			counts[rarity] = int(counts[rarity]) + 1
	if int(counts[Catalog.COMMON]) <= int(counts[Catalog.RARE]):
		return "commons should appear more often than rares (%d vs %d)" % [counts[Catalog.COMMON], counts[Catalog.RARE]]
	if int(counts[Catalog.RARE]) <= int(counts[Catalog.MYTHIC]):
		return "rares should appear more often than mythics (%d vs %d)" % [counts[Catalog.RARE], counts[Catalog.MYTHIC]]
	if int(counts[Catalog.MYTHIC]) < 8:
		return "mythics should still show up across 900 deals, got %d" % counts[Catalog.MYTHIC]
	return ""


func _check_synergy() -> String:
	var none := Stats.active_synergies(["salt_kissed_rounds"])
	if not none.is_empty():
		return "one pyro perk should not light a synergy badge"
	var two := Stats.active_synergies(["salt_kissed_rounds", "consecrated_salt"])
	if two.size() != 1:
		return "two pyro/salt perks should unlock the 2-piece badge"
	if str(two[0].get("badge", "")) != "SALTFIRE!":
		return "2-piece pyro badge should read SALTFIRE!"
	if int(two[0].get("tier", 0)) != 1:
		return "two matching tags should be synergy tier 1"
	var three := Stats.active_synergies(["salt_kissed_rounds", "consecrated_salt", "brimstone_buck"])
	if three.size() != 2:
		return "three pyro/salt perks should keep the 2-piece and add the 3-piece"
	if str(three[1].get("badge", "")) != "INFERNO!":
		return "3-piece pyro badge should read INFERNO!"
	var mixed := Stats.active_synergies([
		"ghostbuster_magnet", "soul_siphon",
		"deadeye_stamp", "double_tap_reload", "ricochet_rounds",
	])
	var badges: PackedStringArray = PackedStringArray()
	for bonus in mixed:
		badges.append(str(bonus.get("badge", "")))
	if not badges.has("SOUL FEAST!"):
		return "two soul perks should unlock SOUL FEAST!"
	if not badges.has("LUCKY BOUNCE!") or not badges.has("CHAIN REACTION!"):
		return "three crit perks should unlock both ricochet badges"
	if Catalog.synergy_tier(0) != 0 or Catalog.synergy_tier(1) != 0:
		return "synergy should stay dark below 2 matching tags"
	if Catalog.synergy_tier(2) != 1 or Catalog.synergy_tier(3) != 2:
		return "synergy tiers should step at 2 and 3"
	return ""


func _check_reroll() -> String:
	var draft: ComicPerkDraft = DraftScript.new()
	draft.begin_run(3, 20)
	draft.open_between_wave(2)
	if draft.reroll_cost() != 3:
		return "first reroll should cost 3 souls"
	var first := draft.spread.duplicate()
	if not draft.reroll():
		return "first reroll should succeed with 20 souls"
	if draft.souls != 17:
		return "first reroll should spend 3 souls, left %d" % draft.souls
	if draft.reroll_cost() != 5:
		return "second reroll should cost 5 souls"
	if draft.spread.size() != 3:
		return "reroll should deal a fresh 3-card spread"
	if not draft.reroll():
		return "second reroll should succeed"
	if draft.souls != 12:
		return "second reroll should spend 5 souls, left %d" % draft.souls
	if draft.reroll_cost() != 7:
		return "third reroll should cost 7 souls"
	draft.souls = 6
	if draft.can_reroll():
		return "reroll should refuse when souls are short"
	if draft.reroll():
		return "broke reroll should fail"
	if draft.souls != 6:
		return "failed reroll should not spend souls"
	draft.open_between_wave(3)
	if draft.reroll_cost() != 3:
		return "a new between-wave draft should reset reroll cost"
	if first.size() != 3:
		return "opening spread should hold 3 cards"
	return ""


func _check_banish() -> String:
	var draft: ComicPerkDraft = DraftScript.new()
	draft.begin_run(9, 20)
	draft.open_between_wave(1)
	draft.force_spread(["silver_lined_boots", "ghostbuster_magnet", "deadeye_stamp"])
	if not draft.banish("ghostbuster_magnet"):
		return "banish should succeed on a card in the spread"
	if draft.souls != 16:
		return "banish should spend 4 souls, left %d" % draft.souls
	if not draft.banished.has("ghostbuster_magnet"):
		return "banished id should stay on the run list"
	if draft.spread.has("ghostbuster_magnet"):
		return "banished card should leave the current spread"
	if draft.spread.size() != 3:
		return "banish should refill the empty slot"
	for i in 80:
		draft.rng.seed = 50 + i
		var spread := draft.deal()
		if spread.has("ghostbuster_magnet"):
			return "banished Ghostbuster Magnet should stay out of later deals"
	draft.owned.append("salt_kissed_rounds")
	if draft.eligible_ids().has("salt_kissed_rounds"):
		return "owned perks should leave the draft pool"
	if draft.eligible_ids().has("ghostbuster_magnet"):
		return "banished perks should leave the draft pool"
	if draft.banish("silver_lined_boots"):
		# After deal() the forced card may have left the spread; that's fine.
		pass
	draft.force_spread(["deadeye_stamp", "tripwire_tinker", "soul_siphon"])
	draft.souls = 3
	if draft.banish("deadeye_stamp"):
		return "banish should fail without enough souls"
	if draft.banished.has("deadeye_stamp"):
		return "failed banish should not exclude the card"
	return ""


func _check_stats() -> String:
	var empty := Stats.sheet_for([])
	if float(empty.get("damage", -1.0)) != 0.0:
		return "empty sheet damage should be 0"
	if int(empty.get("ricochet", -1)) != 0:
		return "empty sheet ricochet should be 0"
	var boots := Stats.sheet_for(["silver_lined_boots"])
	if absf(float(boots.get("move_speed", 0.0)) - 0.12) > 0.0001:
		return "Silver-Lined Boots should grant +12% move speed"
	var magnet := Stats.sheet_for(["ghostbuster_magnet"])
	if absf(float(magnet.get("pickup_radius", 0.0)) - 48.0) > 0.0001:
		return "Ghostbuster Magnet should add 48 pickup radius"
	if int(magnet.get("soul_gain", 0)) != 1:
		return "Ghostbuster Magnet should add 1 soul gain"
	var lightning := Stats.sheet_for(["chain_lightning_buckshot"])
	if int(lightning.get("chain_lightning", 0)) != 1:
		return "Chain-Lightning Buckshot should add 1 chain"
	if absf(float(lightning.get("damage", 0.0)) - 0.12) > 0.0001:
		return "Chain-Lightning Buckshot should add 12% damage"
	var boom := Stats.sheet_for(["explosive_headshots"])
	if absf(float(boom.get("explosive_splash", 0.0)) - 40.0) > 0.0001:
		return "Explosive Headshots should add 40 splash"
	var reload := Stats.sheet_for(["double_tap_reload"])
	if absf(float(reload.get("reload_speed", 0.0)) - 0.25) > 0.0001:
		return "Double-Tap Reload should add 25% reload speed"
	var two := Stats.sheet_for(["salt_kissed_rounds", "consecrated_salt"])
	if absf(float(two.get("salt_slow", 0.0)) - 0.18) > 0.0001:
		return "two pyro perks should keep Salt-Kissed salt slow"
	if absf(float(two.get("burn_damage", 0.0)) - 0.12) > 0.0001:
		return "SALTFIRE should add 12% burn damage"
	if absf(float(two.get("spirit_damage", 0.0)) - 0.18) > 0.0001:
		return "Consecrated Salt spirit damage should remain"
	var three := Stats.sheet_for(["salt_kissed_rounds", "consecrated_salt", "brimstone_buck"])
	# brimstone burn 0.22 + saltfire 0.12 + inferno 0.10 = 0.44
	if absf(float(three.get("burn_damage", 0.0)) - 0.44) > 0.0001:
		return "3-piece pyro burn should total 0.44, got %s" % str(three.get("burn_damage", 0.0))
	if absf(float(three.get("salt_slow", 0.0)) - 0.30) > 0.0001:
		return "INFERNO should raise salt slow to 0.30"
	var crits := Stats.sheet_for(["deadeye_stamp", "double_tap_reload", "ricochet_rounds"])
	if int(crits.get("ricochet", 0)) != 2:
		return "Ricochet Rounds plus CHAIN REACTION should total 2 ricochet"
	if absf(float(crits.get("crit_chance", 0.0)) - 0.17) > 0.0001:
		return "crit chance should stack Deadeye, Double-Tap, and LUCKY BOUNCE"
	var dup := Stats.sheet_for(["silver_lined_boots", "silver_lined_boots"])
	if absf(float(dup.get("move_speed", 0.0)) - 0.12) > 0.0001:
		return "duplicate owned ids should not double-apply"
	return ""


func _check_draft_flow() -> String:
	var draft: ComicPerkDraft = DraftScript.new()
	draft.begin_run(5, 12)
	var spread := draft.open_between_wave(4)
	if spread.size() != 3:
		return "between-wave draft should open on 3 cards"
	if not draft.open:
		return "draft should be open between waves"
	var pick_id := str(spread[0])
	if not draft.pick(pick_id):
		return "picking a dealt card should succeed"
	if not draft.owned.has(pick_id):
		return "picked perk should join the owned list"
	if draft.open:
		return "picking a perk should close the draft"
	if draft.pick(pick_id):
		return "a closed draft should refuse another pick"
	draft.open_between_wave(5)
	if draft.spread.has(pick_id):
		return "owned perks should not be redealt"
	if draft.stats().is_empty():
		return "owned perks should produce a stat sheet"
	return ""


func _check_ui() -> String:
	root.size = Vector2i(1920, 1080)
	var demo := DemoScene.instantiate() as Control
	if demo == null:
		return "demo scene did not instantiate"
	root.add_child(demo)
	await process_frame
	await process_frame
	demo.call("open_showcase")
	await process_frame
	await process_frame
	await process_frame
	var screen: ComicPerkDraftScreen = demo.get("screen")
	if screen == null:
		demo.queue_free()
		return "demo should host the draft screen"
	if not screen.visible:
		demo.queue_free()
		return "draft screen should be visible between waves"
	if int(screen.call("card_count")) != 3:
		demo.queue_free()
		return "draft screen should build 3 cards"
	var ids: Array = screen.call("visible_perk_ids")
	if ids.size() != 3:
		demo.queue_free()
		return "showcase spread should show 3 perk ids"
	if str(ids[0]) != "ghostbuster_magnet" or str(ids[1]) != "scarecrow_overclock" or str(ids[2]) != "chain_lightning_buckshot":
		demo.queue_free()
		return "showcase should deal Ghostbuster Magnet, Scarecrow Overclock, and Chain-Lightning Buckshot"
	if Catalog.rarity_of(str(ids[0])) != Catalog.COMMON:
		demo.queue_free()
		return "first showcase card should be Common Issue"
	if Catalog.rarity_of(str(ids[1])) != Catalog.RARE:
		demo.queue_free()
		return "second showcase card should be Rare Foil"
	if Catalog.rarity_of(str(ids[2])) != Catalog.MYTHIC:
		demo.queue_free()
		return "third showcase card should be Mythic Variant"
	var report: Dictionary = screen.call("layout_report")
	if int(report.get("card_count", 0)) != 3:
		demo.queue_free()
		return "layout report should see 3 visible cards"
	if bool(report.get("overflow", true)):
		demo.queue_free()
		return "perk card titles or callouts overflowed their frames"
	if float(report.get("min_margin", 0.0)) < 24.0:
		demo.queue_free()
		return "cards need generous margins, got %.1f" % float(report.get("min_margin", 0.0))
	var cards: Array = report.get("cards", [])
	for i in cards.size():
		var rect: Rect2 = cards[i].get("rect", Rect2())
		if rect.size.x < 360.0 or rect.size.y < 480.0:
			demo.queue_free()
			return "card %d should stay oversized, got %s" % [i, str(rect.size)]
		for j in range(i + 1, cards.size()):
			var other: Rect2 = cards[j].get("rect", Rect2())
			if rect.intersects(other):
				var overlap := rect.intersection(other)
				if overlap.size.x > 2.0 and overlap.size.y > 2.0:
					demo.queue_free()
					return "perk cards should not overlap"
	var draft: ComicPerkDraft = screen.get("draft")
	if draft == null:
		demo.queue_free()
		return "screen should keep the draft session"
	var before_cost := draft.reroll_cost()
	if before_cost != 3:
		demo.queue_free()
		return "fresh draft reroll cost should be 3"
	if not bool(screen.call("reroll_spread")):
		demo.queue_free()
		return "UI reroll should succeed with showcase souls"
	await process_frame
	if draft.reroll_cost() != 5:
		demo.queue_free()
		return "UI reroll should escalate the next cost to 5"
	demo.call("open_showcase")
	await process_frame
	await process_frame
	if not bool(screen.call("banish_perk", "scarecrow_overclock")):
		demo.queue_free()
		return "UI banish should succeed on Scarecrow Overclock"
	await process_frame
	if screen.call("visible_perk_ids").has("scarecrow_overclock"):
		demo.queue_free()
		return "banished card should leave the visible spread"
	var synergies := draft.synergies()
	if synergies.is_empty():
		demo.queue_free()
		return "seeded pyro pair should show a synergy badge"
	demo.queue_free()
	await process_frame

	var packed := ScreenScene.instantiate() as Control
	if packed == null:
		return "draft screen scene did not instantiate"
	root.add_child(packed)
	await process_frame
	var session: ComicPerkDraft = DraftScript.new()
	session.begin_run(2, 12)
	packed.call("open_draft", session, 6)
	await process_frame
	await process_frame
	if packed.call("visible_perk_ids").size() != 3:
		packed.queue_free()
		return "open_draft should deal 3 cards"
	if not bool(packed.call("pick_perk", str(packed.call("visible_perk_ids")[0]))):
		packed.queue_free()
		return "screen pick_perk should claim the first card"
	packed.queue_free()
	return ""
