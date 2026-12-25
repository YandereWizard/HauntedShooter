extends Node

const BASE_DB := -8.0
const MIX_RATE := 22050

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _fuse: AudioStreamPlayer
var _harmonics: Dictionary = {}

func setup() -> void:
	for name in ["shot", "shot_rifle", "shot_smg", "shot_shotgun", "shot_revolver", "shot_blunder", "shot_crossbow", "zap", "thunder", "censer", "pumpkin", "organ", "organ_chord", "coin", "reload_click", "reload_clack", "chime", "hit", "death", "house", "wave", "win", "lose", "ability_flask", "ability_salt", "ability_spectral", "ability_lantern", "ability_prayer"]:
		var path := "res://assets/audio/%s.wav" % name
		if ResourceLoader.exists(path):
			_streams[name] = load(path)
	# Holy Prayer uses the existing chime. Keep the lantern sting loaded so old
	# captures and any leftover event still play.
	if not _streams.has("ability_prayer"):
		if _streams.has("chime"):
			_streams["ability_prayer"] = _streams["chime"]
		elif _streams.has("ability_lantern"):
			_streams["ability_prayer"] = _streams["ability_lantern"]
	_streams["rind_crack"] = _crack_stream()
	_streams["rind_burst"] = _burst_stream(false)
	_streams["rind_combo"] = _burst_stream(true)
	_streams["rind_chain"] = _chain_stream()
	_streams["rind_fuse"] = _fuse_stream()
	_streams["shriek"] = _synth_shriek()
	_streams["trap_place"] = _trap_place_stream()
	_streams["trap_snare"] = _trap_snare_stream()
	_streams["gourd_burst"] = _burst_stream(false)
	_streams["gourd_carved"] = _burst_stream(true)
	_streams["flask_shatter"] = _synth_flask_shatter()
	_streams["flask_hiss"] = _synth_flask_hiss()
	_streams["prayer_bell"] = _synth_prayer_bell()
	_streams["prayer_stagger"] = _synth_prayer_stagger()
	_streams["salt_snag"] = _synth_salt_snag()
	_streams["salt_flash"] = _synth_salt_flash()
	for _i in 8:
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		voice.volume_db = BASE_DB
		add_child(voice)
		_voices.append(voice)
	_fuse = AudioStreamPlayer.new()
	_fuse.bus = "SFX"
	_fuse.volume_db = BASE_DB - 2.0
	_fuse.stream = _streams["rind_fuse"]
	add_child(_fuse)


func has_stream(name: String) -> bool:
	return _streams.has(name) and _streams[name] != null


func play(name: String, pitch: float = 1.0, volume_db: float = BASE_DB) -> void:
	if not _streams.has(name):
		return
	var voice: AudioStreamPlayer = null
	for candidate in _voices:
		if not candidate.playing:
			voice = candidate
			break
	if voice == null:
		voice = _voices[0]
	voice.stream = _streams[name]
	voice.pitch_scale = pitch
	voice.volume_db = volume_db
	voice.play()

## ±8% pitch and a small loudness wobble, so a sound that fires over and over does not grate.
## `pitch` is the center. A defense hit stays higher than a house hit.
func play_varied(name: String, pitch: float = 1.0) -> void:
	play(name, pitch * randf_range(0.92, 1.08), BASE_DB + randf_range(-1.6, 1.2))


func start_fuse(pitch: float = 0.82) -> void:
	if _fuse == null:
		return
	_fuse.pitch_scale = pitch
	if not _fuse.playing:
		_fuse.play()


func set_fuse_pitch(pitch: float) -> void:
	if _fuse == null:
		return
	_fuse.pitch_scale = clampf(pitch, 0.7, 1.9)
	if not _fuse.playing:
		_fuse.play()


func stop_fuse() -> void:
	if _fuse != null and _fuse.playing:
		_fuse.stop()


func fuse_playing() -> bool:
	return _fuse != null and _fuse.playing


