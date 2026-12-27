extends RefCounted
class_name JukeboxSynth

## Original procedural Halloween loops. Every buffer is generated in code as
## 16-bit PCM so the jukebox never needs an external music asset.

const MIX_RATE := 22050
const TRACK_IDS: Array[String] = [
	"porch_swing_blues",
	"graveyard_surf",
	"blood_moon_organ",
	"boss_bell_frenzy",
]
const TRACK_TITLES := {
	"porch_swing_blues": "Porch Swing Blues",
	"graveyard_surf": "Graveyard Surf",
	"blood_moon_organ": "Blood Moon Organ",
	"boss_bell_frenzy": "Boss Bell Frenzy",
}
const INTENSITY_NAMES: Array[String] = ["CALM", "WAVE", "BOSS"]

enum Intensity { CALM, WAVE, BOSS }

var _cache: Dictionary = {}
var _buf: PackedFloat32Array = PackedFloat32Array()
var _n: int = 0


func track_ids() -> Array[String]:
	return TRACK_IDS.duplicate()


func track_title(track_id: String) -> String:
	return str(TRACK_TITLES.get(track_id, track_id))


func is_track(track_id: String) -> bool:
	return track_id in TRACK_IDS


func intensity_name(level: int) -> String:
	var idx := clampi(level, 0, INTENSITY_NAMES.size() - 1)
	return INTENSITY_NAMES[idx]


func resolve_track_id(track_id: Variant) -> String:
	if track_id is int or track_id is float:
		var idx := int(track_id)
		if idx >= 1 and idx <= TRACK_IDS.size():
			return TRACK_IDS[idx - 1]
		if idx >= 0 and idx < TRACK_IDS.size():
			return TRACK_IDS[idx]
		return ""
	var raw := str(track_id).strip_edges().to_lower().replace(" ", "_").replace("-", "_")
	if raw in TRACK_IDS:
		return raw
	if raw.is_valid_int():
		return resolve_track_id(int(raw))
	match raw:
		"porch", "blues", "porch_swing":
			return "porch_swing_blues"
		"surf", "graveyard":
			return "graveyard_surf"
		"organ", "blood_moon", "bloodmoon":
			return "blood_moon_organ"
		"boss", "bells", "frenzy", "boss_bell":
			return "boss_bell_frenzy"
		_:
			return ""


func resolve_intensity(level: Variant) -> int:
	if level is int or level is float:
		return clampi(int(level), 0, 2)
	var raw := str(level).strip_edges().to_upper()
	match raw:
		"CALM", "0":
			return Intensity.CALM
		"WAVE", "1":
			return Intensity.WAVE
		"BOSS", "2":
			return Intensity.BOSS
		_:
			return Intensity.WAVE


func build_loop(track_id: Variant, intensity: Variant = Intensity.WAVE) -> AudioStreamWAV:
	var id := resolve_track_id(track_id)
	if id == "":
		return null
	var level := resolve_intensity(intensity)
	var key := "%s:%d" % [id, level]
	if _cache.has(key):
		return _cache[key]
	var samples := render_samples(id, level)
	var wav := _wav(samples, true)
	_cache[key] = wav
	return wav


func render_samples(track_id: Variant, intensity: Variant = Intensity.WAVE) -> PackedFloat32Array:
	var id := resolve_track_id(track_id)
	var level := resolve_intensity(intensity)
	match id:
		"porch_swing_blues":
			_render_porch(level)
		"graveyard_surf":
			_render_surf(level)
		"blood_moon_organ":
			_render_organ(level)
		"boss_bell_frenzy":
			_render_bells(level)
		_:
			_buf = PackedFloat32Array()
			_n = 0
			return _buf
	_limit_and_loop()
	return _buf


func pcm_bytes(track_id: Variant, intensity: Variant = Intensity.WAVE) -> PackedByteArray:
	var wav := build_loop(track_id, intensity)
	if wav == null:
		return PackedByteArray()
	return wav.data


func loop_seconds(track_id: Variant) -> float:
	var id := resolve_track_id(track_id)
	var spec := _spec_for(id)
	if spec.is_empty():
		return 0.0
	return float(spec["bars"]) * 4.0 * 60.0 / float(spec["bpm"])


func clear_cache() -> void:
	_cache.clear()


func _spec_for(track_id: String) -> Dictionary:
	match track_id:
		"porch_swing_blues":
			return {"bpm": 86.0, "bars": 4}
		"graveyard_surf":
			return {"bpm": 138.0, "bars": 4}
		"blood_moon_organ":
			return {"bpm": 108.0, "bars": 4}
		"boss_bell_frenzy":
			return {"bpm": 164.0, "bars": 4}
		_:
			return {}


