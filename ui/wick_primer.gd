class_name WickPrimer
## Newcomer round 6 (design/CANDLEWAKE.md §2, §3, §7; the Candlewake were taught in fragments: flame first in a march forecast on turn
## 4, the Wake in province text, "harbour" once on turn 27, rituals greyed "no caster" with nothing saying how to get one): the short
## card a person playing a faction that keeps a flame (WickRules) gets on its first turn, in the turn-start notice (GameScreen
## show_wick_primer). One line per thing to know, each starting with the term linked to its codex page:
##   Flame        what it is and what it does in a fight (regulars at flame - 1 attack)
##   Rise, fall   a win raises it, a turn without a battle outside a harbour lowers it; where a new army starts
##   Guttering    flame 0
##   Harbours     where waiting keeps the flame, and why waiting outside one starves it
##   The Wake     the Wake-Line and Deep Wake, when they come and what they do (only for a faction that marks the land)
##   Rituals      what they are, who casts which, and how to get a caster (only in a game with magic)
## Every number is the rules' own (WickRules, MarkRules, MagicRules), so the card can't disagree with the game. It reads only the
## person's own faction and its public rules: nothing fog hides. Pure: tests read lines() without a scene.
##
##   applies(state, fid) -> bool       the faction keeps a flame, so the card is for it
##   title(state, fid) -> String       "Your people: the Candlewake"
##   lines(state, fid) -> Array        [{"key" (its codex entry), "term" (the linked words), "text" (the rest of the line)}]
##   bbcode(state, fid) -> String      the lines as the notice's RichTextLabel shows them, each term a [url=<key>] link

## The settings' hint that remembers the card was read (GameSettings): once per installation, back with "Show the first-game guide again".
const HINT := "wick_primer"


static func applies(state: GameState, fid: String) -> bool:
	return state != null and not fid.is_empty() and WickRules.has_wick(fid) and state.find_faction(fid) != null


static func title(state: GameState, fid: String) -> String:
	var f := state.find_faction(fid) if state != null else null
	return "Your people: the %s" % (f.faction_name if f != null else "Candlewake")


static func lines(state: GameState, fid: String) -> Array:
	var out := []
	if not applies(state, fid):
		return out
	var f := state.find_faction(fid)
	var cap := WickRules.base_cap(fid)
	out.append({"key": "wick", "term": "Flame",
		"text": "every army of yours burns at a flame from 0 to %d (on its card). In a fight its regulars get the flame minus 1 as attack: -1 at 0 up to %+d at %d. Rulers, commanders and mages don't." % [
			cap, cap - 1, cap]})
	# Newcomer round 8 (t1): Kindling said new armies start at 2, the starting army's card said Flame 1. The army you begin with is lit
	# before the mandates count; new ones from the next raised.
	var start := WickRules.start_flame(state, fid)
	var lowest := -1
	for a in state.armies:
		if a.owner == fid and a.flame >= 0 and (lowest < 0 or a.flame < lowest):
			lowest = a.flame
	var starts := "New armies start at %d." % start
	if lowest >= 0 and lowest < start and state.current_turn <= 0:
		starts = "New armies start at %s, from the next one raised; the army you begin with is lit at %d." % [WickRules.start_words(state, fid), lowest]
	out.append({"key": "wick", "term": "Rising and falling",
		"text": "a win raises it by 1. A turn without a battle lowers it by %d, unless the army ends the turn in a harbour. %s" % [
			WickRules.idle_loss(state, fid), starts]})
	out.append({"key": "guttering", "term": "Guttering",
		"text": "at flame 0 its regulars lose %d hit points a turn (never below 1) until it wins." % WickRules.GUTTER_HP})
	var marks := MarkRules.has_marks(fid)
	out.append({"key": "harbour", "term": "Harbours",
		"text": "forts you own%s. Waiting there keeps the flame; waiting anywhere else, siege camps too, starves it." % (
			" and your land on the Wake-Line or in Deep Wake" if marks else "")})
	if marks:
		var capital := state.find_province(f.capital)
		out.append({"key": "the_wake", "term": "The Wake",
			"text": "land you hold turns to wax: the Wake-Line after %d turns (a harbour, %d gold less), Deep Wake after %d (the dead rise, and candlebeasts are recruited there).%s" % [
				MarkRules.threshold(state, fid, 2), -MarkRules.stage_gold(state, fid, 2), MarkRules.threshold(state, fid, 3),
				" %s starts in Deep Wake." % RulerRules._cap(capital.name) if capital != null else ""]})
	if DeadRules.on(state):
		out.append({"key": DeadRules.CODEX, "term": "The unburied" if DeadRules.lies(state) else "The dead rise", "text": DeadRules.primer_text(state, true)})  # 12-22
	if MagicRules.has_magic(state):
		out.append({"key": "ritual", "term": "Rituals", "text": _rituals_text(state, fid)})
	return out


