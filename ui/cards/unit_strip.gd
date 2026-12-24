class_name UnitStrip
extends HFlowContainer
## UX-3 (design/UX_WAR_TABLE.md §3.1): an army's portraits, one per fighter, each with its hit-point bar under it: the
## commander first, framed in gilt as every commander is, and a ruler's army as its ruler, gilt-ringed. A wounded fighter is a
## shorter bar (and a different colour: the length says it without the colour). Hovering a portrait says who it is and how
## many hit points it has left, with the unit's full card; right-click opens the codex.
##
## The army card shows it at full size and the rows of "your other armies here" show it small (the place ARM-1's drag, Split,
## Merge all and Swap commanders will use: each chip is one fighter, `unit_ref` is its Unit, so a later drag has something to hold).
##
## Only for an army the viewer sees exactly: a rival's stand-in under fog has no true fighters, so it never gets a strip.

const BAR_H := 9.0  ## playtest note 7 (12-23): tall enough to carry next turn's segment (it was 5)
const BAR_GAP := 2.0
const GAP := 4

var portrait_size := Vector2(40, 40)
var bars := true


## The strip for `army` as `state` shows it. `size` is each portrait's size; `with_bars` draws the hit-point bars.
static func make(state: GameState, army: Army, portrait: Vector2 = Vector2(40, 40), request_codex: Callable = Callable(),
		with_bars: bool = true) -> UnitStrip:
	var strip := UnitStrip.new()
	strip.name = "UnitStrip"
	strip.portrait_size = portrait
	strip.bars = with_bars
	strip.add_theme_constant_override("h_separation", GAP)
	strip.add_theme_constant_override("v_separation", GAP)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if army.ruler != null:
		strip.add_child(strip._ruler_chip(state, army, request_codex))
		return strip
	if army.commander != null:
		strip.add_child(strip._unit_chip(state, army, army.commander, true, request_codex))
	for u in army.units:
		strip.add_child(strip._unit_chip(state, army, u, false, request_codex))
	return strip


## Playtest note 7 (12-22): shows next turn's healing on the strip's bars from `entry`, one army's entry of MendRules.forecast (the
## rules' own forecast with the orders as they stand; OrdersController.mend_entry). Each fighter's bar keeps its solid part and gains a
## clearly lighter segment with a notch at its end, up to where it will be when the next turn begins; a fighter that will lose hit
## points (a guttering flame, a curse) gets a dark, red-edged one back from the end of its bar. Nothing is drawn for an army that fights
## this turn (the forecast is then only what it would get unhurt). Each chip's hover gains one line: "26/58 hp · +14 next turn", and
## the forecast's own sentence for why, or why not. {} clears it.
func show_mending(entry: Dictionary) -> void:
	var list: Array = entry.get("fighters", [])
	var by_kind := {}
	for f in list:
		by_kind["%s|%d" % [String(f.kind), int(f.index)]] = f
	var unit_i := 0
	for c in chips():
		var chip := c as Chip
		var key := "ruler|-1" if chip.is_ruler else ("commander|-1" if chip.is_commander else "unit|%d" % unit_i)
		if not chip.is_ruler and not chip.is_commander:
			unit_i += 1
		var f: Dictionary = by_kind.get(key, {})
		chip.set_mending(f, bool(entry.get("battle", false)), String(entry.get("why", "")))


## The chips, in order (commander first): tests and ARM-1 read them.
func chips() -> Array:
	return get_children().filter(func(c): return c is Chip)


## One fighter's healing in a line: "26/58 hp · +14 next turn", "58/58 hp · full", "26/58 hp · no healing next turn",
## "26/58 hp · fights this turn" (no forecast: it may be hurt), "26/58 hp · -3 next turn".
static func mending_line(hp: int, max_hp: int, heal: int, battle: bool) -> String:
	var head := "%d/%d hp" % [hp, max_hp]
	if battle:
		return "%s · fights this turn" % head
	if heal > 0:
		return "%s · +%d next turn" % [head, heal]
	if heal < 0:
		return "%s · %d next turn" % [head, heal]
	return "%s · %s" % [head, "full" if hp >= max_hp else "no healing next turn"]


