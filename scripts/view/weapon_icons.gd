extends RefCounted
class_name WeaponIcons

## Armory and Estate Ledger gun portraits. Missing files stay empty so a
## half-imported project still draws the card text.


static func path_for(weapon_id: String) -> String:
	return "res://assets/art/weapons/%s.png" % weapon_id


static func texture(weapon_id: String) -> Texture2D:
	var path := path_for(weapon_id)
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		return null
	return load(path) as Texture2D


static func portrait(weapon_id: String, side: float) -> TextureRect:
	return portrait_box(weapon_id, Vector2(side, side))


static func portrait_box(weapon_id: String, box: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.name = "GunIcon"
	node.texture = texture(weapon_id)
	node.custom_minimum_size = box
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return node
