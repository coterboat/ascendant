class_name RulerFace
extends RefCounted
## The ruler's face on the army it marches with (owner-approved polish, 2026-12-10): the ruler's army wears the ruler's portrait on its
## map plate and its army card, and hovering it says in one line what losing that army costs, read from the ruler rules
## (RulerRules.successor_for, crown_successor: the successor comes only while the capital holds).
##
## Fog: your own ruler's army always shows its face. A rival ruler's army shows its face only while it is seen, on the viewer's own
## view (a glimpse or clear sight); a remembered ghost of it does not, and a rival ruler fog hides is not on the view at all. Pure.

const HOVER_TITLE := "Your ruler marches here"
const RIVAL_HOVER_TITLE := "Their ruler marches here"


## Whether `army` shows its ruler's face to `viewer` on `state` (the viewer's own view under fog).
static func shows_face(state: GameState, viewer: String, army: Army) -> bool:
	if state == null or army == null or army.ruler == null:
		return false
	var f := state.find_faction(army.owner)
	if f == null or not f.has_ruler():
		return false
	if army.owner == viewer:
		return true
	return not (FogView.is_stand_in(army) and String(army.seen.get("level", "")) == FogData.MEMORY)


## The one line a hover of the face gives: what losing this army costs its owner, from the succession rule. "" when it shows no face.
## Yours: "If this army is beaten, King Corvane I falls with it, and his 10 kept power: Corvane II is crowned at Crownkeep 2 turns later
## with 5, only while Crownkeep holds. Until then: no ruler ability, no ruler in battle, no sacrifice." A rival's leaves out the kept
## power you may not know.
static func loss_line(state: GameState, viewer: String, army: Army) -> String:
	if not shows_face(state, viewer, army):
		return ""
	var f := state.find_faction(army.owner)
	var rid := f.ruler_type
	var name := RulerRules.current_name(state, f.id)
	var capital := state.find_province(f.capital)
	var cap_name := capital.name if capital != null else "the capital"
	var next := RulerRules.successor_for(rid, f.kept_power, f.ruler_generation)
	var later := "%d %s later" % [int(next.delay), "turn" if int(next.delay) == 1 else "turns"]
	if army.owner != viewer:
		var whose := "the %s" % f.faction_name
		var back := "a successor comes to %s %s, only while %s holds" % [cap_name, later, cap_name]
		return "If this army is beaten, %s falls with it: %s have no ruler ability, no ruler in battle and no sacrifice until %s. Take %s and none comes." % [
			name, whose, back, cap_name]
	var comes := ""
	match String(next.kind):
		"mortal":
			comes = "%s is crowned at %s %s with %d kept power" % [String(next.heir_name), cap_name, later, int(next.kept_power)]
		"undying":
			comes = "it re-forms at %s %s with the same %d kept power" % [cap_name, later, int(next.kept_power)]
		"god":
			comes = "the god returns at %s %s with %d kept power (%d lost for good)" % [cap_name, later, int(next.kept_power),
				f.kept_power - int(next.kept_power)]
		_:
			comes = "a successor comes to %s %s" % [cap_name, later]
	return "If this army is beaten, %s falls with it (kept power now %d): %s, only while %s holds. Until then: no ruler ability, no ruler in battle, no sacrifice." % [
		name, f.kept_power, comes, cap_name]


## The hover for the face: its title and the loss line, wrapped as every tooltip is.
static func tooltip(state: GameState, viewer: String, army: Army) -> String:
	var line := loss_line(state, viewer, army)
	if line.is_empty():
		return ""
	return TooltipText.plain(HOVER_TITLE if army.owner == viewer else RIVAL_HOVER_TITLE, line)


## True when `text` (a hover) already carries a face's line.
static func has_line(text: String) -> bool:
	return text.contains(HOVER_TITLE) or text.contains(RIVAL_HOVER_TITLE)


## The face itself: the ruler's portrait card cropped to the face (Art.ruler_card; a placeholder with the initial where no portrait has
## landed), gilt-framed, `side` px square, with the loss line as its hover. null when it shows no face.
static func make(state: GameState, viewer: String, army: Army, side: float) -> Control:
	if not shows_face(state, viewer, army):
		return null
	var f := state.find_faction(army.owner)
	var card := Art.ruler_card(f.ruler_type, RulerRules.current_name(state, f.id), Vector2(side, side), Art.Crop.FACE)
	card.name = "RulerFace"
	card.tooltip_text = tooltip(state, viewer, army)
	return card
