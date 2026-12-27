extends Control
class_name ComicPerkDraftScreen

## Between-wave 3-card comic perk draft. Host scenes call [method open_draft]
## and never need to edit the title screen or the in-match HUD.

signal perk_picked(perk_id: String)
signal perk_banished(perk_id: String)
signal spread_rerolled
signal draft_closed

const Ink := preload("res://scripts/comic_perks/comic_perk_ink.gd")
const Catalog := preload("res://scripts/comic_perks/comic_perk_catalog.gd")
const DraftScript := preload("res://scripts/comic_perks/comic_perk_draft.gd")
const CardScript := preload("res://scripts/comic_perks/comic_perk_card.gd")
const Stats := preload("res://scripts/comic_perks/comic_perk_stats.gd")

const MARGIN := 56.0

var draft: ComicPerkDraft
var banish_mode := false

var _wave_label: Label
var _souls_label: Label
var _status: Label
var _synergy_row: HBoxContainer
var _card_row: HBoxContainer
var _reroll_btn: Button
var _banish_btn: Button
var _cards: Array[ComicPerkCard] = []
var _sheet: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ink.fill_rect(self)
	if draft == null:
		draft = DraftScript.new()
		draft.begin_run(7, DraftScript.STARTING_SOULS)
	_build()
	visible = false


func open_draft(session: ComicPerkDraft, cleared_wave: int = 1) -> void:
	draft = session
	if draft == null:
		draft = DraftScript.new()
		draft.begin_run(7, DraftScript.STARTING_SOULS)
	if not draft.open:
		draft.open_between_wave(cleared_wave)
	banish_mode = false
	visible = true
	_refresh()


func close_draft() -> void:
	visible = false
	draft_closed.emit()


func card_count() -> int:
	return _cards.size()


func visible_perk_ids() -> Array[String]:
	var out: Array[String] = []
	if draft == null:
		return out
	for perk_id in draft.spread:
		out.append(perk_id)
	return out


func pick_perk(perk_id: String) -> bool:
	if draft == null:
		return false
	var ok := draft.pick(perk_id)
	if ok:
		perk_picked.emit(perk_id)
		_status.text = "Claimed %s!" % Catalog.display_name(perk_id)
		_refresh()
		close_draft()
	else:
		_status.text = draft.last_error
	return ok


func reroll_spread() -> bool:
	if draft == null:
		return false
	var ok := draft.reroll()
	if ok:
		spread_rerolled.emit()
		_status.text = "Fresh issues hit the stands."
	else:
		_status.text = draft.last_error
	_refresh()
	return ok


func banish_perk(perk_id: String) -> bool:
	if draft == null:
		return false
	var ok := draft.banish(perk_id)
	if ok:
		perk_banished.emit(perk_id)
		banish_mode = false
		_status.text = "Banished %s for the rest of the run." % Catalog.display_name(perk_id)
	else:
		_status.text = draft.last_error
	_refresh()
	return ok


func toggle_banish_mode() -> void:
	banish_mode = not banish_mode
	_status.text = "Pick a card to banish for the run." if banish_mode else "Pick one issue for the next wave."
	_refresh()


