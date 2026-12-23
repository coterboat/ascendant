class_name UpkeepRules
## Upkeep (12-23): what an army costs each turn. The owner, after playing: "It's pretty obvious you can snowball really hard if you start taking
## territory", and then "it's also fun to snowball... Stomping people is fun... just make it feel not brokenly easy". So growth keeps paying,
## each step a little less, and a small army is free.
##
## THE RULE is a string kept in GameState.upkeep ("" none: every game from before it, and `-- --upkeep=off`), so that a save plays on as it began:
##   "curve:FREE:STEP:RATE"  the first FREE fighters are free. The next STEP of them cost RATE gold a turn for the lot, the STEP after that
##                           2 x RATE, then 3 x RATE, and so on
##   "flat:FREE:PER"         1 gold a turn for every PER fighters past FREE
##   "land:HOME:EACH:PER"    HOME fighters are free and EACH more for every province you own; 1 gold a turn for every PER past that
##
## WHO COUNTS: units and commanders in the faction's armies. Not rulers, not summoned creatures, not siege engines, not what isn't in an army (a province's
## levy). The Free Holds pay nothing. It is taken from the turn's income in the income phase, after recruits, and never more than that income: the
## treasury is never touched, nobody deserts, and a faction that can't pay simply earns nothing that turn.

const NONE := ""
const DEFAULT := ""
const CODEX := "upkeep"
const KEY := "upkeep"  # its line in TurnResolver.income_of's modifiers (negative)
const KINDS := {"curve": 3, "flat": 2, "land": 3}


## `rules` as GameState.upkeep keeps it ("off" and "" are none), or null when it is no rule of this game.
static func parse(rules: String):
	if rules.is_empty() or rules == "off":
		return NONE
	var p := rules.split(":")
	if not KINDS.has(p[0]) or p.size() != int(KINDS[p[0]]) + 1:
		return null
	for i in range(1, p.size()):
		if not p[i].is_valid_int() or int(p[i]) < (0 if i == 1 else 1):
			return null
	return rules


static func on(state: GameState) -> bool:
	return state != null and not state.upkeep.is_empty()


## The fighters of `faction_id` that count.
static func fighters(state: GameState, faction_id: String) -> int:
	var n := 0
	for a in state.armies:
		if a.owner == faction_id:
			n += a.units.filter(func(u): return not u.type.summoned).size() + (1 if a.commander != null else 0)
	return n


## The fighters `faction_id` keeps for nothing.
static func allowance(state: GameState, faction_id: String) -> int:
	if not on(state):
		return 0
	var p := state.upkeep.split(":")
	return int(p[1]) + (int(p[2]) * state.provinces.filter(func(q): return q.owner == faction_id).size() if p[0] == "land" else 0)


## What `n` fighters cost a turn, before the cap at the income.
static func cost(state: GameState, faction_id: String, n: int) -> int:
	if not on(state):
		return 0
	var p := state.upkeep.split(":")
	var over := maxi(0, n - allowance(state, faction_id))
	if p[0] == "curve":
		var step := int(p[2])
		var whole := over / step
		return int(p[3]) * (whole * (whole + 1) / 2) + int(p[3]) * (whole + 1) * (over % step) / step
	return over / int(p[p.size() - 1])


## Everything a screen needs to say about `faction_id`'s upkeep this turn: {"fighters", "free", "due" (what they cost), "paid" (no more than `income`),
## "income" (before upkeep), "more" (what `adding` more fighters would add to "due"), "text" (a sentence)}. `extra`: fighters on their way (queued recruits).
static func forecast(state: GameState, faction_id: String, extra: int = 0, adding: int = 1) -> Dictionary:
	var n := fighters(state, faction_id) + extra
	var gross := int(TurnResolver.income_of(state, faction_id, {}, extra).gross)
	var due := cost(state, faction_id, n)
	var out := {"fighters": n, "free": allowance(state, faction_id), "due": due, "paid": mini(due, gross), "income": gross,
		"more": cost(state, faction_id, n + adding) - due, "text": ""}
	if not on(state):
		return out
	if due <= 0:
		out.text = "%d of the %d fighters you keep for nothing." % [n, out.free]
	else:
		out.text = "%d fighters, %d of them free: %d gold a turn." % [n, out.free, due]
		if due > gross:
			out.text += " That is more than you earn, so this turn brings no gold. Nobody deserts, and your treasury is untouched."
	return out


## The rule in one line.
static func rule_text(rules: String) -> String:
	var p := rules.split(":")
	match p[0]:
		"curve":
			return "Your first %s fighters are free. The next %s cost %s gold a turn, the %s after that %d, then %d, and so on." % [p[1], p[2], p[3], p[2], 2 * int(p[3]), 3 * int(p[3])]
		"flat":
			return "Every %s fighters past your first %s cost 1 gold a turn." % [p[2], p[1]]
		"land":
			return "You keep %s fighters for nothing, and %s more for every province you own. Every %s past that cost 1 gold a turn." % [p[1], p[2], p[3]]
	return ""
