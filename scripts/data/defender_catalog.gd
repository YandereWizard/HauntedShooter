extends Resource
class_name DefenderCatalog

## Slots 0-3 are the four players in join order. A skin that is not in
## this list is unused until a selector points at it, so adding a file
## cannot reshuffle the defaults.

@export var slots: Array[DefenderSkin] = []