func layout_report() -> Dictionary:
	var viewport := get_viewport_rect().size
	if viewport.x < 2.0 or viewport.y < 2.0:
		viewport = Vector2(1920, 1080)
	var cards: Array = []
	var overflow := false
	var min_margin := 9999.0
	for card in _cards:
		if card == null or not card.visible:
			continue
		var rect := card.get_global_rect()
		var margin := minf(minf(rect.position.x, rect.position.y), minf(viewport.x - rect.end.x, viewport.y - rect.end.y))
		min_margin = minf(min_margin, margin)
		var title := card.title_label()
		var callout := card.callout_label()
		var title_overflow := _label_overflows(title, card)
		var callout_overflow := _label_overflows(callout, card)
		if title_overflow or callout_overflow:
			overflow = true
		cards.append({
			"id": card.perk_id,
			"rect": rect,
			"margin": margin,
			"title_overflow": title_overflow,
			"callout_overflow": callout_overflow,
		})
	return {
		"viewport": viewport,
		"card_count": cards.size(),
		"min_margin": min_margin,
		"overflow": overflow,
		"cards": cards,
	}


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Ink.NIGHT
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ink.fill_rect(bg)
	add_child(bg)

	var halftone := Control.new()
	halftone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ink.fill_rect(halftone)
	halftone.draw.connect(func() -> void:
		Ink.draw_halftone(halftone, Rect2(Vector2.ZERO, halftone.size), Color(1, 0.92, 0.55, 0.07), 18.0, 2.4)
	)
	add_child(halftone)

	_sheet = PanelContainer.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.offset_left = MARGIN
	_sheet.offset_top = 36.0
	_sheet.offset_right = -MARGIN
	_sheet.offset_bottom = -36.0
	_sheet.add_theme_stylebox_override("panel", Ink.paper_style(Ink.PAPER, 8, 22))
	add_child(_sheet)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	_sheet.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	var titles := VBoxContainer.new()
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	titles.add_child(Ink.shout_label("BETWEEN THE WAVES", 40, Ink.CHERRY))
	titles.add_child(Ink.ink_label("Pick one comic-issue perk before the next horde hits the hill.", 18, Ink.MUTED))
	_wave_label = Ink.shout_label("WAVE 1 CLEARED", 26, Ink.INK)
	_wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_wave_label)
	_souls_label = Ink.shout_label("SOULS 12", 28, Ink.VIOLET)
	_souls_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_souls_label)

	_synergy_row = HBoxContainer.new()
	_synergy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_synergy_row.add_theme_constant_override("separation", 8)
	_synergy_row.custom_minimum_size = Vector2(0, 36)
	column.add_child(_synergy_row)

	_card_row = HBoxContainer.new()
	_card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_row.add_theme_constant_override("separation", 28)
	column.add_child(_card_row)
	for _i in 3:
		var card: ComicPerkCard = CardScript.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.picked.connect(_on_card_picked)
		card.banished.connect(_on_card_banished)
		_card_row.add_child(card)
		_cards.append(card)

	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	column.add_child(footer)
	_reroll_btn = Ink.ink_button("REROLL  3 SOULS", reroll_spread, Ink.CYAN, 240, 52)
	_banish_btn = Ink.ink_button("BANISH  4 SOULS", toggle_banish_mode, Ink.PUMPKIN, 230, 52)
	footer.add_child(_reroll_btn)
	footer.add_child(_banish_btn)
	_status = Ink.ink_label("Pick one issue for the next wave.", 18, Ink.MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(_status)


func _refresh() -> void:
	if draft == null:
		return
	_wave_label.text = "WAVE %d CLEARED" % maxi(draft.wave, 1)
	_souls_label.text = "SOULS  %d" % draft.souls
	_reroll_btn.text = "REROLL  %d SOULS" % draft.reroll_cost()
	_reroll_btn.disabled = not draft.can_reroll()
	_banish_btn.text = "CANCEL BANISH" if banish_mode else "BANISH  %d SOULS" % draft.banish_cost()
	_banish_btn.disabled = (not banish_mode) and draft.souls < draft.banish_cost()
	_rebuild_synergies()
	for i in _cards.size():
		var card := _cards[i]
		if i < draft.spread.size():
			card.visible = true
			card.configure(draft.spread[i], banish_mode)
		else:
			card.visible = false
			card.perk_id = ""


func _rebuild_synergies() -> void:
	for child in _synergy_row.get_children():
		child.queue_free()
	var bonuses := Stats.active_synergies(draft.owned)
	if bonuses.is_empty():
		var hint := Ink.badge("Collect 2 matching tags for a SYNERGY BONUS!", Ink.CREAM, 16)
		_synergy_row.add_child(hint)
		return
	for bonus in bonuses:
		var fill := Ink.GOLD if int(bonus.get("tier", 1)) == 1 else Ink.CHERRY
		var badge := Ink.badge("%s  %s" % [str(bonus.get("badge", "")), str(bonus.get("name", ""))], fill, 16)
		if int(bonus.get("tier", 1)) >= 2:
			var caption: Label = badge.get_node("Caption")
			caption.add_theme_color_override("font_color", Ink.CREAM)
		_synergy_row.add_child(badge)


func _on_card_picked(perk_id: String) -> void:
	if banish_mode:
		banish_perk(perk_id)
		return
	pick_perk(perk_id)


func _on_card_banished(perk_id: String) -> void:
	banish_perk(perk_id)


func _label_overflows(label: Label, card: Control) -> bool:
	if label == null or card == null:
		return true
	var text := label.text.strip_edges()
	if text == "":
		return true
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	if font == null:
		return false
	var width := maxf(label.size.x, 8.0)
	var needed := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size)
	if needed.y > label.size.y + 4.0 and label.size.y > 1.0:
		return true
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var flat := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		if flat.x > label.size.x + 2.0 and label.size.x > 1.0:
			return true
	var card_rect := card.get_global_rect()
	var label_rect := label.get_global_rect()
	if label_rect.position.x < card_rect.position.x - 1.0:
		return true
	if label_rect.end.x > card_rect.end.x + 1.0:
		return true
	if label_rect.end.y > card_rect.end.y + 1.0:
		return true
	return false