func _crack_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.16)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 28.0)
		var click := sin(TAU * 1860.0 * t) * exp(-t * 70.0)
		var wood := sin(TAU * 240.0 * t) * exp(-t * 18.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 34.0)
		samples[i] = clampf(click * 0.72 + wood * 0.38 + grit * 0.55, -1.0, 1.0) * env
	return _wav(samples, false)


func _burst_stream(combo: bool) -> AudioStreamWAV:
	var n := int(MIX_RATE * (0.42 if combo else 0.34))
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 if combo else 29
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * (7.5 if combo else 9.0))
		var boom := sin(TAU * (78.0 if combo else 64.0) * t) * exp(-t * 8.0)
		var body := sin(TAU * (210.0 if combo else 150.0) * t) * exp(-t * 12.0)
		var spark := sin(TAU * (1480.0 if combo else 920.0) * t) * exp(-t * 22.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 14.0)
		var mix := boom * 0.7 + body * 0.35 + spark * (0.42 if combo else 0.22) + grit * 0.4
		if combo:
			mix += sin(TAU * 1760.0 * t) * exp(-t * 16.0) * 0.28
		samples[i] = clampf(mix, -1.0, 1.0) * env
	return _wav(samples, false)


func _chain_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 11.0)
		var rise := 420.0 + t * 1800.0
		var tone := sin(TAU * rise * t) * exp(-t * 9.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 18.0)
		samples[i] = clampf(tone * 0.62 + grit * 0.38, -1.0, 1.0) * env
	return _wav(samples, false)


func _fuse_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.55)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var hiss := 0.0
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var noise := rng.randf() * 2.0 - 1.0
		hiss = hiss * 0.72 + noise * 0.28
		var crackle := 0.0
		if rng.randf() > 0.965:
			crackle = (rng.randf() * 2.0 - 1.0) * 0.85
		var tone := sin(TAU * 190.0 * t) * 0.08
		samples[i] = clampf(hiss * 0.42 + crackle + tone, -1.0, 1.0)
	# Soften the loop join so the hiss does not click.
	var fade := int(MIX_RATE * 0.02)
	for i in fade:
		var w := float(i) / float(fade)
		samples[i] *= w
		samples[n - 1 - i] *= w
	return _wav(samples, true)


func _trap_place_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.14)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 22.0)
		var thud := sin(TAU * 140.0 * t) * exp(-t * 16.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 28.0)
		samples[i] = clampf(thud * 0.7 + grit * 0.35, -1.0, 1.0) * env
	return _wav(samples, false)


func _trap_snare_stream() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.18)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 18.0)
		var snap := sin(TAU * 620.0 * t) * exp(-t * 30.0)
		var iron := sin(TAU * 210.0 * t) * exp(-t * 12.0)
		samples[i] = clampf(snap * 0.55 + iron * 0.5, -1.0, 1.0) * env
	return _wav(samples, false)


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


## Crisp layered harmonic for a Keystone or Masterwork shot or hit.
## Generated once per pitch so the accent stays procedural and does not need a wav.
func play_harmonic(pitch: float = 1.0, volume_db: float = -16.0) -> void:
	var key := snappedf(clampf(pitch, 0.7, 1.7), 0.02)
	if not _harmonics.has(key):
		_harmonics[key] = _make_harmonic(key)
	var stream: AudioStream = _harmonics[key]
	if stream == null:
		return
	var voice: AudioStreamPlayer = null
	for candidate in _voices:
		if not candidate.playing:
			voice = candidate
			break
	if voice == null:
		voice = _voices[0]
	voice.stream = stream
	voice.pitch_scale = 1.0
	voice.volume_db = volume_db
	voice.play()


