extends Control
class_name ComicMixerOverlay

## Bold halftone cream/ink volume mixer. Master / Music / SFX, a live VU,
## state chips, and clickable SFX audition buttons.

signal closed

const ComicInkScript := preload("res://scripts/codex/comic_ink.gd")
const ScoreScript := preload("res://scripts/comic_audio/comic_adaptive_score.gd")
const SynthScript := preload("res://scripts/comic_audio/comic_music_synth.gd")
const SfxScript := preload("res://scripts/comic_audio/comic_sfx_bank.gd")
const VuScript := preload("res://scripts/comic_audio/comic_vu_meter.gd")

const INK := Color("1A120C")
const PAPER := Color("F7E4B8")
const CREAM := Color("FFF4D6")
const GOLD := Color("F5C542")
const PUMPKIN := Color("F08A24")
const CHERRY := Color("E23D3D")
const TEAL := Color("2EC4B6")
const VIOLET := Color("B388FF")
const NIGHT := Color("1B2430")

var score: ComicAdaptiveScore
var settings_path := "user://comic_audio_mixer.json"

var _now_playing: Label
var _status: Label
var _vu: ComicVuMeter
var _master: HSlider
var _music: HSlider
var _sfx: HSlider
var _intensity: HSlider
var _mute: Button
var _state_buttons: Dictionary = {}
var _sfx_buttons: Dictionary = {}
var _syncing := false
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	ComicInkScript.fill_rect(self)
	_build()
	_sync_from_score()
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	if score != null and _vu != null:
		_vu.set_reading(score.vu_level(), score.beat_pulse())
	if _now_playing != null and score != null:
		_now_playing.text = "NOW PLAYING  ·  %s" % score.current_title().to_upper()
	if _status != null and score != null:
		_status.text = "%s   ·   %d BPM   ·   INTENSITY %d%%" % [
			score.current_state().replace("_", " ").to_upper(),
			int(round(score.current_bpm())),
			int(round(score.wave_intensity() * 100.0)),
		]
	queue_redraw()


func _exit_tree() -> void:
	if score != null:
		score.halt()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NIGHT, true)
	_halftone_on(self, Rect2(Vector2.ZERO, size), Color(0.96, 0.86, 0.62, 0.12), 18.0)
	var center := size * 0.5
	for i in 18:
		var ang := float(i) * TAU / 18.0 + _time * 0.08
		var tip := center + Vector2(cos(ang), sin(ang)) * (minf(size.x, size.y) * 0.64)
		draw_line(center, tip, Color(0.89, 0.24, 0.24, 0.12), 20.0, true)


func open() -> void:
	visible = true
	if score != null:
		score.play()
	_sync_from_score()


func close() -> void:
	visible = false
	closed.emit()


func audition(sfx_id: String) -> void:
	if score != null:
		score.play_sfx(sfx_id)


func pose_vu(level: float, pulse: float) -> void:
	if _vu != null:
		_vu.set_reading(level, pulse)


