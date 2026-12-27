extends RefCounted
class_name ComicMusicSynth

## Procedural comic-rock loops for five HauntedShooter game states.
## Every buffer is generated in code as looping 16-bit PCM.

const Pcm := preload("res://scripts/comic_audio/comic_pcm.gd")

const MIX_RATE := Pcm.MIX_RATE
const STATE_IDS: Array[String] = [
	"main_menu",
	"early_wave",
	"high_intensity",
	"boss_fight",
	"shop",
]
const STATE_TITLES := {
	"main_menu": "Spooky Comic Surf Vamp",
	"early_wave": "Haunted Groove",
	"high_intensity": "Blood Moon Drive",
	"boss_fight": "Comic Organ Stomp",
	"shop": "Foundry Intermission",
}
const STATE_BPM := {
	"main_menu": 108.0,
	"early_wave": 122.0,
	"high_intensity": 156.0,
	"boss_fight": 100.0,
	"shop": 92.0,
}

var _cache: Dictionary = {}
var _buf: PackedFloat32Array = PackedFloat32Array()
var _n: int = 0


func state_ids() -> Array[String]:
	return STATE_IDS.duplicate()


func state_title(state_id: String) -> String:
	return str(STATE_TITLES.get(state_id, state_id))


func state_bpm(state_id: String) -> float:
	return float(STATE_BPM.get(state_id, 110.0))


func is_state(state_id: String) -> bool:
	return state_id in STATE_IDS


func resolve_state_id(state_id: Variant) -> String:
	if state_id is int or state_id is float:
		var idx := int(state_id)
		if idx >= 1 and idx <= STATE_IDS.size():
			return STATE_IDS[idx - 1]
		if idx >= 0 and idx < STATE_IDS.size():
			return STATE_IDS[idx]
		return ""
	var raw := str(state_id).strip_edges().to_lower().replace(" ", "_").replace("-", "_")
	if raw in STATE_IDS:
		return raw
	if raw.is_valid_int():
		return resolve_state_id(int(raw))
	match raw:
		"menu", "title", "main", "surf", "vamp":
			return "main_menu"
		"early", "wave", "groove", "combat":
			return "early_wave"
		"high", "blood", "blood_moon", "bloodmoon", "intense":
			return "high_intensity"
		"boss", "organ", "stomp":
			return "boss_fight"
		"foundry", "weapon_foundry", "shop", "intermission":
			return "shop"
		_:
			return ""


func build_loop(state_id: Variant) -> AudioStreamWAV:
	var id := resolve_state_id(state_id)
	if id == "":
		return null
	if _cache.has(id):
		return _cache[id]
	var samples := render_samples(id)
	var wav: AudioStreamWAV = Pcm.wav_from(samples, true, MIX_RATE)
	_cache[id] = wav
	return wav


func render_samples(state_id: Variant) -> PackedFloat32Array:
	var id := resolve_state_id(state_id)
	match id:
		"main_menu":
			_render_menu()
		"early_wave":
			_render_early()
		"high_intensity":
			_render_high()
		"boss_fight":
			_render_boss()
		"shop":
			_render_shop()
		_:
			_buf = PackedFloat32Array()
			_n = 0
			return _buf
	Pcm.limit_and_seal(_buf, 0.86)
	return _buf


func pcm_bytes(state_id: Variant) -> PackedByteArray:
	var wav := build_loop(state_id)
	if wav == null:
		return PackedByteArray()
	return wav.data


func loop_seconds(state_id: Variant) -> float:
	var id := resolve_state_id(state_id)
	if id == "":
		return 0.0
	return 2.0 * 4.0 * 60.0 / state_bpm(id)


func clear_cache() -> void:
	_cache.clear()


func _begin(state_id: String) -> Dictionary:
	var bpm := state_bpm(state_id)
	var seconds := 2.0 * 4.0 * 60.0 / bpm
	_n = int(round(seconds * float(MIX_RATE)))
	_buf = PackedFloat32Array()
	_buf.resize(_n)
	for i in _n:
		_buf[i] = 0.0
	return {
		"bpm": bpm,
		"beat": 60.0 / bpm,
		"seconds": seconds,
	}