func _begin(track_id: String) -> Dictionary:
	var spec := _spec_for(track_id)
	var bpm := float(spec["bpm"])
	var bars := int(spec["bars"])
	var seconds := float(bars) * 4.0 * 60.0 / bpm
	_n = int(round(seconds * float(MIX_RATE)))
	_buf = PackedFloat32Array()
	_buf.resize(_n)
	for i in _n:
		_buf[i] = 0.0
	return {
		"bpm": bpm,
		"bars": bars,
		"beat": 60.0 / bpm,
		"seconds": seconds,
	}


func _render_porch(level: int) -> void:
	var spec := _begin("porch_swing_blues")
	var beat: float = spec["beat"]
	var swing := beat * 0.18
	## A minor walking blues: creepy porch-swing sway, not a dirge.
	var bass: Array[int] = [45, 48, 50, 52, 53, 52, 50, 48, 45, 43, 41, 43, 45, 48, 47, 45]
	var chords: Array = [
		[57, 60, 64],
		[53, 57, 60],
		[52, 56, 59],
		[57, 60, 64],
	]
	for step in 16:
		var t := float(step) * beat
		if step % 2 == 1:
			t += swing
		var bass_amp := 0.34 if level == Intensity.CALM else 0.42
		_pluck(t, beat * 0.92, _hz(bass[step]), bass_amp, 0.55)
		if step % 2 == 0:
			var chord: Array = chords[int(step / 4) % chords.size()]
			var organ_amp := 0.10 if level == Intensity.CALM else 0.14
			for midi in chord:
				_organ(t + beat * 0.04, beat * 1.7, _hz(int(midi)), organ_amp)
	if level >= Intensity.WAVE:
		for step in 16:
			var t := float(step) * beat
			_kick(t, 0.22)
			if step % 2 == 1:
				_snare(t + swing * 0.4, 0.16)
			_hat(t + beat * 0.5, 0.05)
		## Lazy porch whistle on the turnaround.
		_whistle(beat * 12.0, beat * 1.6, _hz(76), 0.07)
		_whistle(beat * 14.0, beat * 1.4, _hz(72), 0.06)
	if level >= Intensity.BOSS:
		for step in 16:
			var t := float(step) * beat
			_organ(t, beat * 0.42, _hz(69 + (step % 3) * 3), 0.08)
			if step % 4 == 3:
				_snare(t + beat * 0.5, 0.2)
		_pulse(0.0, float(spec["seconds"]), _hz(33), 0.10)


func _render_surf(level: int) -> void:
	var spec := _begin("graveyard_surf")
	var beat: float = spec["beat"]
	## Twangy E minor Halloween surf riff.
	var riff: Array[int] = [52, 52, 55, 57, 59, 57, 55, 52, 50, 52, 55, 59, 62, 59, 55, 52]
	var eighth := beat * 0.5
	for step in 32:
		var t := float(step) * eighth
		var midi := riff[step % riff.size()]
		var amp := 0.22 if level == Intensity.CALM else 0.30
		_surf(t, eighth * 0.92, _hz(midi), amp)
		if step % 2 == 0:
			_pluck(t, eighth * 1.4, _hz(midi - 12), 0.28, 0.4)
	if level >= Intensity.WAVE:
		for step in 16:
			var t := float(step) * beat
			_kick(t, 0.28)
			if step % 2 == 1:
				_snare(t, 0.22)
			_hat(t, 0.06)
			_hat(t + eighth, 0.045)
		## Tombstone echo of the riff a fifth up.
		for step in 16:
			var t := float(step) * eighth + eighth * 0.5
			_surf(t, eighth * 0.6, _hz(riff[step % riff.size()] + 7), 0.08)
	if level >= Intensity.BOSS:
		for step in 32:
			var t := float(step) * eighth
			_surf(t, eighth * 0.45, _hz(riff[step % riff.size()] + 12), 0.12)
			if step % 4 == 0:
				_kick(t + eighth, 0.18)
		_pulse(0.0, float(spec["seconds"]), _hz(28), 0.12)


