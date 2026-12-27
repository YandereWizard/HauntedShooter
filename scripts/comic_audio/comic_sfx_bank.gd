extends RefCounted
class_name ComicSfxBank

## Punchy procedural comic SFX. Gunshots, reloads, POW crits, holy-salt
## sizzles, soul chimes, and page-turn flips, all generated as PCM.

const Pcm := preload("res://scripts/comic_audio/comic_pcm.gd")

const MIX_RATE := Pcm.MIX_RATE
const SFX_IDS: Array[String] = [
	"gunshot",
	"reload_click",
	"pow_crit",
	"sizzle_salt",
	"soul_chime",
	"page_flip",
]
const SFX_TITLES := {
	"gunshot": "GUNSHOT",
	"reload_click": "RELOAD",
	"pow_crit": "POW!",
	"sizzle_salt": "SIZZLE!",
	"soul_chime": "SOUL",
	"page_flip": "FLIP",
}

var _cache: Dictionary = {}


func sfx_ids() -> Array[String]:
	return SFX_IDS.duplicate()


func sfx_title(sfx_id: String) -> String:
	return str(SFX_TITLES.get(sfx_id, sfx_id.to_upper()))


func is_sfx(sfx_id: String) -> bool:
	return sfx_id in SFX_IDS


func resolve_sfx_id(sfx_id: Variant) -> String:
	var raw := str(sfx_id).strip_edges().to_lower().replace(" ", "_").replace("-", "_").replace("!", "")
	if raw in SFX_IDS:
		return raw
	match raw:
		"shot", "gun", "bang", "fire":
			return "gunshot"
		"reload", "click", "reload_clack":
			return "reload_click"
		"pow", "crit", "crit_crack", "pow_crack":
			return "pow_crit"
		"sizzle", "salt", "holy_salt", "salt_proc":
			return "sizzle_salt"
		"soul", "chime", "pickup", "soul_pickup":
			return "soul_chime"
		"flip", "page", "page_turn", "comic_flip":
			return "page_flip"
		_:
			return ""


func build(sfx_id: Variant) -> AudioStreamWAV:
	var id := resolve_sfx_id(sfx_id)
	if id == "":
		return null
	if _cache.has(id):
		return _cache[id]
	var samples := render_samples(id)
	var wav: AudioStreamWAV = Pcm.wav_from(samples, false, MIX_RATE)
	_cache[id] = wav
	return wav


func render_samples(sfx_id: Variant) -> PackedFloat32Array:
	var id := resolve_sfx_id(sfx_id)
	match id:
		"gunshot":
			return _gunshot()
		"reload_click":
			return _reload_click()
		"pow_crit":
			return _pow_crit()
		"sizzle_salt":
			return _sizzle_salt()
		"soul_chime":
			return _soul_chime()
		"page_flip":
			return _page_flip()
		_:
			return PackedFloat32Array()


func clear_cache() -> void:
	_cache.clear()


