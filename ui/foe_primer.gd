class_name FoePrimer
## Newcomer round 7 (the Crown against the Candlewake computer: "fighting them felt like fighting any other faction with odd unit names";
## their flame, harbours, the Wake, rituals and rising dead were never visible or announced; they expected a "how they fight / how to
## beat them" card on first contact). WickPrimer is the card for a person PLAYING a faction that keeps a flame; this is the one for a
## person FACING one, and the words the screens use to show such a foe's mechanics within fog:
##   applies(state, viewer) -> bool             a rival keeps a flame (WickRules) and the viewer doesn't
##   sighting(state, viewer) -> Dictionary      {"faction", "province", "what" ("army" | "land")}: the first such rival the viewer actually
##                                              sees now (an army in clear sight or glimpsed, land in its sight), {} for none. Fog-true:
##                                              it reads only the viewer's view, never a remembered ghost or land out of sight
##   first_contact(now, before, viewer)         the sighting on `now` when `before` (the viewer's view at the start of the last turn,
##                                              null on turn 1) had none: the turn the viewer first saw them
##   title(state, fid), lines(state, viewer, fid), bbcode(...)   the card: one line a thing to know, its term linked to its codex
##   flame_words(state, army) -> String         a seen foe army's flame as its opponent reads it: "Flame 3 (hot: its regulars hit
##                                              harder, +2 attack)", "Flame 0 (guttering)", or "Flame unknown" and why
##   wake_words(state, pid, viewer) -> String   a province's Wake as an opponent reads it: "The Wake: the Wake-Line (a harbour for them)"
## Every number is the rules' own (WickRules, MarkRules, MagicRules), read on the viewer's view, whose rivals' public facts (roster, ruler,
## the side of its fork) are all the card needs. Pure: tests read it without a scene.

const CODEX := "fighting_the_candlewake"


## The rivals of `viewer` in `state` that keep a flame, in state order.
static func foes(state: GameState, viewer: String) -> Array:
	var out := []
	if state == null:
		return out
	for f in state.factions:
		if f.id != viewer and WickRules.has_wick(f.id):
			out.append(f.id)
	return out


static func applies(state: GameState, viewer: String) -> bool:
	return state != null and not viewer.is_empty() and state.find_faction(viewer) != null and not WickRules.has_wick(viewer) \
		and not foes(state, viewer).is_empty()


## What of a flame-keeping rival `viewer` sees on its view `state` right now (an army first, then land), or {}. Under fog an army counts
## only in clear sight or glimpsed (a remembered ghost was seen before, not now) and land only in sight; without fog everything is seen.
static func sighting(state: GameState, viewer: String) -> Dictionary:
	if not applies(state, viewer):
		return {}
	var fog := FogView.active(state)
	var sight := FogRules.sight(state, viewer) if fog else {}
	var rivals := foes(state, viewer)
	for a in state.armies:
		if not rivals.has(a.owner):
			continue
		if fog and String(a.seen.get("level", FogRules.CLEAR if a.seen.is_empty() else "")) not in [FogRules.CLEAR, FogRules.GLIMPSE]:
			continue
		return {"faction": a.owner, "province": a.location, "what": "army"}
	for p in state.provinces:
		if rivals.has(p.owner) and (not fog or String(sight.get(p.id, FogRules.VEILED)) != FogRules.VEILED):
			return {"faction": p.owner, "province": p.id, "what": "land"}
	return {}


## The sighting on `now` when the viewer's view at the start of the last turn (`before`; null before any turn resolved) had none: the
## turn the viewer first sees them. {} otherwise.
static func first_contact(now: GameState, before: GameState, viewer: String) -> Dictionary:
	var seen := sighting(now, viewer)
	if seen.is_empty():
		return {}
	if before != null and not sighting(before, viewer).is_empty():
		return {}
	return seen


static func title(state: GameState, fid: String) -> String:
	var f := state.find_faction(fid) if state != null else null
	return "First contact: the %s" % (f.faction_name if f != null else "Candlewake")


## Where they were first seen, as the card's first line: "You see an army of the Candlewake at Thornvale." "" for no sighting.
static func seen_line(state: GameState, seen: Dictionary) -> String:
	if seen.is_empty():
		return ""
	var p := state.find_province(String(seen.province))
	var who := TurnResolver._faction_name(state, String(seen.faction))
	if String(seen.what) == "army":
		return "You see an army of the %s at %s." % [who, p.name if p != null else String(seen.province)]
	return "You see the %s's land at %s." % [who, p.name if p != null else String(seen.province)]