func _build() -> void:
	score = ScoreScript.new()
	score.name = "ComicAdaptiveScore"
	score.settings_path = settings_path
	add_child(score)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ComicInkScript.fill_rect(margin)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.add_theme_stylebox_override("panel", ComicInkScript.paper_style(PAPER, 10, 22))
	margin.add_child(sheet)

	var stack := Control.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.add_child(stack)

	var dots := Control.new()
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ComicInkScript.fill_rect(dots)
	dots.draw.connect(func() -> void:
		_halftone_on(dots, Rect2(Vector2.ZERO, dots.size), Color(0.10, 0.07, 0.05, 0.08), 16.0)
	)
	stack.add_child(dots)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ComicInkScript.fill_rect(column)
	column.add_theme_constant_override("separation", 14)
	stack.add_child(column)

	var title := ComicInkScript.shout_label("COMIC AUDIO MIXER", 48, CHERRY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var subtitle := ComicInkScript.shout_label("PROCEDURAL COMIC-ROCK SOUND BOARD", 20, TEAL)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)

	_now_playing = ComicInkScript.shout_label("NOW PLAYING", 24, INK)
	_now_playing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_now_playing)

	_status = ComicInkScript.ink_label("MAIN MENU", 18, INK)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 28)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(body)

	var mix := VBoxContainer.new()
	mix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mix.size_flags_stretch_ratio = 1.25
	mix.add_theme_constant_override("separation", 14)
	mix.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(mix)

	var mix_title := ComicInkScript.ink_label("ADAPTIVE MIX", 26, INK)
	mix.add_child(mix_title)

	var states := HBoxContainer.new()
	states.alignment = BoxContainer.ALIGNMENT_CENTER
	states.add_theme_constant_override("separation", 8)
	states.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mix.add_child(states)
	var state_fills := {
		"main_menu": TEAL,
		"early_wave": GOLD,
		"high_intensity": PUMPKIN,
		"boss_fight": CHERRY,
		"shop": VIOLET,
	}
	var state_captions := {
		"main_menu": "MENU",
		"early_wave": "WAVE",
		"high_intensity": "BLOOD MOON",
		"boss_fight": "BOSS",
		"shop": "FOUNDRY",
	}
	for state_id in SynthScript.STATE_IDS:
		var id: String = state_id
		var button := ComicInkScript.ink_button(str(state_captions[id]), func() -> void: _pick_state(id), state_fills[id], 132, 52)
		states.add_child(button)
		_state_buttons[id] = button

	mix.add_child(_slider_row("WAVE INTENSITY", 0.0, func(value: float) -> void:
		if _syncing or score == null:
			return
		score.set_wave_intensity(value)
	, true))

	var vu_label := ComicInkScript.ink_label("BEAT-REACTIVE VU", 22, INK)
	mix.add_child(vu_label)
	_vu = VuScript.new()
	_vu.custom_minimum_size = Vector2(520, 148)
	_vu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mix.add_child(_vu)

	mix.add_child(_slider_row("MASTER", 0.86, func(value: float) -> void:
		if _syncing or score == null:
			return
		score.set_master(value)
	))
	mix.add_child(_slider_row("MUSIC", 0.74, func(value: float) -> void:
		if _syncing or score == null:
			return
		score.set_music(value)
	))
	mix.add_child(_slider_row("SFX", 0.82, func(value: float) -> void:
		if _syncing or score == null:
			return
		score.set_sfx_volume(value)
	))

	var callout := PanelContainer.new()
	callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout.add_theme_stylebox_override("panel", ComicInkScript.stamp_style(CREAM))
	var callout_text := ComicInkScript.ink_label("Intensity crossfades Early Wave into Blood Moon. Menu, Foundry, and Boss keep their own loops.", 18, INK)
	callout_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	callout.add_child(callout_text)
	mix.add_child(callout)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mix.add_child(actions)
	_mute = ComicInkScript.ink_button("MUTE", func() -> void:
		if score != null:
			score.toggle_mute()
			_sync_from_score()
	, CHERRY, 180, 56)
	actions.add_child(_mute)
	var close_btn := ComicInkScript.ink_button("CLOSE", func() -> void: close(), GOLD, 180, 56)
	actions.add_child(close_btn)

	var board := VBoxContainer.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.add_theme_constant_override("separation", 14)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(board)

	var sfx_title := ComicInkScript.ink_label("SFX AUDITION", 26, INK)
	sfx_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(sfx_title)

	var hint := ComicInkScript.ink_label("Punch a cue to preview the comic bank.", 18, INK)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(hint)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(grid)
	var sfx_fills: Array[Color] = [CHERRY, GOLD, PUMPKIN, TEAL, VIOLET, CREAM]
	var i := 0
	for sfx_id in SfxScript.SFX_IDS:
		var id: String = sfx_id
		var fill: Color = sfx_fills[i % sfx_fills.size()]
		var button := ComicInkScript.ink_button(SfxScript.SFX_TITLES[id], func() -> void: audition(id), fill, 220, 88)
		button.add_theme_font_size_override("font_size", 28)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(button)
		_sfx_buttons[id] = button
		i += 1


func _slider_row(caption: String, initial: float, on_changed: Callable, intensity := false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := ComicInkScript.ink_label(caption, 20, INK)
	label.custom_minimum_size = Vector2(190, 0)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(280, 40)
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	_style_slider(slider)
	slider.value_changed.connect(on_changed)
	row.add_child(slider)
	if intensity:
		_intensity = slider
	elif caption == "MASTER":
		_master = slider
	elif caption == "MUSIC":
		_music = slider
	elif caption == "SFX":
		_sfx = slider
	return row


func _style_slider(slider: HSlider) -> void:
	var grab := StyleBoxFlat.new()
	grab.bg_color = GOLD
	grab.border_color = INK
	grab.set_border_width_all(3)
	grab.set_corner_radius_all(8)
	grab.content_margin_left = 10
	grab.content_margin_right = 10
	grab.content_margin_top = 12
	grab.content_margin_bottom = 12
	slider.add_theme_stylebox_override("grabber_area", grab)
	slider.add_theme_stylebox_override("grabber_area_highlight", grab)
	var track := StyleBoxFlat.new()
	track.bg_color = CREAM
	track.border_color = INK
	track.set_border_width_all(3)
	track.set_corner_radius_all(8)
	track.content_margin_top = 12
	track.content_margin_bottom = 12
	slider.add_theme_stylebox_override("slider", track)


func _pick_state(state_id: String) -> void:
	if score == null:
		return
	score.set_state(state_id)
	if state_id == "early_wave":
		score.set_wave_intensity(minf(score.wave_intensity(), 0.35))
	elif state_id == "high_intensity":
		score.set_wave_intensity(maxf(score.wave_intensity(), 0.85))
	_sync_from_score()


func _sync_from_score() -> void:
	if score == null:
		return
	_syncing = true
	if _master != null:
		_master.value = score.master_volume()
	if _music != null:
		_music.value = score.music_volume()
	if _sfx != null:
		_sfx.value = score.sfx_volume()
	if _intensity != null:
		_intensity.value = score.wave_intensity()
	if _mute != null:
		_mute.text = "UNMUTE" if score.is_muted() else "MUTE"
	_syncing = false


func _halftone_on(node: CanvasItem, rect: Rect2, color: Color, pitch: float) -> void:
	var y := rect.position.y
	var row := 0
	while y < rect.position.y + rect.size.y:
		var x := rect.position.x + (pitch * 0.5 if row % 2 == 1 else 0.0)
		while x < rect.position.x + rect.size.x:
			var radius := 1.6 + 1.4 * absf(sin((x + y) * 0.01))
			node.draw_circle(Vector2(x, y), radius, color)
			x += pitch
		y += pitch
		row += 1