func _mix(idx: int, sample: float) -> void:
	Pcm.mix_at(_buf, idx, sample)


func _render_menu() -> void:
	var spec := _begin("main_menu")
	var beat: float = spec["beat"]
	var eighth := beat * 0.5
	## E minor surf vamp: i - VII - VI - VII, wet reverb-ish twang.
	var riff: Array[int] = [52, 52, 55, 57, 59, 57, 55, 52, 50, 52, 55, 57, 59, 62, 59, 55]
	var bass: Array[int] = [40, 40, 38, 38, 36, 36, 38, 40]
	for step in 16:
		var t := float(step) * eighth
		_surf(t, eighth * 0.92, Pcm.hz(riff[step]), 0.26)
		if step % 2 == 0:
			_pluck(t, eighth * 1.5, Pcm.hz(bass[int(step / 2)]), 0.30, 0.42)
	for step in 8:
		var t := float(step) * beat
		_kick(t, 0.22)
		if step % 2 == 1:
			_snare(t, 0.16)
		_hat(t, 0.045)
		_hat(t + eighth, 0.03)
	## Ghost fifth echo, like a comic panel sting.
	for step in 8:
		_surf(float(step) * beat + eighth, eighth * 0.55, Pcm.hz(riff[step * 2] + 7), 0.07)
	_pulse(0.0, float(spec["seconds"]), Pcm.hz(28), 0.07)


func _render_early() -> void:
	var spec := _begin("early_wave")
	var beat: float = spec["beat"]
	var eighth := beat * 0.5
	## Upbeat haunted groove in A minor.
	var walk: Array[int] = [45, 48, 50, 52, 53, 52, 50, 48]
	var stabs: Array = [
		[57, 60, 64],
		[53, 57, 60],
		[52, 55, 59],
		[57, 60, 64],
	]
	for step in 8:
		var t := float(step) * beat
		_pluck(t, beat * 0.88, Pcm.hz(walk[step]), 0.36, 0.5)
		_pluck(t + eighth, beat * 0.4, Pcm.hz(walk[step] + 12), 0.16, 0.45)
		if step % 2 == 0:
			var chord: Array = stabs[int(step / 2) % stabs.size()]
			for midi in chord:
				_stab(t + beat * 0.04, beat * 0.55, Pcm.hz(int(midi)), 0.09)
		_kick(t, 0.26)
		if step % 2 == 1:
			_snare(t, 0.20)
		_hat(t, 0.05)
		_hat(t + eighth, 0.038)
	## Whistled hook over the turnaround.
	_whistle(beat * 4.0, beat * 1.4, Pcm.hz(76), 0.07)
	_whistle(beat * 6.0, beat * 1.2, Pcm.hz(72), 0.06)
	_whistle(beat * 7.0, beat * 0.9, Pcm.hz(69), 0.05)


func _render_high() -> void:
	var spec := _begin("high_intensity")
	var beat: float = spec["beat"]
	var eighth := beat * 0.5
	var sixteenth := beat * 0.25
	## Fast D minor drive: pumping bass plus a comic lead riff.
	var bass: Array[int] = [38, 38, 41, 38, 36, 36, 40, 43, 38, 38, 41, 45, 43, 41, 40, 38]
	var lead: Array[int] = [62, 65, 69, 65, 62, 60, 62, 65, 69, 72, 69, 65, 62, 65, 67, 69]
	for step in 16:
		var t := float(step) * eighth
		_drive_bass(t, eighth * 0.92, Pcm.hz(bass[step]), 0.38)
		_lead(t, eighth * 0.78, Pcm.hz(lead[step]), 0.16)
	for step in 8:
		var t := float(step) * beat
		_kick(t, 0.32)
		_kick(t + eighth, 0.18)
		if step % 2 == 1:
			_snare(t, 0.24)
		_hat(t, 0.055)
		_hat(t + eighth, 0.04)
	for step in 32:
		_hat(float(step) * sixteenth, 0.022)
	_pulse(0.0, float(spec["seconds"]), Pcm.hz(26), 0.10)


