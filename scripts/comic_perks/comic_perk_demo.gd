extends Control
class_name ComicPerkDemo

## Standalone host for the between-wave comic perk draft.
## Does not touch the title screen, HUD, or match loop.

const Ink := preload("res://scripts/comic_perks/comic_perk_ink.gd")
const DraftScript := preload("res://scripts/comic_perks/comic_perk_draft.gd")
const ScreenScene := preload("res://scenes/comic_perks/comic_perk_draft_screen.tscn")
const Catalog := preload("res://scripts/comic_perks/comic_perk_catalog.gd")

var draft: ComicPerkDraft
var screen: ComicPerkDraftScreen
var showcase := false


func _ready() -> void:
	Ink.fill_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	draft = DraftScript.new()
	draft.begin_run(11, 16)
	# Seed two Pyro/Salt issues so the synergy badge is on stage for QA.
	draft.owned.append("salt_kissed_rounds")
	draft.owned.append("consecrated_salt")
	screen = ScreenScene.instantiate()
	Ink.fill_rect(screen)
	add_child(screen)
	screen.perk_picked.connect(_on_picked)
	screen.draft_closed.connect(_on_closed)
	_open_wave(4)


func open_showcase() -> void:
	showcase = true
	draft.begin_run(11, 16)
	draft.owned.append("salt_kissed_rounds")
	draft.owned.append("consecrated_salt")
	draft.wave = 4
	draft.open = true
	draft.force_spread([
		"ghostbuster_magnet",
		"scarecrow_overclock",
		"chain_lightning_buckshot",
	])
	screen.open_draft(draft, 4)


func _open_wave(cleared_wave: int) -> void:
	draft.open_between_wave(cleared_wave)
	screen.open_draft(draft, cleared_wave)


func _on_picked(_perk_id: String) -> void:
	pass


func _on_closed() -> void:
	if showcase:
		return
	if draft.owned.size() >= Catalog.IDS.size():
		return
	draft.grant_souls(3)
	_open_wave(draft.wave + 1)