func _render_organ(level: int) -> void:
	var spec := _begin("blood_moon_organ")
	var beat: float = spec["beat"]
	var eighth := beat * 0.5
	## Gothic C minor pipe-organ climb.
	var arp: Array[int] = [48, 51, 55, 60, 63, 60, 55, 51, 46, 51, 55, 58, 63, 58, 55, 51]
	for step in 32:
		var t := float(step) * eighth
		var amp := 0.13 if level == Intensity.CALM else 0.17
		_pipe(t, eighth * 0.95, _hz(arp[step % arp.size()]), amp)
		if step % 2 == 0:
			_pipe(t, eighth * 1.8, _hz(arp[step % arp.size()] - 12), amp * 0.7)
	_pulse(0.0, float(spec["seconds"]), _hz(24), 0.16 if level == Intensity.CALM else 0.22)
	if level >= Intensity.WAVE:
		var chords: Array = [
			[60, 63, 67],
			[58, 62, 65],
			[55, 58, 62],
			[60, 63, 67],
		]
		for bar in 4:
			var chord: Array = chords[bar]
			var t := float(bar) * beat * 4.0
			for midi in chord:
				_pipe(t, beat * 3.6, _hz(int(midi)), 0.09)
			_kick(t, 0.24)
			_kick(t + beat * 2.0, 0.18)
	if level >= Intensity.BOSS:
		for step in 16:
			var t := float(step) * beat
			_pipe(t, beat * 0.4, _hz(72 + (step % 4) * 2), 0.10)
			_snare(t + beat * 0.5, 0.14)
		_pulse(0.0, float(spec["seconds"]), _hz(36), 0.10)


func _render_bells(level: int) -> void:
	var spec := _begin("boss_bell_frenzy")
	var beat: float = spec["beat"]
	var sixteenth := beat * 0.25
	## High-tempo chapel bells over a driving bass.
	var bells: Array[int] = [76, 79, 83, 79, 76, 72, 74, 76, 83, 86, 83, 79, 76, 74, 72, 71]
	var bass: Array[int] = [40, 40, 43, 40, 38, 38, 41, 38, 36, 36, 40, 43, 45, 43, 40, 38]
	var bell_amp := 0.12 if level == Intensity.CALM else 0.16
	for step in 16:
		var t := float(step) * beat
		_bell(t, beat * 0.85, _hz(bells[step]), bell_amp)
		_pluck(t, beat * 0.7, _hz(bass[step]), 0.36, 0.7)
		if level >= Intensity.CALM:
			_pluck(t + beat * 0.5, beat * 0.4, _hz(bass[step]), 0.22, 0.65)
	if level >= Intensity.WAVE:
		for step in 32:
			var t := float(step) * beat * 0.5
			_hat(t, 0.055)
			if step % 2 == 0:
				_kick(t, 0.26)
			else:
				_snare(t, 0.18)
		for step in 16:
			_bell(float(step) * beat + beat * 0.5, beat * 0.4, _hz(bells[step] + 12), 0.07)
	if level >= Intensity.BOSS:
		for step in 64:
			var t := float(step) * sixteenth
			_hat(t, 0.04)
			if step % 2 == 0:
				_bell(t, sixteenth * 1.6, _hz(bells[step % bells.size()] + 7), 0.08)
		_pulse(0.0, float(spec["seconds"]), _hz(31), 0.14)


func _hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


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
		var idx := i0 + i
		if idx < 0:
			continue
		if idx >= _n:
			break
		phase += step
		if phase >= 1.0:
			phase -= 1.0
		var saw := phase * 2.0 - 1.0
		var sine := sin(TAU * phase)
		var sample := (sine * (1.0 - bright) + saw * bright) * env * amp
		_buf[idx] = _buf[idx] + sample
		env *= decay


