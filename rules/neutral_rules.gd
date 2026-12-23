class_name NeutralRules
extends RefCounted
## The kinds of neutral holder and the prize provinces, the rules (12-22, docs/cloud-run-1222-neutrals.md; numbers and names:
## NeutralData). Pure rules code. Every neutral stays where it is: nothing here moves an army, recruits one or takes land.
##
## What a province carries: Province.hold (the kind of holder it started under; "" a Free Hold) and Province.prize (its prize).
## Both are written once, when the game is made (GameState.setup_independents), are public like the garrison itself (IND-1: every
## garrison is public knowledge, even under fog of war), and never change. A game made as it ships has neither, and nothing here
## does anything in it.
##
## The traits, one per kind:
##   Toll (Toll Company)        toll_parts(): while its garrison stands, each owned province next to it pays NeutralData.TOLL_GOLD less
##                              (an income part, RulerRules.province_income_parts; never below 0).
##   Lick wounds (Wildkin Den)  step(): at the turn's end every living fighter of its garrison is at full hit points.
##   Hearth League (Hearth Town) step(): at the turn's end one fallen fighter of its starting roster returns (never the captain).
##   Stand again (Noonwatch)    step(): at the turn's end its garrison is its starting roster again, whole, the captain too.
##   A Noonwatch never swears fealty (Sworn Vassals passes it by: never_swears).
## A beaten garrison is gone whatever its kind: the traits only matter to an attack that failed, or to wounds from magic.
##
## The prizes: income_parts() and research_part() give a Noonmark's gold and research to its owner; prize_event() is the public
## event of the turn a prize province changes hands by battle or march ("prize_taken", capture phase): numbers {"prize", "name",
## "gold", "research", "first" (nobody had owned it before), "guard" (its Noonwatch fell this turn), "turn"}.
##
## Phase: step() runs in the "capture" phase's wake, after captures and before recruitment, so a garrison that lost is already
## gone and one that held mends before anyone's next orders. Event "hold_mended" (public): numbers {"kind", "healed" (fighters
## made whole), "returned" (fallen fighters back), "fighters" (how many stand now)}.

const MENDED := "hold_mended"
const PRIZE_TAKEN := "prize_taken"
const EVENT_TYPES := [MENDED, PRIZE_TAKEN]
const CODEX := "neutrals"
const PRIZE_CODEX := "noonmarks"
const TOLL_KEY := "toll"
const PRIZE_KEY := "noonmark"


## Whether `state` has any kind of holder or prize on its map (a game made as it ships has none).
static func in_play(state: GameState) -> bool:
	if state == null:
		return false
	if not state.neutrals.is_empty():
		return true
	for p in state.provinces:
		if not p.hold.is_empty() or not p.prize.is_empty():
			return true
	return false


## The unit type ids `p`'s garrison starts with, in order.
static func roster(p: Province) -> Array:
	var size := 0
	if p.hold == NeutralData.NOONWATCH:
		size = p.guard if p.guard > 0 else int(NeutralData.prize(p.prize).get("guard", 0))
	return NeutralData.garrison_units(p.hold, p.terrain, p.income, size)


## 1 to 4 for a neutral province with a garrison standing in it, else 0.
static func tier(state: GameState, p: Province) -> int:
	if state == null or p == null or state.garrison_at(p.id) == null:
		return 0
	return NeutralData.tier(p.hold, p.income)


## "Hearth Town": what `p`'s garrison is called.
static func garrison_name(p: Province) -> String:
	return NeutralData.garrison_name(p.hold, p.terrain)


static func never_swears(state: GameState, p: Province) -> bool:
	return p.hold == NeutralData.NOONWATCH and state.garrison_at(p.id) != null


## The name of `p`'s prize on this map ("the Sun-Nail"), "" when it has none: the Noonmarks of one sort are named in map order.
static func prize_name(state: GameState, p: Province) -> String:
	var row := NeutralData.prize(p.prize)
	if row.is_empty():
		return ""
	var names: Array = row.names
	var n := 0
	for q in state.provinces:
		if q.id == p.id:
			break
		if q.prize == p.prize:
			n += 1
	return String(names[n % names.size()])


