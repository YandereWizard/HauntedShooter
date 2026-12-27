extends Control

## Standalone host for the Comic Audio Mixer. Does not touch the title
## screen, HUD, or existing music players.

const OverlayScene := preload("res://scenes/comic_audio/comic_mixer_overlay.tscn")

var overlay: ComicMixerOverlay


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay = OverlayScene.instantiate()
	add_child(overlay)
	overlay.open()
	if overlay.score != null:
		overlay.score.set_state("early_wave")
		overlay.score.set_wave_intensity(0.42)
		overlay.score.play_sfx("gunshot")