func _render_boss() -> void:
	var spec := _begin("boss_fight")
	var beat: float = spec["beat"]
	## Heavy comic organ + stomping drums in C minor.
	var chords: Array = [
		[48, 51, 55, 60],
		[46, 50, 53, 58],
		[43, 46, 50, 55],
		[48, 51, 55, 60],
	]
	var pedal: Array[int] = [36, 34, 31, 36]
	for bar in 2:
		for beat_i in 4:
			var step := bar * 4 + beat_i
			var t := float(step) * beat
			var chord: Array = chords[step % chords.size()]
			for midi in chord:
				_organ(t, beat * 0.92, Pcm.hz(int(midi)), 0.10)
			_organ(t, beat * 0.95, Pcm.hz(pedal[step % pedal.size()]), 0.16)
			_stomp(t, 0.42)
			if beat_i % 2 == 1:
				_snare(t, 0.28)
			_hat(t + beat * 0.5, 0.04)
	## Drawbar stab on the and of 4.
	_organ(beat * 3.5, beat * 0.4, Pcm.hz(67), 0.12)
	_organ(beat * 7.5, beat * 0.4, Pcm.hz(70), 0.12)
	_pulse(0.0, float(spec["seconds"]), Pcm.hz(24), 0.12)


func _render_shop() -> void:
	var spec := _begin("shop")
	var beat: float = spec["beat"]
	var eighth := beat * 0.5
	## Chill foundry intermission in G mixolydian.
	var chords: Array = [
		[55, 59, 62, 65],
		[53, 57, 60, 64],
		[52, 55, 59, 62],
		[55, 59, 62, 64],
	]
	var bass: Array[int] = [43, 41, 40, 43]
	for bar in 2:
		var chord: Array = chords[bar * 2 % chords.size()]
		var t0 := float(bar) * beat * 4.0
		for midi in chord:
			_keys(t0, beat * 3.6, Pcm.hz(int(midi)), 0.08)
		_pluck(t0, beat * 1.8, Pcm.hz(bass[bar * 2]), 0.26, 0.28)
		_pluck(t0 + beat * 2.0, beat * 1.6, Pcm.hz(bass[bar * 2] + 7), 0.18, 0.25)
		var chord_b: Array = chords[(bar * 2 + 1) % chords.size()]
		for midi in chord_b:
			_keys(t0 + beat * 2.0, beat * 1.8, Pcm.hz(int(midi)), 0.07)
	for step in 8:
		var t := float(step) * beat
		_kick(t, 0.14)
		_hat(t + eighth, 0.028)
		if step % 2 == 1:
			_snare(t, 0.08)
	_whistle(beat * 2.5, beat * 1.5, Pcm.hz(74), 0.045)
	_whistle(beat * 6.0, beat * 1.3, Pcm.hz(71), 0.04)