## The card's lines, each {"key" (its codex entry), "term" (the linked words), "text"}: how they fight, then how to beat them.
static func lines(state: GameState, viewer: String, fid: String) -> Array:
	var out := []
	if state == null or state.find_faction(fid) == null or not WickRules.has_wick(fid):
		return out
	var cap := WickRules.base_cap(fid)
	out.append({"key": "wick", "term": "Their flame",
		"text": "every army of theirs burns at a flame from 0 to %d, and a hot one hits harder (its regulars fight at the flame minus 1 attack: %+d at %d). A win raises it by 1; a turn with no battle outside a harbour lowers it by %d. At 0 it gutters: -%d hp a fighter a turn." % [
			cap, cap - 1, cap, WickRules.idle_loss(state, fid), WickRules.GUTTER_HP]})
	out.append({"key": CODEX, "term": "To beat them",
		"text": "attack their cold armies (flame 0 or 1); make the hot ones wait outside their harbours, where each idle turn cools them. An army's card shows its flame while you see it clearly."})
	var marks := MarkRules.has_marks(fid)
	out.append({"key": "harbour", "term": "Their harbours",
		"text": "their forts%s. Waiting there keeps their flame; a siege camp is no harbour." % (
			", their land on the Wake-Line or in Deep Wake, and a cold wake they lost" if marks else "")})
	if marks:
		var risen := MarkRules.risen_rule(state, fid)
		out.append({"key": "the_wake", "term": "The Wake",
			"text": "land they hold turns to wax: %s after %d turns (a harbour for them; it pays %d gold less), %s after %d, where the dead rise%s. Take it back and it fades." % [
				MarkRules.stage_name(fid, 2), MarkRules.threshold(state, fid, 2), -MarkRules.stage_gold(state, fid, 2),
				MarkRules.stage_name(fid, 3), MarkRules.threshold(state, fid, 3),
				" (%s every %d turns)" % [_risen_name(state, fid, true), int(risen.every)] if int(risen.get("every", 0)) > 0 else ""]})
	if MagicRules.has_magic(state):
		out.append({"key": "ritual", "term": "Their rituals", "text": _rituals_text(fid)})
	var f := state.find_faction(fid)
	if DeadRules.on(state):
		out.append({"key": DeadRules.CODEX, "term": "The unburied" if DeadRules.lies(state) else "The dead rise", "text": DeadRules.primer_text(state, false)})  # 12-22
	elif f.has_ruler() and RulerRules.ability_name(f.ruler_type) == "Harvest":
		out.append({"key": "ability_harvest", "term": "The dead rise",
			"text": "%s raises %s from the fallen when it wins a battle in its own province, and Deep Wake raises them too. Beat it away from home." % [
				RulerRules._cap(RulerRules.current_name(state, fid)), _risen_name(state, fid, false)]})
	return out


## The name of the unit their dead rise as (MarkRules.risen_rule), as their roster calls it now: "a Wickwarden" (`one`) or "Wickwardens".
static func _risen_name(state: GameState, fid: String, one: bool) -> String:
	var ut := TurnResolver.recruitable_type(state.find_faction(fid), String(MarkRules.risen_rule(state, fid).get("unit", "")))
	if ut == null:
		return "one of their dead" if one else "their dead"
	return "a " + MarkRules._one_name(ut.name) if one else ut.name


## "Kindle (+1 flame on one army), Bonfire Night (every regular 1 flame hotter), Raise the Snuffed and Candlemass. You see them cast where
## you can see their caster: the turn report says so."
static func _rituals_text(fid: String) -> String:
	var names := []
	for school in MagicRules.schools(fid):
		for sid in MagicRules.school_data(String(school)).get("nodes", []):
			var s := MagicRules.spell_data(String(sid))
			if s.is_empty() or bool(s.get("battle", false)) or String(s.get("kind", "")) == "":
				continue
			var what := ""
			match String(s.kind):
				"flame":
					what = " (+%d flame on one army)" % int(s.get("value", 1))
				"global":
					what = " (every regular %d flame hotter)" % int(s.get("flame_bonus", 0)) if int(s.get("flame_bonus", 0)) > 0 else ""
				"summon":
					what = " (wax dead that fight for them a while)"
				"blessing":
					what = " (heals an army %d hp a turn)" % int(s.get("value", 0))
			names.append(String(s.name) + what)
	if names.is_empty():
		return "their casters work magic on the map."
	return "%s. Your turn report says when you see one cast." % RulerRules._and_list(names)


## Players, round 2 (Crown, t7): the card was longer than the screen, its last lines below it. One short line a word here; the numbers are
## on the word's hover (detail) and in its codex page.
static func glances(fid: String) -> Dictionary:
	return {
		"Their flame": "a win makes an army of theirs hotter, and a hot one hits harder. Idle turns cool it.",
		"To beat them": "attack the cold ones; make the hot ones wait away from home.",
		"Their harbours": "their forts%s keep them warm." % (" and waxed land" if MarkRules.has_marks(fid) else ""),
		"The Wake": "land they hold turns to wax, and later their dead rise there. Take it back and it fades.",
		"The dead rise": "a win on their own land raises some of the fallen.",
		"The unburied": "the fallen lie where they fell, and they can raise them.",
	}