func _unit_chip(state: GameState, army: Army, u: Unit, is_commander: bool, request_codex: Callable) -> Chip:
	var chip := Chip.new()
	chip.name = "Chip_%s" % u.type.id.validate_node_name()
	chip.unit_ref = u
	chip.army_id = army.id
	chip.is_commander = is_commander
	var card := Art.portrait_card(u.type.id, portrait_size, army.owner, Art.Crop.FACE, Color(0, 0, 0, 0), u.type.name)  # newcomer round 6: its name now
	card.texture = Art.unit_portrait(state, army.owner, u.type.id)
	chip.setup(card, u.current_hp, u.type.hp, bars)
	var who := ("%s, the commander" % u.type.name) if is_commander else u.type.name
	# Hit points are only said where they are shown: the bar and the tooltip go together (under fog a rival's are not ours to see).
	chip.tooltip_text = TooltipText.plain("%s: %d of %d hit points" % [who, u.current_hp, u.type.hp] if bars else who,
		"%s%s" % [Breakdown.unit_type_description(u.type), " Hit points are what a fighter can lose before it falls; they stay between battles until healing mends them." if bars else ""])
	CodexLink.attach(chip, "commander" if is_commander else "units", request_codex if request_codex.is_valid() else func(_k): pass)
	return chip


func _ruler_chip(state: GameState, army: Army, request_codex: Callable) -> Chip:
	var f := state.find_faction(army.owner)
	var chip := Chip.new()
	chip.name = "Chip_ruler"
	chip.unit_ref = army.ruler
	chip.army_id = army.id
	chip.is_ruler = true
	var ruler_name := RulerRules.current_name(state, army.owner) if f != null else "the ruler"
	var card: Art.PortraitCard
	var max_hp := army.ruler.current_hp
	if f != null and f.has_ruler():
		card = Art.ruler_card(f.ruler_type, ruler_name, portrait_size, Art.Crop.FACE)
		max_hp = maxi(int(Breakdown.ruler_stat(state, army.owner, "hp").total), army.ruler.current_hp)
	else:
		card = Art.portrait_card(army.ruler.type.id, portrait_size, army.owner, Art.Crop.FACE, UiPalette.GILT)
	chip.setup(card, army.ruler.current_hp, max_hp, bars)
	chip.tooltip_text = TooltipText.plain("%s: %d of %d hit points" % [RulerRules._cap(ruler_name), army.ruler.current_hp, max_hp] if bars else RulerRules._cap(ruler_name),
		"A ruler fights in person: an army of its own that holds no other fighters. If it falls, a successor follows.")
	CodexLink.attach(chip, "ruler_army", request_codex if request_codex.is_valid() else func(_k): pass)
	return chip