## One line for the province card: who holds `p`, how strong, its trait in a few words, and what its prize pays. "" when there is
## nothing to say (a Free Hold with no prize in a game made as it ships). `full`: the hover's sentences instead.
static func line(state: GameState, p: Province, full: bool = false) -> String:
	if state == null or p == null:
		return ""
	var parts := []
	var t := tier(state, p)
	var row := NeutralData.kind(p.hold if not p.hold.is_empty() else NeutralData.HOLD)
	if t > 0 and in_play(state) and full:
		parts.append("%s, strength %d of %d: it takes %s. %s" % [garrison_name(p), t, NeutralData.TIER_MAX, String(NeutralData.TIER_WORDS[t]), String(row.line)])
	elif t > 0 and in_play(state):
		parts.append("%s, strength %d of %d: %s." % [garrison_name(p), t, NeutralData.TIER_MAX, String(row.short)])
	if not p.prize.is_empty():
		parts.append(prize_line(state, p) if full else prize_short(state, p))
	return " ".join(parts)


## "The Sun-Nail (Noonmark): +4 gold, +2 research a turn."
static func prize_short(state: GameState, p: Province) -> String:
	var row := NeutralData.prize(p.prize)
	if row.is_empty():
		return ""
	var pays := "+%d gold" % int(row.gold)
	if AscensionRules.has_paths(state) and int(row.research) > 0:
		pays += ", +%d research" % int(row.research)
	return "%s (%s): %s a turn." % [RulerRules._cap(prize_name(state, p)), String(row.name), pays]


## "The Sun-Nail, a Noonmark: its owner earns 4 more gold and 2 more research each turn."
static func prize_line(state: GameState, p: Province) -> String:
	var row := NeutralData.prize(p.prize)
	if row.is_empty():
		return ""
	var pays := "%d more gold" % int(row.gold)
	if AscensionRules.has_paths(state) and int(row.research) > 0:
		pays += " and %d more research" % int(row.research)
	return "%s, a %s: its owner earns %s each turn." % [RulerRules._cap(prize_name(state, p)), String(row.name), pays]


# --- income and research ------------------------------------------------------------------------------

## The income parts the neutrals give province `p` (RulerRules.province_income_parts' shape): its prize's gold for its owner, and
## minus the toll of every Toll Company standing next to it.
static func income_parts(state: GameState, p: Province) -> Array:
	var out := []
	if p.owner.is_empty():
		return out
	var row := NeutralData.prize(p.prize)
	if int(row.get("gold", 0)) > 0:
		out.append({"key": PRIZE_KEY, "name": RulerRules._cap(prize_name(state, p)), "value": int(row.gold),
			"note": "%s: its owner earns %d more" % [String(row.name), int(row.gold)]})
	var toll := tolls_on(state, p)
	if toll.size() > 0:
		out.append({"key": TOLL_KEY, "name": "Toll", "value": -NeutralData.TOLL_GOLD * toll.size(),
			"note": "the Toll Company at %s takes %d while it stands" % [" and ".join(toll.map(func(q): return q.name)), NeutralData.TOLL_GOLD]})
	return out


## The provinces next to `p` where a Toll Company still stands.
static func tolls_on(state: GameState, p: Province) -> Array:
	var out := []
	if not state.independents:
		return out
	for n in p.neighbors:
		var q := state.find_province(String(n))
		if q != null and q.hold == NeutralData.TOLL and q.owner.is_empty() and state.garrison_at(q.id) != null:
			out.append(q)
	return out


## The research `faction_id`'s prizes pay a turn, as one part of AscensionRules.research_rate ({} when none).
static func research_part(state: GameState, faction_id: String) -> Dictionary:
	var total := 0
	var names := []
	for p in state.provinces:
		if p.owner == faction_id and not p.prize.is_empty():
			var r := int(NeutralData.prize(p.prize).get("research", 0))
			if r > 0:
				total += r
				names.append(prize_name(state, p))
	if total <= 0:
		return {}
	return {"key": PRIZE_KEY, "name": " and ".join(names) if names.size() <= 2 else "%d Noonmarks" % names.size(), "value": total,
		"note": "research from the Noonmarks you hold"}