func _make_harmonic(pitch: float) -> AudioStreamWAV:
	var rate := 22050
	var seconds := 0.09
	var frames := int(float(rate) * seconds)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var freq := 740.0 * pitch
	for i in frames:
		var t := float(i) / float(rate)
		var env := (1.0 - t / seconds)
		env *= env
		var sample := sin(TAU * freq * t) * 0.42
		sample += sin(TAU * freq * 2.0 * t) * 0.22
		sample += sin(TAU * freq * 3.01 * t) * 0.08
		var clipped := int(clampf(sample * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = clipped & 0xFF
		data[i * 2 + 1] = (clipped >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream


func _synth_flask_shatter() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 16.0)
		var ceramic := sin(TAU * 2140.0 * t) * exp(-t * 42.0)
		var glass := sin(TAU * 3280.0 * t) * exp(-t * 55.0)
		var body := sin(TAU * 420.0 * t) * exp(-t * 18.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 22.0)
		samples[i] = clampf(ceramic * 0.55 + glass * 0.38 + body * 0.28 + grit * 0.42, -1.0, 1.0) * env
	return _wav(samples, false)


func _synth_flask_hiss() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.46)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 104
	var hiss := 0.0
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var noise := rng.randf() * 2.0 - 1.0
		hiss = hiss * 0.68 + noise * 0.32
		var env := sin(clampf(t / 0.46, 0.0, 1.0) * PI)
		var steam := hiss * 0.55
		var holy := sin(TAU * 980.0 * t) * 0.08 * exp(-t * 4.0)
		samples[i] = clampf((steam + holy) * env, -1.0, 1.0)
	return _wav(samples, false)


func _synth_prayer_bell() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.72)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 3.4)
		var bell := sin(TAU * 392.0 * t) * 0.42
		bell += sin(TAU * 784.0 * t) * 0.22
		bell += sin(TAU * 1176.0 * t) * 0.12
		var choir := sin(TAU * 261.6 * t) * 0.16 + sin(TAU * 329.6 * t) * 0.14 + sin(TAU * 392.0 * t) * 0.12
		choir *= clampf(t / 0.08, 0.0, 1.0)
		samples[i] = clampf((bell + choir) * env, -1.0, 1.0)
	return _wav(samples, false)


func _synth_prayer_stagger() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.32)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 9.0)
		var thud := sin(TAU * 92.0 * t) * exp(-t * 10.0)
		var gold := sin(TAU * 660.0 * t) * exp(-t * 14.0)
		samples[i] = clampf(thud * 0.55 + gold * 0.38, -1.0, 1.0) * env
	return _wav(samples, false)


func _synth_salt_snag() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.22)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 63
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 18.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 16.0)
		var tick := sin(TAU * 1480.0 * t) * exp(-t * 36.0)
		samples[i] = clampf(grit * 0.5 + tick * 0.42, -1.0, 1.0) * env
	return _wav(samples, false)


func _synth_salt_flash() -> AudioStreamWAV:
	var n := int(MIX_RATE * 0.36)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 8.5)
		var crack := sin(TAU * 1860.0 * t) * exp(-t * 28.0)
		var boom := sin(TAU * 110.0 * t) * exp(-t * 9.0)
		var grit := (rng.randf() * 2.0 - 1.0) * exp(-t * 14.0)
		samples[i] = clampf(crack * 0.48 + boom * 0.4 + grit * 0.36, -1.0, 1.0) * env
	return _wav(samples, false)


## Thin rising wail with a noisy edge. Built in code so the shriek needs no wav.
func _synth_shriek() -> AudioStreamWAV:
	var rate := 22050
	var seconds := 0.48
	var frames := int(float(rate) * seconds)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in frames:
		var t := float(i) / float(rate)
		var u := t / seconds
		var env := sin(clampf(u, 0.0, 1.0) * PI)
		env *= env
		var freq := lerpf(740.0, 1680.0, u * u)
		var vibrato := sin(t * 38.0) * 28.0
		var tone := sin(TAU * (freq + vibrato) * t)
		var over := sin(TAU * (freq * 1.97) * t) * 0.35
		var noise := rng.randf_range(-1.0, 1.0) * 0.18
		var sample := clampf((tone + over + noise) * env * 0.72, -1.0, 1.0)
		var packed := int(sample * 32767.0)
		data[i * 2] = packed & 0xFF
		data[i * 2 + 1] = (packed >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream
