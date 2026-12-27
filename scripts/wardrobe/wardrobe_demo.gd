extends Control
class_name WardrobeDemo

## Standalone host for the wardrobe bench. Does not touch the title screen.

const BenchScene := preload("res://scenes/wardrobe/wardrobe_bench.tscn")
const StoreScript := preload("res://scripts/wardrobe/wardrobe_store.gd")
const Ink := preload("res://scripts/wardrobe/wardrobe_ink.gd")

var store: WardrobeStore
var bench: WardrobeBench


func _ready() -> void:
	Ink.fill_rect(self)
	store = StoreScript.new()
	store.load_from_disk()
	if int(store.progress.get("waves_cleared", 0)) == 0:
		store.set_progress(6, 1, 0)
	bench = BenchScene.instantiate()
	add_child(bench)
	bench.open(store)