## What owning `p`'s prize is worth a turn in gold, for the computer: its gold, and its research at `per_research` gold a point.
static func prize_worth(state: GameState, p: Province, per_research: float = 3.0) -> float:
	var row := NeutralData.prize(p.prize)
	if row.is_empty():
		return 0.0
	return float(row.gold) + (per_research * float(row.research) if AscensionRules.has_paths(state) else 0.0)


# --- the turn ------------------------------------------------------------------------------------------

## The capture phase's event for a prize province `faction_id` took this turn from `previous` ("" when it was neutral), or {}
## when `p` has no prize. `guard_fell`: its garrison stood there when the turn began.
static func prize_event(s: GameState, p: Province, faction_id: String, previous: String, army_ids: Array, guard_fell: bool) -> Dictionary:
	var row := NeutralData.prize(p.prize)
	if row.is_empty():
		return {}
	var who := TurnResolver._faction_name(s, faction_id)
	var name := prize_name(s, p)
	var text: String
	if guard_fell:
		text = "%s broke the %s at %s and hold %s." % [who, garrison_name(p), p.name, name]
	elif previous.is_empty():
		text = "%s took %s at %s." % [who, name, p.name]
	else:
		text = "%s took %s at %s from %s." % [who, name, p.name, TurnResolver._faction_name(s, previous)]
	text += " " + prize_line(s, p)
	return TurnResolver._event(PRIZE_TAKEN, "capture", [p.id], [faction_id] if previous.is_empty() else [faction_id, previous], army_ids, "prize",
		{"prize": p.prize, "name": name, "gold": int(row.gold), "research": int(row.research) if AscensionRules.has_paths(s) else 0,
			"first": previous.is_empty(), "guard": guard_fell, "turn": s.current_turn + 1}, text, PRIZE_CODEX)


## The turn's end for the garrisons that mend (see the traits above). Sorted by province id; appends "hold_mended" events.
static func step(s: GameState, events: Array) -> void:
	if not s.independents or not in_play(s):
		return
	var holds: Faction = s.find_faction(IndependentData.FACTION_ID)
	var types := {}
	for ut in holds.unit_types:
		types[ut.id] = ut
	for p in TurnResolver._sorted_provinces(s):
		if p.hold.is_empty() or not p.owner.is_empty():
			continue
		var g := s.garrison_at(p.id)
		if g == null:
			continue
		var rule := String(NeutralData.kind(p.hold).get("trait", ""))
		var healed := 0
		var returned := 0
		if rule == "lick" or rule == "stand_again":
			for u in g.units + ([g.commander] if g.commander != null else []):
				if u.current_hp < u.type.hp:
					u.current_hp = u.type.hp
					healed += 1
		if rule == "league" or rule == "stand_again":
			var missing: Array = roster(p)
			for u in g.units:
				missing.erase(u.type.id)
			var most: int = missing.size() if rule == "stand_again" else mini(NeutralData.LEAGUE_RETURNS, missing.size())
			for i in most:
				g.units.append(Unit.new(types[missing[i]], IndependentData.FACTION_ID))
				returned += 1
			if rule == "stand_again" and g.commander == null and NeutralData.has_captain(p.hold, p.income):
				g.commander = Unit.new(holds.commander_type, IndependentData.FACTION_ID)
				returned += 1
		if healed + returned == 0:
			continue
		var bits := []
		if returned > 0:
			bits.append("%d fallen %s" % [returned, "fighter returned" if returned == 1 else "fighters returned"])
		if healed > 0:
			bits.append("%d wounded %s whole again" % [healed, "is" if healed == 1 else "are"])
		var fighters := g.units.size() + (1 if g.commander != null else 0)
		events.append(TurnResolver._event(MENDED, "capture", [p.id], [], [g.id], rule,
			{"kind": p.hold, "healed": healed, "returned": returned, "fighters": fighters},
			"The %s at %s mended (%s): %s. %d stand there now." % [garrison_name(p), p.name, String(NeutralData.kind(p.hold).trait_name),
				" and ".join(bits), fighters], CODEX))