## "spells cast on the map with an order, from an army that holds a caster: its card's Cast a ritual…. Half-Death casts the Wick's;
## Chandler's Apprentices cast every school's. To get Chandler's Apprentices, research a spell first (...), then recruit them at a fort of
## yours (Recruit on its card)."
static func _rituals_text(state: GameState, fid: String) -> String:
	var f := state.find_faction(fid)
	var text := "magic cast with an order from an army holding a caster (Cast a ritual… on its card)."
	var rm := MagicRules.ruler_magic(f.ruler_type) if f.has_ruler() else {}
	var own: Array = rm.get("schools", [])
	if not own.is_empty():
		text += " %s casts %s's." % [RulerRules._cap(RulerRules.current_name(state, fid)),
			" and ".join(own.map(func(sc): return MagicRules.school_ref(String(sc))))]
	var mage := String(MagicRules.mage_data(fid).get("name", ""))
	if not mage.is_empty():
		text += " %s cast them all. %s" % [mage, MagicRules.how_to_get_mage(state, fid)]
	return text


## The card's own words, a line a term: what to do about it. The numbers (lines()) are each line's hover, the rest is its codex page.
## Players, round 1: "a wall of about 200 words before I've seen the map". A term with no line here (Rising and falling) is in the
## Flame line's hover.
static func glances(state: GameState, fid: String) -> Dictionary:
	var f := state.find_faction(fid)
	return {
		"Flame": "a win feeds an army's flame, a turn without a battle starves it. A high flame hits harder.",
		"Guttering": "at flame 0 an army bleeds until it wins.",
		"Harbours": "to rest without losing flame, wait in a fort of yours%s." % (" or on land of yours that has turned to wax" if MarkRules.has_marks(fid) else ""),
		"The Wake": "land you hold turns to wax, and later the dead rise there to fight for you.",
		"The dead rise": "win a battle and some of the fallen join you.",
		"The unburied": "the fallen lie where they fell, for you to raise.",
		"Rituals": "map magic, cast by %s." % (RulerRules._cap(RulerRules.current_name(state, fid)) if f != null and f.has_ruler() \
			and not (MagicRules.ruler_magic(f.ruler_type).get("schools", []) as Array).is_empty() else "your mages"),
	}


static func bbcode(state: GameState, fid: String) -> String:
	var rows := PackedStringArray()
	var short := glances(state, fid)
	for l in lines(state, fid):
		if short.has(String(l.term)):
			rows.append("[url=%s]%s[/url]: %s" % [String(l.key), String(l.term), String(short[String(l.term)])])
	return "\n".join(rows)


## What hovering the word that links to `key` says: the numbers behind its line (the Flame's has Rising and falling's too). "" for no such line.
static func detail(state: GameState, fid: String, key: String) -> String:
	var mine := lines(state, fid).filter(func(l): return String(l.key) == key)
	return TooltipText.plain(String(mine[0].term), " ".join(mine.map(func(l): return RulerRules._cap(String(l.text))))) if not mine.is_empty() else ""
