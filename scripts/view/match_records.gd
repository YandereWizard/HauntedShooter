extends RefCounted
class_name MatchRecords

## Personal bests for this machine. The simulation never reads the file.
## Co-op saves the wave the match reached and the local defender's kills.

const PATH := "user://records.cfg"

## Tests point this at a scratch file so a suite cannot clobber a real save.
static var store_path := PATH


static func load_best() -> Dictionary:
	var file := ConfigFile.new()
	var loaded := file.load(store_path) == OK
	return {
		"wave": _read_int(file, loaded, "wave"),
		"kills": _read_int(file, loaded, "kills"),
		"crits": _read_int(file, loaded, "crits"),
		"rind_chains": _read_int(file, loaded, "rind_chains"),
		"coins": _read_int(file, loaded, "coins"),
		"abilities": _read_int(file, loaded, "abilities"),
		"score": _read_int(file, loaded, "score"),
	}


## Keeps the higher wave and the higher kill total. Either one is a new best.
static func consider(wave: int, kills: int) -> Dictionary:
	return consider_run({"wave": wave, "kills": kills})


## Compare a finished run against the saved bests. Missing keys stay at the
## prior best so older callers that only pass wave and kills still work.
static func consider_run(run: Dictionary) -> Dictionary:
	var prior := load_best()
	var wave := maxi(int(run.get("wave", 0)), 0)
	var kills := maxi(int(run.get("kills", 0)), 0)
	var crits := maxi(int(run.get("crits", prior["crits"])), 0)
	var rind_chains := maxi(int(run.get("rind_chains", prior["rind_chains"])), 0)
	var coins := maxi(int(run.get("coins", prior["coins"])), 0)
	var abilities := maxi(int(run.get("abilities", prior["abilities"])), 0)
	var score := maxi(int(run.get("score", prior["score"])), 0)
	var new_wave := wave > int(prior["wave"])
	var new_kills := kills > int(prior["kills"])
	var new_crits := run.has("crits") and crits > int(prior["crits"])
	var new_chains := run.has("rind_chains") and rind_chains > int(prior["rind_chains"])
	var new_coins := run.has("coins") and coins > int(prior["coins"])
	var new_abilities := run.has("abilities") and abilities > int(prior["abilities"])
	var new_score := run.has("score") and score > int(prior["score"])
	var best := {
		"wave": maxi(wave, int(prior["wave"])),
		"kills": maxi(kills, int(prior["kills"])),
		"crits": maxi(crits, int(prior["crits"])) if run.has("crits") else int(prior["crits"]),
		"rind_chains": maxi(rind_chains, int(prior["rind_chains"])) if run.has("rind_chains") else int(prior["rind_chains"]),
		"coins": maxi(coins, int(prior["coins"])) if run.has("coins") else int(prior["coins"]),
		"abilities": maxi(abilities, int(prior["abilities"])) if run.has("abilities") else int(prior["abilities"]),
		"score": maxi(score, int(prior["score"])) if run.has("score") else int(prior["score"]),
		"new_wave": new_wave,
		"new_kills": new_kills,
		"new_crits": new_crits,
		"new_rind_chains": new_chains,
		"new_coins": new_coins,
		"new_abilities": new_abilities,
		"new_score": new_score,
	}
	best["improved"] = new_wave or new_kills or new_crits or new_chains or new_coins or new_abilities or new_score
	if bool(best["improved"]):
		_write(best)
	return best


static func force(wave: int, kills: int) -> void:
	var prior := load_best()
	_write({
		"wave": maxi(wave, 0),
		"kills": maxi(kills, 0),
		"crits": int(prior["crits"]),
		"rind_chains": int(prior["rind_chains"]),
		"coins": int(prior["coins"]),
		"abilities": int(prior["abilities"]),
		"score": int(prior["score"]),
	})


static func clear() -> void:
	_write({"wave": 0, "kills": 0, "crits": 0, "rind_chains": 0, "coins": 0, "abilities": 0, "score": 0})


static func _read_int(file: ConfigFile, loaded: bool, key: String) -> int:
	if not loaded:
		return 0
	return maxi(int(file.get_value("best", key, 0)), 0)


static func _write(best: Dictionary) -> void:
	var file := ConfigFile.new()
	file.load(store_path)
	file.set_value("best", "wave", int(best.get("wave", 0)))
	file.set_value("best", "kills", int(best.get("kills", 0)))
	file.set_value("best", "crits", int(best.get("crits", 0)))
	file.set_value("best", "rind_chains", int(best.get("rind_chains", 0)))
	file.set_value("best", "coins", int(best.get("coins", 0)))
	file.set_value("best", "abilities", int(best.get("abilities", 0)))
	file.set_value("best", "score", int(best.get("score", 0)))
	file.save(store_path)