## One fighter: its portrait and, under it, its hit-point bar. Takes the mouse so its tooltip shows.
## ARM-1 (design/ARM1_SPLIT_MERGE.md §8): a chip can be picked (a click ticks it for the next Split or drag) and dragged to another
## army of yours. `pick_toggle` is called with the chip on a click and `drag_data` with the chip when a drag starts (returning the
## payload, or null for none); MusterBoard sets both on the chips of your armies, and no other strip does.
class Chip extends Control:
	var unit_ref: Unit = null
	var army_id := ""
	var is_commander := false
	var is_ruler := false
	var hp := 0
	var max_hp := 0
	var bar_h := 0.0
	var picked := false
	var _untick := false  ## a ticked chip is held: letting go unticks it, a drag does not
	var heal := 0  ## note 7: the hit points it gains (or, negative, loses) by the start of next turn; 0 for none or unknown
	var _base_tip := ""
	var pick_toggle: Callable = Callable()
	var drag_data: Callable = Callable()
	var drag_label: Callable = Callable()
	var _portrait: Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	## A press ticks a chip at once; a ticked one is unticked as the button is let go, so a drag that starts on it still takes every ticked
	## one (players, round 1, t9: "I ticked two portraits and dragged: only one moved"). A drag's release goes to where it is dropped, not here.
	func _gui_input(event: InputEvent) -> void:
		if not pick_toggle.is_valid() or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			_untick = picked
			if not picked:
				pick_toggle.call(self)
		elif _untick:
			_untick = false
			pick_toggle.call(self)
		accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DRAG_BEGIN:
			_untick = false

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if not drag_data.is_valid():
			return null
		var data = drag_data.call(self)
		if data == null:
			return null
		var preview := Label.new()
		preview.text = String(drag_label.call(data)) if drag_label.is_valid() else "1 fighter"
		preview.add_theme_font_size_override("font_size", 17)
		preview.add_theme_color_override("font_color", UiPalette.GILT)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", CardBase.raised_style(UiPalette.GILT, 2))
		box.add_child(preview)
		set_drag_preview(box)
		return data

	func set_picked(on: bool) -> void:
		picked = on
		queue_redraw()

	## A chip takes the mouse (its tooltip, its click), so a drop on it would stop here: it hands the drop to its army's row.
	var drop_row: Control = null

	func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
		return drop_row != null and is_instance_valid(drop_row) and drop_row._can_drop_data(at_position, data)

	func _drop_data(at_position: Vector2, data: Variant) -> void:
		if drop_row != null and is_instance_valid(drop_row):
			drop_row._drop_data(at_position, data)

	func setup(card: Control, current_hp: int, max_hit_points: int, with_bar: bool) -> void:
		_portrait = card
		hp = current_hp
		max_hp = max_hit_points
		bar_h = (UnitStrip.BAR_H + UnitStrip.BAR_GAP) if with_bar and max_hit_points > 0 else 0.0
		add_child(card)
		card.position = Vector2.ZERO
		custom_minimum_size = Vector2(card.custom_minimum_size.x, card.custom_minimum_size.y + bar_h)

	## Note 7: next turn's healing for this fighter (`f`: its row of MendRules.forecast's "fighters"; {} for none), `battle` when its army
	## fights this turn, `why` the forecast's sentence for the army.
	func set_mending(f: Dictionary, battle: bool, why: String) -> void:
		if _base_tip.is_empty():
			_base_tip = tooltip_text
		heal = 0 if f.is_empty() or battle else int(f.get("heal", 0))
		if not f.is_empty() and bar_h > 0.0:
			max_hp = maxi(int(f.get("max", max_hp)), hp)
			var line := UnitStrip.mending_line(hp, max_hp, heal, battle)
			var parts := PackedStringArray()
			for part in f.get("parts", []):
				parts.append("%s %s%d" % [String(part.source), "+" if int(part.hp) > 0 else "", int(part.hp)])
			if not battle and not parts.is_empty():
				line += " (%s)" % ", ".join(parts)  # where it comes from, in the forecast's own words: "Rest +6, Mending Light +4"
			var said := "%s\n%s" % [line, TooltipText.wrap_text(why)] if not why.is_empty() else line
			tooltip_text = TooltipText.capped_keep_link("%s\n\n%s" % [said, _base_tip])  # note 5: no hover taller than a hover may be
		queue_redraw()

	## Where the bar will stand when the next turn begins, 0 to 1 (fraction() when nothing changes).
	func next_fraction() -> float:
		return clampf(float(hp + heal) / float(maxi(max_hp, 1)), 0.0, 1.0)

	## The fraction of its hit points the fighter has left, 0 to 1.
	func fraction() -> float:
		return clampf(float(hp) / float(maxi(max_hp, 1)), 0.0, 1.0)

	func has_bar() -> bool:
		return bar_h > 0.0

	func _draw() -> void:
		if picked and _portrait != null:
			# ARM-1: ticked for the next Split or drag: a gilt frame, thick enough to read without colour
			draw_rect(Rect2(Vector2.ZERO, _portrait.custom_minimum_size).grow(2.0), UiPalette.GILT, false, 3.0)
		if bar_h <= 0.0 or _portrait == null:
			return
		var f := fraction()
		var bar := Rect2(1.0, _portrait.custom_minimum_size.y + UnitStrip.BAR_GAP, size.x - 2.0, UnitStrip.BAR_H)
		draw_rect(bar, UiPalette.KEYLINE_INK)
		var colour := UiPalette.POSITIVE if f > 0.5 else (UiPalette.GILT if f > 0.25 else UiPalette.NEGATIVE)
		var inner := bar.grow(-1.0)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * f, inner.size.y)), colour)
		if heal == 0:
			return
		# Note 7: next turn's part, with a notch at its end: read by its edge as well as its colour
		var nf := next_fraction()
		var a := inner.position.x + inner.size.x * minf(f, nf)
		var b := inner.position.x + inner.size.x * maxf(f, nf)
		var seg := Rect2(a, inner.position.y, maxf(b - a, 2.0), inner.size.y)
		# a gain is a clearly lighter green beside the solid part; a loss is the dark of the empty bar with a red edge
		if heal > 0:
			draw_rect(seg, UiPalette.POSITIVE.lightened(0.55))
		else:
			draw_rect(seg, Color(UiPalette.KEYLINE_INK, 0.7))
			draw_rect(seg, UiPalette.NEGATIVE, false, 1.0)
		var notch := seg.end.x if heal > 0 else seg.position.x
		draw_line(Vector2(notch, bar.position.y - 2.0), Vector2(notch, bar.end.y + 2.0), UiPalette.TEXT_PRIMARY, 1.5)