func _pluck(start: float, dur: float, freq: float, amp: float, bright: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	var phase := 0.0
	var step := freq / float(MIX_RATE)
	var env := 1.0
	var decay := exp(-1.0 / (float(MIX_RATE) * maxf(dur * 0.28, 0.04)))
	for i in n:
		phase += step
		if phase >= 1.0:
			phase -= 1.0
		var saw := phase * 2.0 - 1.0
		var sine := sin(TAU * phase)
		_mix(i0 + i, (sine * (1.0 - bright) + saw * bright) * env * amp)
		env *= decay


func _surf(start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	var phase := 0.0
	var env := 1.0
	var decay := exp(-1.0 / (float(MIX_RATE) * maxf(dur * 0.22, 0.03)))
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var trem := 0.72 + 0.28 * sin(TAU * 6.4 * t)
		var vib := 1.0 + 0.014 * sin(TAU * 5.4 * t)
		phase += (freq * vib) / float(MIX_RATE)
		if phase >= 1.0:
			phase -= 1.0
		var twang := sin(TAU * phase) + 0.48 * sin(TAU * phase * 2.0) + 0.16 * sin(TAU * phase * 3.0)
		_mix(i0 + i, twang * env * amp * trem)
		env *= decay


func _stab(start: float, dur: float, freq: float, amp: float) -> void:
	_additive(start, dur, freq, amp, [1.0, 0.42, 0.18], 0.008, 0.08)


func _organ(start: float, dur: float, freq: float, amp: float) -> void:
	_additive(start, dur, freq, amp, [1.0, 0.62, 0.34, 0.18, 0.10], 0.03, 0.10)


func _keys(start: float, dur: float, freq: float, amp: float) -> void:
	_additive(start, dur, freq, amp, [1.0, 0.28, 0.12, 0.06], 0.02, 0.16)


func _lead(start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	var phase := 0.0
	var env := 1.0
	var decay := exp(-1.0 / (float(MIX_RATE) * maxf(dur * 0.18, 0.025)))
	for i in n:
		var t := float(i) / float(MIX_RATE)
		phase += freq / float(MIX_RATE)
		if phase >= 1.0:
			phase -= 1.0
		var sq := 1.0 if phase < 0.5 else -1.0
		var grit := sq * 0.55 + sin(TAU * phase) * 0.45
		_mix(i0 + i, grit * env * amp * (0.85 + 0.15 * sin(TAU * 8.0 * t)))
		env *= decay


func _drive_bass(start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	var phase := 0.0
	var env := 1.0
	var decay := exp(-1.0 / (float(MIX_RATE) * maxf(dur * 0.35, 0.04)))
	for i in n:
		phase += freq / float(MIX_RATE)
		if phase >= 1.0:
			phase -= 1.0
		var saw := phase * 2.0 - 1.0
		var body := sin(TAU * phase)
		_mix(i0 + i, (body * 0.62 + saw * 0.38) * env * amp)
		env *= decay


func _additive(start: float, dur: float, freq: float, amp: float, harms: Array, attack: float, release: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	var att_n := maxi(1, int(attack * float(MIX_RATE)))
	var rel_n := maxi(1, int(release * float(MIX_RATE)))
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := 1.0
		if i < att_n:
			env = float(i) / float(att_n)
		elif i > n - rel_n:
			env = float(n - i) / float(rel_n)
		var sample := 0.0
		for h in harms.size():
			sample += float(harms[h]) * sin(TAU * freq * float(h + 1) * t)
		_mix(i0 + i, sample * env * amp)


func _whistle(start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := sin(clampf(t / dur, 0.0, 1.0) * PI)
		var vib := freq * (1.0 + 0.012 * sin(TAU * 4.6 * t))
		_mix(i0 + i, sin(TAU * vib * t) * env * amp)


func _pulse(start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var beat := 0.55 + 0.45 * sin(TAU * 2.0 * t)
		var sample := sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 0.5 * t)
		_mix(i0 + i, sample * beat * amp)


func _kick(start: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(0.16 * float(MIX_RATE))
	var phase := 0.0
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var freq := 92.0 * exp(-t * 14.0) + 38.0
		phase += freq / float(MIX_RATE)
		_mix(i0 + i, sin(TAU * phase) * exp(-t * 16.0) * amp)


func _stomp(start: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(0.22 * float(MIX_RATE))
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 + i0
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var freq := 70.0 * exp(-t * 10.0) + 32.0
		phase += freq / float(MIX_RATE)
		var thud := sin(TAU * phase) * exp(-t * 11.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 28.0) * 0.18
		_mix(i0 + i, (thud + grit) * amp)


func _snare(start: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(0.12 * float(MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 17 + i0
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 22.0)
		var noise := rng.randf() * 2.0 - 1.0
		var body := sin(TAU * 190.0 * t) * exp(-t * 18.0)
		_mix(i0 + i, (noise * 0.7 + body * 0.45) * env * amp)


func _hat(start: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(0.04 * float(MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + i0
	var prev := 0.0
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var noise := rng.randf() * 2.0 - 1.0
		var hp := noise - prev
		prev = noise
		_mix(i0 + i, hp * exp(-t * 55.0) * amp)