## What hovering the word that links to `key` says: its line in full. "" for no such line.
static func detail(state: GameState, viewer: String, fid: String, key: String) -> String:
	for l in lines(state, viewer, fid):
		if String(l.key) == key:
			return TooltipText.plain(String(l.term), RulerRules._cap(String(l.text)))
	return ""


static func bbcode(state: GameState, viewer: String, fid: String, seen: Dictionary = {}) -> String:
	var rows := PackedStringArray()
	var first := seen_line(state, seen)
	if not first.is_empty():
		rows.append(first.replace("[", "[lb]"))
	var short := glances(fid)
	for l in lines(state, viewer, fid):
		if short.has(String(l.term)):
			rows.append("[url=%s]%s[/url]: %s" % [String(l.key), String(l.term), String(short[String(l.term)])])
	rows.append("[url=%s]Fighting the %s[/url]: the whole page." % [CODEX, TurnResolver._faction_name(state, fid)])
	return "\n".join(rows)


## A foe army's flame as its opponent reads it (the army card's glimpse view, its plate's hover). "" for an army with no flame (a
## ruler's, or one of a faction that keeps none).
##   "Flame 3 (hot: its regulars hit harder, +2 attack). Make it wait outside its harbours: it cools 1 a turn."
##   "Flame 1 (no bonus: a win makes it hot)."
##   "Flame 0 (guttering: its regulars fight at -1 attack and lose 2 hp a turn). A good time to attack it."
##   "Flame unknown: you glimpse this army, and only an army in clear sight shows its flame."
static func flame_words(state: GameState, army: Army) -> String:
	if army == null or army.ruler != null or not WickRules.has_wick(army.owner):
		return ""
	if army.flame < 0:
		var how := "you remember this army from an earlier turn" if String(army.seen.get("level", "")) == FogData.MEMORY else "you only glimpse this army"
		return "Flame unknown: %s, and only an army in clear sight shows its flame." % how
	var loss := WickRules.idle_loss(state, army.owner)
	if army.flame == 0:
		return "Flame 0 (guttering: its regulars fight at -1 attack and lose %d hp a turn). A good time to attack it." % WickRules.GUTTER_HP
	if army.flame == 1:
		return "Flame 1 (no bonus: a win makes it hot)."
	return "Flame %d (hot: its regulars hit harder, %+d attack). Make it wait outside its harbours: it cools %d a turn." % [army.flame,
		army.flame - 1, loss]


## The short form for a plate: "flame 3 (hot: hits harder)", "flame 0 (guttering)", "flame unknown". "" for no flame.
static func flame_short(army: Army) -> String:
	if army == null or army.ruler != null or not WickRules.has_wick(army.owner):
		return ""
	if army.flame < 0:
		return "flame unknown"
	if army.flame == 0:
		return "flame 0 (guttering)"
	return "flame %d (hot: hits harder)" % army.flame if army.flame >= 2 else "flame 1 (no bonus)"


## The Wake on province `pid` as `viewer` reads it, one line for its tooltip (marks are public, like owners and terrain):
##   "The Wake: the Wake-Line (a harbour for them: their armies keep their flame here; -1 gold)."
##   "The Wake: Deep Wake (a harbour for them, and the dead rise here)."
##   "The Wake: Sitting Up (nothing yet; the Wake-Line in 2 turns)."
##   "A cold wake (the Wake-Line, fading in 3 turns): still a harbour for them."
## "Them" is "your armies" on the viewer's own marks. "" where nothing marks the land.
static func wake_words(state: GameState, pid: String, viewer: String) -> String:
	if state == null or not state.marks.has(pid):
		return ""
	var entry: Dictionary = state.marks.get(pid, {})
	var mark: Dictionary = entry.get("mark", {})
	if not mark.is_empty():
		var fid := String(mark.faction)
		var them := "your armies" if fid == viewer else "them"
		var stage := maxi(1, MarkRules.stage_now(state, pid))
		var row := MarkData.stage(fid, stage)
		var name := RulerRules._cap(String(row.get("name", "")))
		if bool(row.get("risen", false)):
			return "The Wake: %s (a harbour for %s, and the dead rise here)." % [name, them]
		if bool(row.get("harbour", false)):
			return "The Wake: %s (a harbour for %s: %s keep their flame here)." % [name, them, "your armies" if fid == viewer else "their armies"]
		var held := MarkRules.end_clock(state) - 1 - int(mark.since_turn)
		var next := MarkRules.threshold(state, fid, stage + 1) - held
		return "The Wake: %s (nothing yet; %s in %s)." % [name, MarkRules.stage_name(fid, stage + 1), "1 turn" if next == 1 else "%d turns" % next]
	var scar: Dictionary = entry.get("scar", {})
	if not scar.is_empty():
		var fid := String(scar.faction)
		var left := int(scar.until_turn) - MarkRules.end_clock(state)
		return "A cold wake (%s, fading in %s): still a harbour for %s." % [MarkRules.stage_name(fid, int(scar.stage)),
			"1 turn" if left == 1 else "%d turns" % left, "your armies" if fid == viewer else "them"]
	return ""