func _blank(seconds: float) -> PackedFloat32Array:
	var n := maxi(8, int(seconds * float(MIX_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		buf[i] = 0.0
	return buf


func _gunshot() -> PackedFloat32Array:
	var buf := _blank(0.22)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var phase := 0.0
	for i in buf.size():
		var t := float(i) / float(MIX_RATE)
		var crack := (rng.randf() * 2.0 - 1.0) * exp(-t * 48.0)
		var freq := 180.0 * exp(-t * 18.0) + 52.0
		phase += freq / float(MIX_RATE)
		var boom := sin(TAU * phase) * exp(-t * 14.0)
		var snap := sin(TAU * 2400.0 * t) * exp(-t * 70.0)
		buf[i] = clampf(crack * 0.72 + boom * 0.62 + snap * 0.38, -1.0, 1.0)
	Pcm.limit_peak(buf, 0.92)
	return buf


func _reload_click() -> PackedFloat32Array:
	var buf := _blank(0.16)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in buf.size():
		var t := float(i) / float(MIX_RATE)
		var click_a := sin(TAU * 1860.0 * t) * exp(-t * 80.0)
		var wood := sin(TAU * 240.0 * t) * exp(-t * 22.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 40.0)
		var click_b := 0.0
		if t > 0.055:
			var u := t - 0.055
			click_b = sin(TAU * 1420.0 * u) * exp(-u * 70.0) * 0.7
			click_b += sin(TAU * 310.0 * u) * exp(-u * 18.0) * 0.35
		buf[i] = clampf(click_a * 0.7 + wood * 0.4 + grit * 0.35 + click_b, -1.0, 1.0)
	Pcm.limit_peak(buf, 0.88)
	return buf


func _pow_crit() -> PackedFloat32Array:
	var buf := _blank(0.28)
	var rng := RandomNumberGenerator.new()
	rng.seed = 37
	for i in buf.size():
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 9.5)
		var crack := sin(TAU * (920.0 + t * 1800.0) * t) * exp(-t * 18.0)
		var comic := sin(TAU * 420.0 * t) * exp(-t * 12.0)
		var spark := (rng.randf() * 2.0 - 1.0) * exp(-t * 26.0)
		var sting := sin(TAU * 1760.0 * t) * exp(-t * 20.0)
		buf[i] = clampf((crack * 0.55 + comic * 0.4 + spark * 0.45 + sting * 0.28) * env, -1.0, 1.0)
	Pcm.limit_peak(buf, 0.94)
	return buf


func _sizzle_salt() -> PackedFloat32Array:
	var buf := _blank(0.42)
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	var hiss := 0.0
	for i in buf.size():
		var t := float(i) / float(MIX_RATE)
		var noise := rng.randf() * 2.0 - 1.0
		hiss = hiss * 0.62 + noise * 0.38
		var crackle := 0.0
		if rng.randf() > 0.955:
			crackle = (rng.randf() * 2.0 - 1.0) * 0.9
		var holy := sin(TAU * 880.0 * t) * exp(-t * 4.5) * 0.18
		var env := exp(-t * 3.4) * (0.35 + 0.65 * sin(clampf(t / 0.42, 0.0, 1.0) * PI))
		buf[i] = clampf((hiss * 0.55 + crackle + holy) * env, -1.0, 1.0)
	Pcm.limit_peak(buf, 0.84)
	return buf


func _soul_chime() -> PackedFloat32Array:
	var buf := _blank(0.48)
	for i in buf.size():
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 4.2)
		var a := sin(TAU * 784.0 * t)
		var b := sin(TAU * 1174.7 * t) * 0.55
		var c := sin(TAU * 1568.0 * t) * 0.28
		var shimmer := sin(TAU * 2093.0 * t) * exp(-t * 8.0) * 0.18
		buf[i] = clampf((a + b + c) * env * 0.42 + shimmer, -1.0, 1.0)
	Pcm.limit_peak(buf, 0.82)
	return buf


func _page_flip() -> PackedFloat32Array:
	var buf := _blank(0.26)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var rustle := 0.0
	for i in buf.size():
		var t := float(i) / float(MIX_RATE)
		var noise := rng.randf() * 2.0 - 1.0
		rustle = rustle * 0.78 + noise * 0.22
		var sweep := 0.25 + 0.75 * sin(clampf(t / 0.26, 0.0, 1.0) * PI)
		var paper := rustle * sweep * exp(-t * 6.0)
		var flick := 0.0
		if t > 0.12:
			var u := t - 0.12
			flick = (rng.randf() * 2.0 - 1.0) * exp(-u * 28.0) * 0.45
			flick += sin(TAU * 640.0 * u) * exp(-u * 22.0) * 0.2
		buf[i] = clampf(paper * 0.85 + flick, -1.0, 1.0)
	Pcm.limit_peak(buf, 0.80)
	return buf