func _surf(start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	var phase := 0.0
	var env := 1.0
	var decay := exp(-1.0 / (float(MIX_RATE) * maxf(dur * 0.22, 0.03)))
	var vib_hz := 5.6
	for i in n:
		var idx := i0 + i
		if idx < 0:
			continue
		if idx >= _n:
			break
		var t := float(i) / float(MIX_RATE)
		var vib := 1.0 + 0.012 * sin(TAU * vib_hz * t)
		phase += (freq * vib) / float(MIX_RATE)
		if phase >= 1.0:
			phase -= 1.0
		var twang := sin(TAU * phase) + 0.45 * sin(TAU * phase * 2.0) + 0.18 * sin(TAU * phase * 3.0)
		_buf[idx] = _buf[idx] + twang * env * amp
		env *= decay


func _organ(start: float, dur: float, freq: float, amp: float) -> void:
	_additive(start, dur, freq, amp, [1.0, 0.55, 0.28, 0.16], 0.04, 0.12)


func _pipe(start: float, dur: float, freq: float, amp: float) -> void:
	_additive(start, dur, freq, amp, [1.0, 0.18, 0.62, 0.08, 0.34], 0.06, 0.18)


func _additive(start: float, dur: float, freq: float, amp: float, harms: Array, attack: float, release: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	var att_n := maxi(1, int(attack * float(MIX_RATE)))
	var rel_n := maxi(1, int(release * float(MIX_RATE)))
	for i in n:
		var idx := i0 + i
		if idx < 0:
			continue
		if idx >= _n:
			break
		var t := float(i) / float(MIX_RATE)
		var env := 1.0
		if i < att_n:
			env = float(i) / float(att_n)
		elif i > n - rel_n:
			env = float(n - i) / float(rel_n)
		var sample := 0.0
		for h in harms.size():
			sample += float(harms[h]) * sin(TAU * freq * float(h + 1) * t)
		_buf[idx] = _buf[idx] + sample * env * amp


func _bell(start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	var env := 1.0
	var decay := exp(-1.0 / (float(MIX_RATE) * maxf(dur * 0.35, 0.05)))
	for i in n:
		var idx := i0 + i
		if idx < 0:
			continue
		if idx >= _n:
			break
		var t := float(i) / float(MIX_RATE)
		var mod := sin(TAU * freq * 2.76 * t) * 2.4 * env
		var sample := sin(TAU * freq * t + mod)
		sample += 0.35 * sin(TAU * freq * 2.01 * t) * env
		_buf[idx] = _buf[idx] + sample * env * amp
		env *= decay


func _whistle(start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	for i in n:
		var idx := i0 + i
		if idx < 0:
			continue
		if idx >= _n:
			break
		var t := float(i) / float(MIX_RATE)
		var env := sin(clampf(t / dur, 0.0, 1.0) * PI)
		var vib := freq * (1.0 + 0.01 * sin(TAU * 4.8 * t))
		_buf[idx] = _buf[idx] + sin(TAU * vib * t) * env * amp


func _pulse(start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(dur * float(MIX_RATE))
	if n <= 1:
		return
	for i in n:
		var idx := i0 + i
		if idx < 0:
			continue
		if idx >= _n:
			break
		var t := float(i) / float(MIX_RATE)
		var beat := 0.55 + 0.45 * sin(TAU * 2.0 * t)
		var sample := sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 0.5 * t)
		_buf[idx] = _buf[idx] + sample * beat * amp


func _kick(start: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(0.16 * float(MIX_RATE))
	var phase := 0.0
	for i in n:
		var idx := i0 + i
		if idx < 0:
			continue
		if idx >= _n:
			break
		var t := float(i) / float(MIX_RATE)
		var freq := 92.0 * exp(-t * 14.0) + 38.0
		phase += freq / float(MIX_RATE)
		var env := exp(-t * 16.0)
		_buf[idx] = _buf[idx] + sin(TAU * phase) * env * amp


func _snare(start: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(0.12 * float(MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 17 + i0
	for i in n:
		var idx := i0 + i
		if idx < 0:
			continue
		if idx >= _n:
			break
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 22.0)
		var noise := rng.randf() * 2.0 - 1.0
		var body := sin(TAU * 190.0 * t) * exp(-t * 18.0)
		_buf[idx] = _buf[idx] + (noise * 0.7 + body * 0.45) * env * amp


func _hat(start: float, amp: float) -> void:
	var i0 := int(start * float(MIX_RATE))
	var n := int(0.04 * float(MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + i0
	var prev := 0.0
	for i in n:
		var idx := i0 + i
		if idx < 0:
			continue
		if idx >= _n:
			break
		var t := float(i) / float(MIX_RATE)
		var noise := rng.randf() * 2.0 - 1.0
		var hp := noise - prev
		prev = noise
		_buf[idx] = _buf[idx] + hp * exp(-t * 55.0) * amp


func _limit_and_loop() -> void:
	if _n <= 8:
		return
	var peak := 0.0001
	for i in _n:
		peak = maxf(peak, absf(_buf[i]))
	var gain := 0.86 / peak
	for i in _n:
		var x := _buf[i] * gain
		_buf[i] = x / (1.0 + absf(x) * 0.35)
	## Short equal-power wrap so the loop seam stays click-free.
	var fade := mini(128, int(_n / 8))
	for i in fade:
		var w := float(i) / float(fade)
		var a := _buf[i]
		var b := _buf[_n - fade + i]
		_buf[i] = a * w + b * (1.0 - w)
		_buf[_n - fade + i] = b * w + a * (1.0 - w)


func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var s := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav
