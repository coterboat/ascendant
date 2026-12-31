class_name DeadRules
extends RefCounted
## The harvest designs of 12-22 (DeadData; docs/cloud-run-1222-harvest.md): how the Candlewake take soldiers from the fallen, in a game
## whose GameState.harvest names a DeadData row. In every other game nothing here runs and nothing here is saved.
##
## Two shapes. A rule with "per" raises at once, after each battle the Candlewake win (reap). A rule with "lie" leaves the dead on the
## land: GameState.dead is {province id: {"count", "until"}}, only provinces where some lie; `until` is the end clock (MarkRules.
## end_clock) at whose wake step they are gone. The turn then goes:
##   battles   after each one the living that fell lie in its province (after_battle), and `until` starts again
##   wake      after the marks' own step (so land that reaches the Wake-Line this turn already keeps its dead), before Wick (dead_step),
##             province by province in id order:
##               1. an army of the Candlewake that ends the turn there (without a battle, under a rule that is "quiet") raises up to raise_limit of them, into its lowest-numbered army
##                  there at its flame, as the Risen join (WickRules.raise);
##               2. otherwise an army of anyone else buries them all, if no battle was fought there this turn;
##               3. otherwise they rot when their time is up, except on the Candlewake's own Wake (keep_stage), where they keep.
## The dead are public, like terrain, owners and marks: anyone can see where the crows are.
##
## Event contracts (the harvest event is WickRules', with "left" the dead still lying there):
##   dead_lie      numbers {"province", "count" (new), "total"}: told to the Candlewake alone; everyone reads the map. "At Thornvale
##                 12 dead lie unburied."
##   dead_buried   numbers {"province", "count"}: its first faction buried them. Public.

const EVENT_TYPES := ["dead_lie", "dead_buried"]
const CODEX := "the_dead"
const KEYS := ["count", "until"]


## The DeadData row `state` plays, or {}.
static func rule(state: GameState) -> Dictionary:
	return DeadData.row(state.harvest) if state != null and not state.harvest.is_empty() else {}


static func on(state: GameState) -> bool:
	return not rule(state).is_empty()


## Whether the dead stay on the land in `state`.
static func lies(state: GameState) -> bool:
	return rule(state).has("lie")


## Whether Half-Death's own Harvest goes on beside this game's design.
static func beside(state: GameState) -> bool:
	return bool(rule(state).get("beside", false))


## How many dead lie in `province_id`.
static func count_at(state: GameState, province_id: String) -> int:
	return int(Dictionary(state.dead.get(province_id, {})).get("count", 0)) if state != null else 0


## The seated faction that raises the dead (it keeps a flame), or "".
static func raiser(state: GameState) -> String:
	for f in state.factions:
		if WickRules.has_wick(f.id):
			return f.id
	return ""


# --- after a battle -------------------------------------------------------------------------------------

## The living that stand in `armies`: every regular and commander that isn't the raiser's, a ruler's or summoned.
static func living(state: GameState, armies: Array) -> int:
	var who := raiser(state)
	var n := 0
	for a in armies:
		if a.owner == who:
			continue
		n += a.units.filter(func(u): return not u.type.summoned).size() + (1 if a.commander != null else 0)
	return n


## After a battle (TurnResolver._fight), `before` being living() of every side as it began and `destroyed` the armies it destroyed: the
## fallen lie where it was fought (a border battle's: the province its winner marches into), or rise at once, as the rule says.
static func after_battle(state: GameState, kind: String, province_ids: Array, sides: Dictionary, before: int, winner: String,
		destroyed: Array, events: Array) -> void:
	if not on(state) or province_ids.is_empty():
		return
	var standing := []
	for fid in sides:
		for a in sides[fid]:
			if not destroyed.has(a.id):
				standing.append(a)
	var fell := before - living(state, standing) + WaxRules.dropped(state, sides, destroyed)  # 12-31: and whatever dead the beaten carried
	if fell <= 0:
		return
	var pid := String(province_ids[0])
	if kind == "border" and province_ids.size() > 1 and not standing.is_empty() and standing[0].location == pid:
		pid = String(province_ids[1])
	if lies(state):
		_lay(state, pid, fell, events)
	elif winner == raiser(state) and (not bool(rule(state).get("abroad", false)) or _beat_a_rival_abroad(state, pid, sides, winner)):
		_reap(state, pid, fell, standing, events)


## Whether `winner` beat another player (not only a Free Hold) in a province it doesn't own.
static func _beat_a_rival_abroad(state: GameState, province_id: String, sides: Dictionary, winner: String) -> bool:
	return state.find_province(province_id).owner != winner and sides.keys().any(func(fid): return fid != winner and fid != IndependentData.FACTION_ID)


static func _lay(state: GameState, province_id: String, fell: int, events: Array) -> void:
	var total := count_at(state, province_id) + fell
	state.dead[province_id] = {"count": total, "until": MarkRules.end_clock(state) + int(rule(state).lie)}
	events.append(_dead_event(state, "dead_lie", "battles", raiser(state), province_id, {"province": province_id, "count": fell, "total": total}))


## A rule with "per": one rises for every "per" dead (fewer where Half-Death fought), into the lowest-numbered army that won.
static func _reap(state: GameState, province_id: String, fell: int, standing: Array, events: Array) -> void:
	var fid := raiser(state)
	var joins := standing.filter(func(a): return WickRules.carries_flame(a) and state.find_army(a.id) != null)
	var led := not beside(state) and standing.any(func(a): return a.ruler != null) and _harvests(state, fid)
	var per := int(rule(state).per)
	if led:
		per = int(Array(rule(state).ruler_per)[_rank(state, fid) - 1])
	var count := fell / per
	if led:
		count += AscensionRules.effect_int(state, fid, "harvest_bonus")
	_raise(state, fid, province_id, count, joins, "battles", events)


# --- the wake phase --------------------------------------------------------------------------------------

## The dead's part of the wake phase (TurnResolver.resolve, after MarkRules.wake_step): raised, buried or rotted, as the class says.
## `price`: what each costs, body_cost of the board the turn began on (the one the orders were given on), or -1 to read it off `state`.
static func dead_step(state: GameState, events: Array, price: int = -1) -> void:
	if not lies(state) or state.dead.is_empty():
		return
	var fought := {}
	for e in events:
		if WickRules.BATTLE_TYPES.has(String(e.get("type", ""))):
			for pid in e.get("provinces", []):
				fought[String(pid)] = true
	var fid := raiser(state)
	var each := price if price >= 0 else body_cost(state)
	var e_clock := MarkRules.end_clock(state)
	var pids := state.dead.keys()
	pids.sort()
	for pid in pids:
		var pile: Dictionary = state.dead[pid]
		var here := state.armies.filter(func(a): return a.location == pid)
		var ours := here.filter(func(a): return a.owner == fid)
		var quiet: bool = not fought.has(pid) or not bool(rule(state).get("quiet", false))
		var carrying := WaxRules.haulers(state, ours)  # 12-31: those told to carry them home take theirs first, and raise none
		if not carrying.is_empty() and quiet:
			carrying.sort_custom(func(a, b): return a.id < b.id)
			pile.count = int(pile.count) - WaxRules.load_up(state, String(pid), int(pile.count), carrying, events)
		var raising := ours.filter(func(a): return not carrying.has(a))
		if not raising.is_empty() and quiet:
			var count := mini(int(pile.count), raise_limit(state, String(pid), "", fighters_in(raising)))
			if each > 0:  # paid as they rise, after the turn's recruits
				count = mini(count, state.find_faction(fid).gold / each)
				state.find_faction(fid).gold -= count * each
			pile.count = int(pile.count) - count
			_raise(state, fid, String(pid), count, raising.filter(func(a): return WickRules.carries_flame(a)), MarkRules.PHASE, events, each)
		elif ours.is_empty() and not here.is_empty() and not fought.has(pid):
			var who := String(here[0].owner)
			events.append(_dead_event(state, "dead_buried", MarkRules.PHASE, who, String(pid), {"province": pid, "count": int(pile.count)}))
			pile.count = 0
		if int(pile.count) <= 0 or (e_clock >= int(pile.until) and not keeps(state, String(pid), e_clock)):
			state.dead.erase(pid)


## Whether the dead of `province_id` keep for good on end clock `e`: the raiser's own mark there stands at the rule's keep_stage.
static func keeps(state: GameState, province_id: String, e: int) -> bool:
	var fid := raiser(state)
	var mark: Dictionary = Dictionary(state.marks.get(province_id, {})).get("mark", {})
	var need := MarkData.stage_index(fid, String(rule(state).get("keep_stage", "")))
	return need > 0 and String(mark.get("faction", "")) == fid and MarkRules.stage_at(state, province_id, e) >= need


## The fighters in `armies` that count for "hands": units that aren't summoned, commanders and the ruler.
static func fighters_in(armies: Array) -> int:
	return armies.reduce(func(n, a): return n + a.units.filter(func(u): return not u.type.summoned).size() + (1 if a.commander != null else 0) \
		+ (1 if a.ruler != null else 0), 0)


## How many of `count` that rise together rise as the rule's second unit ("second"), 0 under a rule without one.
static func seconds_of(state: GameState, count: int) -> int:
	var every := int(Dictionary(rule(state).get("second", {})).get("every", 0))
	return count / every if every > 0 else 0


## What rose or was buried in the turn whose report the viewer reads, for the board's marks (DeadChip.make_news): {province id: {"rose": n}
## or {"buried": n}}. Only what the viewer's own report says (a rival's raise in clear sight, a burial, which is public).
static func news(events: Array) -> Dictionary:
	var out := {}
	for e in events:
		var n: Dictionary = e.get("numbers", {})
		var pids: Array = e.get("provinces", [])
		if pids.is_empty() or int(n.get("count", 0)) <= 0:
			continue
		if (String(e.type) == "harvest" and n.has("left")) or (String(e.type) == "risen_seen" and String(n.get("how", "")) == "harvest"):
			out[String(pids[0])] = {"rose": int(n.count)}
		elif String(e.type) == "dead_buried":
			out[String(pids[0])] = {"buried": int(n.count)}
	return out


## The Plan's lines about the dead under `orders`: what rises at the end of this turn and what it costs, in province order, and the dead
## an army of ours marches away from. `gold` is what is left after the recruits; -1 when it isn't known. "" where there is nothing to say.
static func plan_words(state: GameState, faction_id: String, orders: Array, gold: int = -1) -> String:
	if not lies(state) or state.dead.is_empty() or faction_id != raiser(state):
		return ""
	var board := MusterRules.project(state, faction_id, orders) if MusterRules.has_musters(orders) else state  # a split comes before the march: who stays is what it left
	var ends := {}
	var starts := {}
	for a in board.armies:
		if a.owner == faction_id:
			ends[a.id] = a.location
			starts[a.location] = true
	for o in orders:
		if o is MoveOrder and ends.has(o.army_id):
			ends[o.army_id] = o.to
	var here := ends.values()
	var rise := []
	var left := []
	var cost := 0
	var pids := state.dead.keys()
	pids.sort()
	for pid in pids:
		var n := count_at(state, String(pid))
		if here.has(pid):
			var staying := board.armies.filter(func(a): return ends.get(a.id, "") == pid)
			var up := mini(n, raise_limit(state, String(pid), "" if not staying.any(func(a): return a.ruler != null) else String(pid), fighters_in(staying)))
			cost += up * body_cost(state)
			rise.append("%d at %s" % [up, TurnResolver._province_name(state, String(pid))])
		elif starts.has(pid):
			left.append("%d at %s" % [n, TurnResolver._province_name(state, String(pid))])
	var out := ""
	if not rise.is_empty():
		out = "The dead rise if no battle is fought there: %s%s." % [RulerRules._and_list(rise), (", for %d gold" % cost + (" (%d each, host of %d)" % [body_cost(state), host(state)] if rule(state).has("dear") else "")) if cost > 0 else ""]
		if gold >= 0 and cost > gold:
			out += " Your %d gold raises only %d." % [gold, gold / body_cost(state)]
		elif gold >= 0 and cost > 0:
			out += " That comes off the gold above."
	if not left.is_empty():
		out += "%sYour armies march away from the dead: %s." % [" " if not out.is_empty() else "", RulerRules._and_list(left)]
	return out


## The gold each of the dead costs as it rises (0: free): the rule's "cost", and under one with "dear" one more for every so many fighters
## the raiser has. A turn's price is read off the board it begins on, so what the Plan says is what is paid.
static func body_cost(state: GameState) -> int:
	var dear := int(rule(state).get("dear", 0))
	return int(rule(state).get("cost", 0)) + (host(state) / dear if dear > 0 else 0)


## The fighters in all the raiser's armies.
static func host(state: GameState) -> int:
	var fid := raiser(state)
	return fighters_in(state.armies.filter(func(a): return a.owner == fid))


## How the price grows, for the words: "" under a rule whose price doesn't.
static func _dear_words(r: Dictionary, whose: String) -> String:
	return "" if int(r.get("dear", 0)) <= 0 else ", and 1 more for every %d fighters in all %s armies" % [int(r.dear), whose]


## How many of the dead rise in `province_id` in one turn where an army of the raiser ends it: the rule's "raise", more where its living
## ruler with Harvest stands (by its ability rank), `fighters` those who end the turn there (-1: enough of them), Tallow Levy's ("levy"), and the Swelling's (§6.3). `ruler_at` moves the ruler for a forecast.
static func raise_limit(state: GameState, province_id: String, ruler_at: String = "", fighters: int = -1) -> int:
	var fid := raiser(state)
	var each := int(rule(state).get("raise", 0))
	if fighters >= 0 and bool(rule(state).get("hands", false)):
		each = mini(each, fighters)  # one for every fighter who stays
	var out := each + AscensionRules.effect_int(state, fid, "harvest_bonus")
	if RulerRules.has_mandate(state, fid, "tallow_levy"):
		out += int(rule(state).get("levy", 0))
	if _harvests(state, fid):
		var army := RulerRules.ruler_army(state, fid)
		if army != null and (ruler_at if not ruler_at.is_empty() else army.location) == province_id:
			out += int(Array(rule(state).get("ruler_raise", [0, 0, 0, 0]))[_rank(state, fid) - 1])
	return out


## Whether `fid`'s living ruler has Harvest (Half-Death).
static func _harvests(state: GameState, fid: String) -> bool:
	return RulerRules.ruler_alive(state, fid) and String(RulerRules.ruler_data(state.find_faction(fid).ruler_type).get("ability", "")) == "harvest"


static func _rank(state: GameState, fid: String) -> int:
	return RulerRules.ability_rank(state.find_faction(fid).kept_power)


static func _raise(state: GameState, fid: String, province_id: String, count: int, joins: Array, phase: String, events: Array, each: int = 0) -> void:
	var ut := TurnResolver.recruitable_type(state.find_faction(fid), String(rule(state).unit))
	if ut == null or count <= 0:
		return
	var others := seconds_of(state, count)
	var raised := WickRules.raise(state, fid, ut, count - others, province_id, joins)
	if others > 0:
		WickRules.raise(state, fid, TurnResolver.recruitable_type(state.find_faction(fid), String(rule(state).second.unit)), others, province_id, [raised.army])
	var e := WickRules.harvest_event(state, raised.army, ut.id, count, bool(raised.joined))
	e.phase = phase
	e.numbers["left"] = count_at(state, province_id)
	if each > 0:
		e.numbers["gold"] = count * each
	if others > 0:
		e.numbers["second"] = others
	e.codex = CODEX
	e.text = WickRules.event_sentence(state, e)
	events.append(e)


# --- what gold can't buy ---------------------------------------------------------------------------------

## Why `faction_id` can't recruit `ut` for gold under this game's rule (TurnResolver.check_recruit), or "".
static func no_buy_reason(state: GameState, faction_id: String, ut: UnitType) -> String:
	if ut == null or not on(state) or not Array(rule(state).get("no_buy", [])).has(ut.id) or faction_id != raiser(state):
		return ""
	var second: Dictionary = rule(state).get("second", {})
	if ut.id == String(second.get("unit", "")):
		return "%s can't be recruited: they only rise, one in every %d of the dead that rise together." % [ut.name, int(second.every)]
	return "%s can't be recruited: they only rise, where the dead lie unburied and from Deep Wake." % ut.name


## The turns the dead of `province_id` still lie there, this one counted, or 0 where they keep (or none lie).
static func turns_left(state: GameState, province_id: String) -> int:
	if count_at(state, province_id) <= 0 or keeps(state, province_id, MarkRules.end_clock(state)):
		return 0
	return maxi(1, int(state.dead[province_id].until) - MarkRules.end_clock(state) + 1)


# --- the words -------------------------------------------------------------------------------------------

## The province card's and the tooltip's line on the dead of `province_id` as `viewer` reads it: "" where none lie.
static func province_text(state: GameState, province_id: String, viewer: String = "") -> String:
	var n := count_at(state, province_id)
	if n <= 0:
		return ""
	var fid := raiser(state)
	var left := turns_left(state, province_id)
	var line := "%d dead lie unburied here" % n
	line += "; they are gone in %s." % MarkRules._turns(left) if left > 0 else ", and in %s Wake they keep." % ("your" if viewer == fid else "the")
	if viewer == fid:
		line += " An army of yours that ends %s here raises up to %d of them%s%s." % ["a turn without a battle" if bool(rule(state).get("quiet", false)) else "its turn",
			raise_limit(state, province_id), ", one for each fighter who stays" if bool(rule(state).get("hands", false)) else "", (", for %d gold each" % body_cost(state)) if body_cost(state) > 0 else ""]
	else:
		line += " The Candlewake raise them by ending a turn here. An army of %s that ends a turn here without a battle buries them all." % (
			"yours" if not viewer.is_empty() else "anyone else")
	return line


## The primer's line on the design `state` plays: for the Candlewake's own player (`own`), or for whoever faces them.
static func primer_text(state: GameState, own: bool) -> String:
	var r := rule(state)
	if bool(r.get("abroad", false)):
		return "every battle %s against a rival on land %s raises Wickwardens from the dead, one for every %d." % ["you win" if own else "they win", "you don't own" if own else "they don't own", int(r.per)]
	if not r.has("lie"):
		return "every battle %s raises Wickwardens from the enemy dead, more where Half-Death fights." % ("you win" if own else "they win")
	if own:
		return "the fallen of every battle, anyone's, lie on the map (the crows). End a turn there%s and up to %d rise into your army%s, one for each fighter who stays; an enemy who ends a turn there buries them. %sThey are gone in %d turns%s." % [
			" with no battle" if bool(r.get("quiet", false)) else "", int(r.raise), " (more where Half-Death stands)" if _harvests(state, raiser(state)) else "",
			"Each costs %d gold%s. " % ([int(r.cost), _dear_words(r, "your")]) if body_cost(state) > 0 else "", int(r.lie), ", but on your Wake they keep" if r.has("keep_stage") else ""]
	return "the fallen of every battle lie on the map (the crows), and an army of theirs that ends a turn there raises them. End a turn there yourself, with no battle, and you bury them all."


## What an army of `faction_id` ending its turn at `province_id` does with the dead there, for the orders forecast and the move preview
## (WickRules.forecast_line): " 12 dead lie at Thornvale: 3 of them rise into your army there at the end of the turn, and 9 are left." ""
## where none lie.
static func forecast_words(state: GameState, faction_id: String, province_id: String, army: Army = null) -> String:
	var n := count_at(state, province_id)
	if n <= 0 or faction_id != raiser(state):
		return ""
	if army != null and army.hauling:  # 12-31
		return " %d dead lie at %s: it takes up %d of them at the end of the turn if no battle is fought there." % [n, TurnResolver._province_name(state, province_id),
			clampi(WaxRules.load_cap(state, army) - army.bodies, 0, n)]
	var with_army := [] if army == null else state.armies.filter(func(a): return a == army or (a.owner == faction_id and a.location == province_id))
	var rise := mini(n, raise_limit(state, province_id, "", fighters_in(with_army) if army != null else -1))
	return " %d dead lie at %s: %d of them rise into your army there at the end of the turn%s%s%s." % [n, TurnResolver._province_name(state, province_id),
		rise, " if no battle is fought there" if bool(rule(state).get("quiet", false)) else "",
		(", for %d gold if you still have it" % (rise * body_cost(state))) if body_cost(state) > 0 else "", ", and %d are left" % (n - rise) if n > rise else ""]


## The army card's sentence for an army that stands among the dead: " If it stays here: 4 of the 12 dead rise into it, for 16 gold." ""
## where none lie.
static func stay_words(state: GameState, army: Army) -> String:
	var n := count_at(state, army.location)
	if n <= 0 or army.owner != raiser(state):
		return ""
	if army.hauling:  # 12-31
		return " If it stays here with no battle: it takes up %d of the %d dead." % [clampi(WaxRules.load_cap(state, army) - army.bodies, 0, n), n]
	var rise := mini(n, raise_limit(state, army.location, "", fighters_in(state.armies.filter(func(a): return a.owner == army.owner and a.location == army.location))))
	return " If it stays here with no battle: %d of the %d dead rise%s." % [rise, n, ", for %d gold" % (rise * body_cost(state)) if body_cost(state) > 0 else ""]


## The codex entry `id` as a game playing design `rule_id` reads it, or "" where the design changes nothing in it (RulesCodex.text_for).
## Every number is the row's.
static func codex_text(rule_id: String, id: String) -> String:
	var r := DeadData.row(rule_id)
	if r.is_empty():
		return ""
	var more: Array = r.get("ruler_raise", [])
	match id:
		"the_dead":
			if bool(r.get("beside", false)):
				return "%s: %s One rises for every %d enemy dead, and joins the army that won, at its flame. A battle on the Candlewake's own land raises none, nor does one against only a Free Hold. Their own fallen, rulers and summoned creatures leave no body." % [
					RulerRules._cap(String(r.name)), String(r.short), int(r.per)]
			if not r.has("lie"):
				return "%s: %s One rises for every %d enemy dead, or for every %d where Half-Death fought (every %d with 6 or more kept power)." % [
					RulerRules._cap(String(r.name)), String(r.short), int(r.per), int(r.ruler_per[0]), int(r.ruler_per[3])]
			return "The living that fall in a battle, whoever fought it, lie unburied in the province where they fell. The map shows how many (the crows), and everyone sees them." \
				+ " A Candlewake army that ends its turn there raises up to %d of them a turn as Wickwardens, %d to %d where Half-Death stands: they join its lowest-numbered army there at its flame, %s." % [
					int(r.raise), int(r.raise) + int(more[0]), int(r.raise) + int(more[3]),
					"but not in a turn with a battle there" if bool(r.get("quiet", false)) else "in the turn of the battle too"] \
				+ (" Of these, no more than one for every fighter who stays there: a lone scout raises one." if bool(r.get("hands", false)) else "") \
				+ " An army of anyone else that ends its turn there without a battle buries them all. In the open they are gone after %d turns, and a new battle there starts the count again%s." % [int(r.lie),
					"; on the Candlewake's own Wake, from the Wake-Line on, they keep" if r.has("keep_stage") else ", on the Candlewake's own land too"] \
				+ (" One in every %d that rise together rises as %s." % [int(r.second.every), _type_name(String(r.second.unit))] if r.has("second") else "") \
				+ (" Each one that rises costs %d gold%s, paid at the end of the turn from what is left after recruiting: with no gold left, none rise." % [int(r.cost), _dear_words(r, "their")] if int(r.get("cost", 0)) > 0 else "") \
				+ " The Candlewake's own fallen are spent wax and leave no body; nor do rulers or summoned creatures." \
				+ (" The Candlewake can't recruit Wickwardens%s for gold: they only rise." % (" or Gleaners" if Array(r.no_buy).size() > 1 else "") if r.has("no_buy") else "")
		"fighting_the_candlewake":  # the page for whoever faces them: its one sentence about today's Harvest gives way to the rule in play
			var page := String(RulesCodex.ENTRIES[id].text)
			return page.replace(RulesCodex.FIGHT_HARVEST, (RulesCodex.FIGHT_HARVEST if bool(r.get("beside", false)) else ".") + " And don't leave them the dead: %s See The unburied." % (
				"the fallen of every battle lie on the map, and an army of theirs that ends a quiet turn there raises them. End a turn there yourself, with no battle, and you bury them all." \
				if r.has("lie") else "every battle they win on land they don't own raises more of them from your fallen." if bool(r.get("abroad", false)) else "every battle they win raises more of them from your fallen."))
		"mandate_tallow_levy":
			return "" if levy_text(rule_id).is_empty() else "Candlewake mandate, 3 power. %s" % levy_text(rule_id)
		"ability_harvest":
			if bool(r.get("beside", false)):
				return ""  # Half-Death's Harvest is the game's own
			if r.has("lie"):
				return "Half-Death's province ability. Where Half-Death ends its turn, more of the dead that lie there rise: %d to %d more a turn, by its ability rank, on top of the %d any army of theirs raises. See The unburied." % [
					int(more[0]), int(more[3]), int(r.raise)]
			return "Half-Death's province ability. In a battle Half-Death fought and won, one of the dead rises for every %d enemy fallen (every %d with 6 or more kept power), instead of one for every %d." % [
				int(r.ruler_per[0]), int(r.ruler_per[3]), int(r.per)]
	return ""


## Tallow Levy's effect in words under design `rule_id` (RulerRules.mandate_data, display only), or "" where it keeps the game's own.
static func levy_text(rule_id: String) -> String:
	var n := int(DeadData.row(rule_id).get("levy", 0))
	return "" if n <= 0 else "%d more of the unburied dead rise%s where an army of yours raises them each turn (Wickwardens can't be bought in this game)." % [n,
		"s" if n == 1 else ""]


## Half-Death's ability in words under design `rule_id` at ability rank `rank` (RulerRules.ability_text and ability_short): {"text",
## "short"}, or {} where the design leaves the game's own words.
static func ability_words(rule_id: String, ruler_name: String, rank: int) -> Dictionary:
	var r := DeadData.row(rule_id)
	if r.is_empty() or bool(r.get("beside", false)):
		return {}
	if r.has("lie"):
		var more := int(r.ruler_raise[rank - 1])
		return {"short": "+%d of the dead rise" % more, "text": "Where %s ends its turn, %d more of the unburied dead rise as Wickwardens: %d in all, not %d." % [
			ruler_name, more, int(r.raise) + more, int(r.raise)]}
	var per := int(r.ruler_per[rank - 1])
	return {"short": "1 risen for every %d dead" % per if per > 1 else "every enemy dead rises",
		"text": "When %s wins a battle it fought in, one Wickwarden rises for every %s enemy dead, not one for every %d." % [ruler_name,
			str(per) if per > 1 else "single", int(r.per)]}


static func _dead_event(state: GameState, type: String, phase: String, faction_id: String, province_id: String, numbers: Dictionary) -> Dictionary:
	var e := {"type": type, "phase": phase, "provinces": [province_id], "factions": [faction_id], "armies": [], "cause": "",
		"numbers": numbers, "codex": CODEX}
	e["text"] = event_sentence(state, e)
	return e


static func event_sentence(state: GameState, e: Dictionary) -> String:
	var n: Dictionary = e.get("numbers", {})
	var where := TurnResolver._province_name(state, String(n.get("province", "")))
	var count := int(n.get("count", 0))
	match String(e.get("type", "")):
		"dead_lie":
			var total := int(n.get("total", count))
			return "At %s %d dead lie unburied%s." % [where, total, "" if total == count else " (%d of them new)" % count]
		"dead_buried":
			var who := TurnResolver._the_name(state, String(Array(e.get("factions", [""])).front()))
			return "%s buried the %d dead of %s." % [RulerRules._cap(who), count, where]
	return String(e.get("text", ""))


## The name of roster unit `type_id` in the data's rows, for texts that have no game to read.
static func _type_name(type_id: String) -> String:
	for f in FactionData.rows():
		for u in f.unit_types:
			if String(u.id) == type_id:
				return String(u.name)
	return type_id


# --- saving ----------------------------------------------------------------------------------------------

## A copy of `dead` in its saved form: whole numbers, in province id order.
static func dead_copy(dead: Dictionary) -> Dictionary:
	var out := {}
	var pids := dead.keys()
	pids.sort()
	for pid in pids:
		var pile = dead[pid]
		if not (pile is Dictionary):
			out[String(pid)] = pile  # kept as it is, so validate can name it
			continue
		var c := {}
		for key in pile:
			c[String(key)] = Serial.to_int(pile[key]) if pile[key] is int or pile[key] is float else pile[key]
		out[String(pid)] = c
	return out


## Checks GameState.harvest and GameState.dead (GameState.validate). Plain reasons in `errors`.
static func validate(state: GameState, errors = null) -> bool:
	var ok := true
	if not state.harvest.is_empty() and (not on(state) or raiser(state).is_empty()):
		_report(errors, "This game's harvest rule is '%s', but %s." % [state.harvest,
			"there is no such rule" if not on(state) else "no faction in it raises the dead"])
		ok = false
	if not state.dead.is_empty() and not lies(state):
		_report(errors, "This game has dead lying on the land, but its rules leave none there.")
		return false
	for pid in state.dead:
		var pile = state.dead[pid]
		if state.find_province(String(pid)) == null:
			_report(errors, "The dead at '%s' lie in a province that is not on this map." % pid)
			ok = false
		elif not (pile is Dictionary) or pile.size() != KEYS.size() or not KEYS.all(func(k): return pile.get(k) is int) or int(pile.count) <= 0:
			_report(errors, "The dead at '%s' should be a count above 0 and the turn they are gone." % pid)
			ok = false
	return ok


static func _report(errors, msg: String) -> void:
	if errors is Array:
		errors.append(msg)
	else:
		push_error(msg)
