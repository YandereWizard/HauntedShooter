extends Node
class_name HauntedWeatherRuntime

## Wires the director, comic FX, and alert banner to a live match or preview.
## Attach this node; it does not need an autoload or a project.godot change.

const DirectorScript := preload("res://scripts/haunted_weather/haunted_weather_director.gd")
const FxScript := preload("res://scripts/haunted_weather/haunted_weather_fx.gd")
const BannerScript := preload("res://scripts/haunted_weather/haunted_weather_banner.gd")
const Catalog := preload("res://scripts/haunted_weather/haunted_weather_catalog.gd")

var director
var fx
var banner
var sim
var _last_wave: int = -1
var _was_combat := false


func setup(next_sim, seed_value: int = 11) -> void:
	sim = next_sim
	director = DirectorScript.new()
	director.setup(seed_value)
	fx = FxScript.new()
	fx.name = "HauntedWeatherFx"
	fx.bind(director, sim)
	add_child(fx)
	var hud := CanvasLayer.new()
	hud.name = "HauntedWeatherHud"
	hud.layer = 20
	add_child(hud)
	banner = BannerScript.new()
	banner.name = "HauntedWeatherBanner"
	hud.add_child(banner)
	_last_wave = -1
	_was_combat = false


func force_shift(id: String) -> bool:
	if director == null:
		return false
	return director.force_shift(id, sim)


func tick(delta: float) -> void:
	if director == null:
		return
	_sync_wave()
	director.tick(delta, sim)
	if fx != null:
		fx.bind(director, sim)
		fx.tick(delta)
	if banner != null:
		banner.sync_from(director)


func _process(delta: float) -> void:
	tick(delta)


func _sync_wave() -> void:
	if sim == null:
		return
	var combat: bool = sim.phase == GameSimulation.Phase.COMBAT
	var wave: int = int(sim.wave_index) + 1
	if combat and (not _was_combat or wave != _last_wave):
		director.begin_wave(wave, sim)
	elif not combat and _was_combat:
		director.end_wave(sim)
	_was_combat = combat
	_last_wave = wave
