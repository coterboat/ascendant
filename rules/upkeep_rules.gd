class_name UpkeepRules
## Upkeep (12-23): what an army costs each turn. The owner, after playing: "It's pretty obvious you can snowball really hard if you start taking
## territory", and then "it's also fun to snowball... Stomping people is fun... just make it feel not brokenly easy". So growth keeps paying,
## each step a little less, and a small army is free.
##
## OFF by default; the New game screen's "Upkeep" picker turns it on. THE RULE is a string kept in GameState.upkeep ("" none: every game from before it, and `-- --upkeep=off`), so that a save plays on as it began:
##   "curve:FREE:STEP:RATE"  the first FREE fighters are free. The next STEP of them cost RATE gold a turn for the lot, the STEP after that
##                           2 x RATE, then 3 x RATE, and so on
##   "worth:FREE:STEP:RATE"  the same curve, but over what the armies cost to hire instead of how many they are. By heads it fell twice as hard on a
##                           faction of many cheap soldiers: the Candlewake won 2 and 1 of 30 games on Highnoon under the steeper curves, 9 without
##   "flat:FREE:PER"         1 gold a turn for every PER fighters past FREE
##   "land:HOME:EACH:PER"    HOME fighters are free and EACH more for every province you own; 1 gold a turn for every PER past that
##
## WHO COUNTS: units and commanders in the faction's armies. Not rulers, not summoned creatures, not siege engines, not what isn't in an army (a province's
## levy). The Free Holds pay nothing. It is taken from the turn's income in the income phase, after recruits, and never more than that income: the
## treasury is never touched, nobody deserts, and a faction that can't pay simply earns nothing that turn.

const NONE := ""
const DEFAULT := ""  # what a new game starts with: off until the owner picks it
const TRIAL := "worth:400:150:1"  # what "on" means (New game's "Upkeep: on", `-- --upkeep=on`): the gentlest curve tried, docs/cloud-run-1222-harvest.md
const CODEX := "upkeep"
const NEXT := 5  # how many more a screen's line asks about
const KEY := "upkeep"  # its line in TurnResolver.income_of's modifiers (negative)
const KINDS := {"curve": 3, "worth": 3, "flat": 2, "land": 3}


## `rules` as GameState.upkeep keeps it ("off" and "" are none, "on" is TRIAL), or null when it is no rule of this game.
static func parse(rules: String):
	if rules.is_empty() or rules == "off":
		return NONE
	if rules == "on":
		return TRIAL
	var p := rules.split(":")
	if not KINDS.has(p[0]) or p.size() != int(KINDS[p[0]]) + 1:
		return null
	for i in range(1, p.size()):
		if not p[i].is_valid_int() or int(p[i]) < (0 if i == 1 else 1):
			return null
	return rules


static func on(state: GameState) -> bool:
	return state != null and not state.upkeep.is_empty()


## Whether this game's rule weighs armies by what they cost to hire.
static func by_worth(state: GameState) -> bool:
	return on(state) and state.upkeep.begins_with("worth:")


## What one more fighter of type `ut` adds to size(): its hire price (its type's, before any discount), or 1.
static func weight(state: GameState, ut: UnitType) -> int:
	return ut.cost if by_worth(state) else 1


## How big the armies of `faction_id` are, as this game's rule counts: their worth in gold, or their fighters.
static func size(state: GameState, faction_id: String) -> int:
	if not by_worth(state):
		return fighters(state, faction_id)
	var n := 0
	for a in state.armies:
		if a.owner == faction_id:
			for u in a.units + ([a.commander] if a.commander != null else []):
				n += 0 if u.type.summoned else u.type.cost
	return n


## The fighters of `faction_id` that count.
static func fighters(state: GameState, faction_id: String) -> int:
	var n := 0
	for a in state.armies:
		if a.owner == faction_id:
			n += a.units.filter(func(u): return not u.type.summoned).size() + (1 if a.commander != null else 0)
	return n


## The size `faction_id` keeps for nothing (fighters, or gold of worth: size()).
static func allowance(state: GameState, faction_id: String) -> int:
	if not on(state):
		return 0
	var p := state.upkeep.split(":")
	return int(p[1]) + (int(p[2]) * state.provinces.filter(func(q): return q.owner == faction_id).size() if p[0] == "land" else 0)


