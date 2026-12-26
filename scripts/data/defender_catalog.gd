extends Resource
class_name DefenderCatalog

## Slots 0-3 stay the four join-order defaults. Slots 4-5 are Sister Agnes
## and Barnaby Wick. A selector, not join order, points at those two, so
## adding them cannot reshuffle the P1-P4 defaults.

@export var slots: Array[DefenderSkin] = []

func skin_count() -> int:
	return slots.size()


func cycle_index(index: int, step: int = 1) -> int:
	var count := skin_count()
	if count <= 0:
		return 0
	return posmod(index + step, count)


func skin_at(index: int) -> DefenderSkin:
	if slots.is_empty():
		return null
	return slots[posmod(index, slots.size())]


func slot_for(player_skin: int, coat: int) -> int:
	if player_skin >= 0:
		return posmod(player_skin, maxi(slots.size(), 1))
	return posmod(coat, mini(4, maxi(slots.size(), 1)))


func display_name_at(index: int) -> String:
	var skin := skin_at(index)
	if skin == null or skin.display_name == "":
		return "Defender"
	return skin.display_name
