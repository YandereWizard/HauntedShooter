extends RefCounted
class_name IssueRank

## Run Rank Grade math for the comic Issue card.
## Accuracy carries the most weight, then bosses, a win, streak, kills, and waves.
##
## Accuracy points (max 40):
##   no shots  0
##   >= 95%   40
##   >= 90%   34
##   >= 80%   26
##   >= 65%   16
##   >= 50%    8
##   else      2
## Bosses: 10 each, cap 20. Win: 16. Streak: min(best, 20).
## Kills: min(kills / 4, 16). Waves: min(waves / 3, 10).
##
## S+ >= 96    S >= 80    A >= 60    B >= 40    C otherwise.

const GRADES: Array[String] = ["S+", "S", "A", "B", "C"]
const S_PLUS := 96
const S_CUT := 80
const A_CUT := 60
const B_CUT := 40


static func accuracy_of(hits: int, shots: int) -> float:
	if shots <= 0:
		return 0.0
	return clampf(float(hits) / float(shots), 0.0, 1.0)


static func accuracy_points(accuracy: float, shots: int) -> int:
	if shots <= 0:
		return 0
	if accuracy >= 0.95:
		return 40
	if accuracy >= 0.90:
		return 34
	if accuracy >= 0.80:
		return 26
	if accuracy >= 0.65:
		return 16
	if accuracy >= 0.50:
		return 8
	return 2


static func score_for(stats: Dictionary) -> int:
	var shots := int(stats.get("shots", 0))
	var hits := int(stats.get("hits", 0))
	var accuracy := float(stats.get("accuracy", accuracy_of(hits, shots)))
	if stats.has("accuracy_pct") and not stats.has("accuracy"):
		accuracy = clampf(float(stats.get("accuracy_pct", 0.0)) / 100.0, 0.0, 1.0)
	var score := accuracy_points(accuracy, shots)
	score += mini(maxi(int(stats.get("boss_defeats", stats.get("bosses", 0))), 0) * 10, 20)
	if bool(stats.get("won", false)):
		score += 16
	score += mini(maxi(int(stats.get("best_streak", stats.get("longest_killstreak", 0))), 0), 20)
	score += mini(int(maxi(int(stats.get("kills", stats.get("total_kills", 0))), 0) / 4), 16)
	score += mini(int(maxi(int(stats.get("waves_survived", stats.get("wave", 0))), 0) / 3), 10)
	return score


static func grade_for_score(score: int) -> String:
	if score >= S_PLUS:
		return "S+"
	if score >= S_CUT:
		return "S"
	if score >= A_CUT:
		return "A"
	if score >= B_CUT:
		return "B"
	return "C"


static func grade_for(stats: Dictionary) -> String:
	return grade_for_score(score_for(stats))


static func mvp_weapon(weapon_kills: Dictionary, weapon_damage: Dictionary = {}, weapon_hits: Dictionary = {}) -> String:
	var best_id := ""
	var best_kills := -1
	var best_damage := -1.0
	var best_hits := -1
	var ids: Array[String] = []
	for weapon_id in weapon_kills.keys():
		_push_id(ids, str(weapon_id))
	for weapon_id in weapon_damage.keys():
		_push_id(ids, str(weapon_id))
	for weapon_id in weapon_hits.keys():
		_push_id(ids, str(weapon_id))
	ids.sort()
	for weapon_id in ids:
		var kills := int(weapon_kills.get(weapon_id, 0))
		var dealt := float(weapon_damage.get(weapon_id, 0.0))
		var hits := int(weapon_hits.get(weapon_id, 0))
		var better := false
		if kills > best_kills:
			better = true
		elif kills == best_kills and dealt > best_damage:
			better = true
		elif kills == best_kills and is_equal_approx(dealt, best_damage) and hits > best_hits:
			better = true
		if better:
			best_kills = kills
			best_damage = dealt
			best_hits = hits
			best_id = weapon_id
	if best_kills <= 0 and best_damage <= 0.0 and best_hits <= 0:
		return ""
	return best_id


static func weapon_display_name(weapon_id: String, db: ContentDB = null) -> String:
	if weapon_id == "":
		return "—"
	if db != null and db.weapons.has(weapon_id):
		var weapon: WeaponData = db.weapons[weapon_id]
		if weapon != null and weapon.display_name != "":
			return weapon.display_name
	return weapon_id.capitalize().replace("_", " ")


static func _push_id(ids: Array[String], weapon_id: String) -> void:
	if weapon_id == "" or weapon_id in ids:
		return
	ids.append(weapon_id)