## What armies of size `n` cost a turn, before the cap at the income.
static func cost(state: GameState, faction_id: String, n: int) -> int:
	if not on(state):
		return 0
	var p := state.upkeep.split(":")
	var over := maxi(0, n - allowance(state, faction_id))
	if p[0] == "curve" or p[0] == "worth":
		var step := int(p[2])
		var whole := over / step
		return int(p[3]) * (whole * (whole + 1) / 2) + int(p[3]) * (whole + 1) * (over % step) / step
	return over / int(p[p.size() - 1])


## Everything a screen needs to say about `faction_id`'s upkeep this turn: {"size" (size(), `extra` included), "free", "unit" ("gold of soldiers" or
## "fighters": what size and free count), "fighters", "due" (what they cost), "paid" (no more than `income`), "income" (before upkeep), "more" (what `adding`
## more would add to "due"), "text" (a sentence)}. `extra` is the size on its way (queued recruits: the sum of their weight()), `adding` the size asked about
## (one unit: weight(state, its type)).
static func forecast(state: GameState, faction_id: String, extra: int = 0, adding: int = 1) -> Dictionary:
	var n := size(state, faction_id) + extra
	var gross := int(TurnResolver.income_of(state, faction_id, {}, extra).gross)
	var due := cost(state, faction_id, n)
	var out := {"size": n, "free": allowance(state, faction_id), "unit": "gold of soldiers" if by_worth(state) else "fighters", "fighters": fighters(state, faction_id),
		"due": due, "paid": mini(due, gross), "income": gross, "more": cost(state, faction_id, n + adding) - due, "text": ""}
	if not on(state):
		return out
	if due <= 0:
		out.text = "Your armies are small enough to cost nothing (%d of %d %s)." % [n, out.free, out.unit]
	else:
		out.text = "Your armies, %d %s with %d free, cost %d gold a turn." % [n, out.unit, out.free, due]
		if due > gross:
			out.text += " That is more than you earn, so this turn brings no gold. Nobody deserts, and your treasury is untouched."
	return out


## One line for a screen: "Keeping your armies: 6 gold a turn; 5 more Knights make it 8." "" in a game without upkeep. `extra` as forecast()'s, `next` the
## unit type to name (null for none): five of them, as one alone seldom moves a whole gold and the recruit rows have a +5.
static func line(state: GameState, faction_id: String, extra: int = 0, next: UnitType = null) -> String:
	if not on(state):
		return ""
	var f := forecast(state, faction_id, extra, 0 if next == null else NEXT * weight(state, next))
	var out := "Keeping your armies: %s" % ("%d gold a turn" % int(f.due) if int(f.due) > 0 else "free")
	if next != null:
		out += "; %d more %s %s" % [NEXT, next.name, "make it %d" % (int(f.due) + int(f.more)) if int(f.more) > 0 else "add nothing"]
	return out + "."


## The type a screen names as "5 more": the dearest fighter of `types` that `faction_id` could recruit at its capital now but for the
## gold (no mage before its spell, no candlebeast it can't pour). Null when there is none.
static func dearest(state: GameState, faction_id: String, types: Array) -> UnitType:
	var home: String = state.find_faction(faction_id).capital
	var best: UnitType = null
	for ut in types:
		if ut.summoned or ut.is_commander or ut.is_ruler or SiegeRules.is_engine(ut) or (best != null and ut.cost <= best.cost):
			continue
		if (not MagicRules.is_mage(ut) or MagicRules.knows_a_spell(state, faction_id)) and MarkRules.pour_reason(state, faction_id, ut, home).is_empty():
			best = ut
	return best


## The rule in one line.
static func rule_text(rules: String) -> String:
	var p := rules.split(":")
	match p[0]:
		"curve":
			return "Your first %s fighters are free. The next %s cost %s gold a turn, the %s after that %d, then %d, and so on." % [p[1], p[2], p[3], p[2], 2 * int(p[3]), 3 * int(p[3])]
		"worth":
			return "The first %s gold's worth of soldiers cost nothing to keep. The next %s gold's worth cost %s gold a turn, the %s after that %d, then %d, and so on." % [
				p[1], p[2], p[3], p[2], 2 * int(p[3]), 3 * int(p[3])]
		"flat":
			return "Every %s fighters past your first %s cost 1 gold a turn." % [p[2], p[1]]
		"land":
			return "You keep %s fighters for nothing, and %s more for every province you own. Every %s past that cost 1 gold a turn." % [p[1], p[2], p[3]]
	return ""
