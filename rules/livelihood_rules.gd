class_name LivelihoodRules
## How each people earns its living (12-30). The owner: the Clans "should be encouraged to raid and fight as much as possible to earn money",
## while the Crown is "a traditional 4x late game faction who's going to get strong by holding land for a long time and slowly building up
## their economy". Before this every people was paid the same way, by the province, so whoever held Heavy Tithes won (docs/cloud-run-1230-economy.md).
##
##   PLUNDER (the Clans)       an army of theirs that captures a province takes gold at once: `free` x its income from a neutral, `rival` x from a rival
##                             who has held it at least HELD turns (so two sides trading one province earn nothing by it). And every battle they win pays
##                             `spoils` percent of what the soldiers and commanders beaten in it cost to hire. Raiding Parties and Red Harvest pay on top.
##   SETTLED LAND (the Crown)  a province pays them less while it is new and more the longer they hold it without a break: SETTLED's steps, `years`
##                             turns each. The capital is settled from the start and never changes. Lose a province and the count begins again.
##   The Candlewake            as before: its living is the dead it raises.
##
## ON in every new game (DEFAULT; Alex, 12-30: "Turn it on for all"), "Economy: same for all" is the game before it. A game made without the key, and
## every older save, has none (GameState.livelihoods is ""). Only in a game with sieges, which is what keeps Province.owned_since. The rule is kept as a string so
## that a save plays on with its own numbers: "FREE:RIVAL:SPOILS:YEARS:A,B,C,..." (the last: the gold of each step of holding, the last step for good).

const NONE := ""
const TRIAL := ProsperityRules.RULES  # what "by people" means now: prosperity, which the Crown builds and the Clans eat
const BEFORE := "1:2:10:4:-2,0,1,2,3"  # Plunder and Settled Land, the evening of 12-30: the second numbers; the first ("1:3:20:5:-3,-1,1,2,3") gave the Clans 17 of 30 (docs/cloud-run-1230-economy.md)
const DEFAULT := TRIAL  # what a new game starts with; "" would be off
const RAIDERS := "beasts"
const SETTLERS := "kingdom"
const HELD := 3
const KEY := "settled"  # its line in a province's income
const CODEX := "livelihoods"


## `rules` as GameState.livelihoods keeps it ("off" and "" are none, "on" is TRIAL), or null when it is no rule of this game.
static func parse(rules: String):
	if rules.is_empty() or rules == "off":
		return NONE
	if rules == "on":
		return TRIAL
	if rules.begins_with(ProsperityRules.PREFIX):
		return null if ProsperityRules.read(rules).is_empty() else rules
	var p := rules.split(":")
	if p.size() != 5:
		return null
	for i in 4:
		if not p[i].is_valid_int() or int(p[i]) < (1 if i == 3 else 0):
			return null
	for step in p[4].split(","):
		if not step.is_valid_int():
			return null
	return rules


static func on(state: GameState) -> bool:
	return state != null and state.sieges and not state.livelihoods.is_empty()


static func raids(state: GameState, faction_id: String) -> bool:
	return on(state) and faction_id == RAIDERS


static func settles(state: GameState, faction_id: String) -> bool:
	return on(state) and faction_id == SETTLERS


static func _number(state: GameState, i: int) -> int:
	return int(state.livelihoods.split(":")[i])


static func steps(state: GameState) -> Array:
	return Array(state.livelihoods.split(":")[4].split(",")).map(func(x): return int(x))


# --- Plunder -------------------------------------------------------------------------------------------

## What `faction_id`'s armies take when they capture `p`, asked while its owner still holds it: {"gold", "times", "why"}. "why" is "" when it pays,
## "fresh" when the rival has held it too short a time.
static func plunder(state: GameState, faction_id: String, p: Province) -> Dictionary:
	if p == null or not raids(state, faction_id) or p.owner == faction_id:
		return {"gold": 0, "times": 0, "why": "none"}
	if ProsperityRules.on(state):
		return ProsperityRules.bite(state, p).merged({"times": 0, "why": ""})
	return _plunder(state, p, p.owner, p.owned_since, state.current_turn + 1)


## The same after the capture: TurnResolver has written who lost it in Province.lost.
static func plunder_taken(state: GameState, faction_id: String, p: Province, previous: String) -> Dictionary:
	if not raids(state, faction_id):
		return {"gold": 0, "times": 0, "why": "none"}
	if ProsperityRules.on(state):
		return ProsperityRules.bite(state, p).merged({"times": 0, "why": "none" if p.id == state.find_faction(faction_id).capital else ""})
	return _plunder(state, p, previous, int(p.lost.get("owned_since", 0)), state.current_turn + 1)


static func _plunder(state: GameState, p: Province, from: String, since: int, turn: int) -> Dictionary:
	if from.is_empty():
		var free := _number(state, 0)
		return {"gold": free * p.income, "times": free, "why": ""}
	if since > 0 and turn - since < HELD:
		return {"gold": 0, "times": 0, "why": "fresh"}
	var times := _number(state, 1)
	return {"gold": times * p.income, "times": times, "why": ""}


## The gold the winner of a battle takes for the soldiers and commanders beaten in it, whose hire prices add up to `worth`.
static func spoils(state: GameState, winner: String, worth: int) -> int:
	if not raids(state, winner):
		return 0
	return floori(worth * (int(ProsperityRules._r(state).spoils) if ProsperityRules.on(state) else _number(state, 2)) / 100.0)


## What the soldiers and commanders of `armies` cost to hire. Rulers and summoned creatures have no price.
static func worth_of(armies: Array) -> int:
	var n := 0
	for a in armies:
		for u in a.units:
			if not u.type.summoned:
				n += u.type.cost
		if a.commander != null:
			n += a.commander.type.cost
	return n


# --- Settled Land --------------------------------------------------------------------------------------

## How many turns `p` has been held, as the turn being played counts.
static func turns_held(state: GameState, p: Province) -> int:
	return maxi(0, state.current_turn + 1 - maxi(1, p.owned_since))


## `p`'s settled line for its owner, as RulerRules.province_income_parts lists them, or [].
static func income_parts(state: GameState, p: Province) -> Array:
	if ProsperityRules.on(state):
		return ProsperityRules.income_parts(state, p)
	if p == null or not settles(state, p.owner) or p.is_capital:
		return []
	var s := steps(state)
	var years := _number(state, 3)
	var held := turns_held(state, p)
	var at := mini(floori(held / float(years)), s.size() - 1)
	var note := "held %d %s without a break" % [held, "turn" if held == 1 else "turns"]
	if at < s.size() - 1:
		var left := (at + 1) * years - held
		note += "; %s in %d %s" % [_signed(s[at + 1]), left, "turn" if left == 1 else "turns"]
	else:
		note += ", as settled as land gets"
	if s[at] == 0:
		return []
	return [{"key": KEY, "name": "Settled land" if s[at] > 0 else "New land", "value": int(s[at]), "note": note}]


static func _signed(n: int) -> String:
	return ("+%d" if n >= 0 else "%d") % n


# --- words ---------------------------------------------------------------------------------------------

static func _times(n: int) -> String:
	return "one turn's income" if n == 1 else "%d turns' income" % n


## The clause a move forecast adds for a capture: "you plunder 18 gold at once (3 turns' income)", or "".
static func forecast_text(state: GameState, faction_id: String, p: Province) -> String:
	if ProsperityRules.on(state):
		return ProsperityRules.forecast_text(state, faction_id, p)
	var got := plunder(state, faction_id, p)
	if String(got.why) == "fresh":
		return "There is nothing to plunder: the %s took it less than %d turns ago." % [_name(state, p.owner), HELD]
	return "You plunder %d gold at once (%s)." % [int(got.gold), _times(int(got.times))] if int(got.gold) > 0 else ""


static func taken_text(state: GameState, faction_id: String, p: Province, got: Dictionary, before: int, after: int) -> String:
	if ProsperityRules.on(state):
		return ProsperityRules.taken_text(state, faction_id, p, got, before, after)
	return "Plunder: the %s took %d gold from %s (%s). Gold: %d → %d." % [_name(state, faction_id), int(got.gold), p.name, _times(int(got.times)), before, after]


static func spoils_text(state: GameState, winner: String, gold: int, worth: int) -> String:
	return "Spoils: the %s took %d gold from the beaten, who cost %d to hire." % [_name(state, winner), gold, worth]


static func _name(state: GameState, faction_id: String) -> String:
	var f := state.find_faction(faction_id)
	return f.faction_name if f != null else faction_id


## The rule in this game's own numbers, for the tooltip and the rules page.
static func rule_text(rules: String) -> String:
	var parsed = parse(rules)
	if parsed == null or String(parsed).is_empty():
		return ""
	if String(parsed).begins_with(ProsperityRules.PREFIX):
		return ProsperityRules.rule_text(parsed)
	var p := String(parsed).split(":")
	var s := Array(p[4].split(",")).map(func(x): return _signed(int(x)))
	return ("The Thornmane Clans live by plunder. When their armies capture a province they take gold at once: %s from neutral land, %s from a rival who has held it at least %d turns. Every battle they win pays %s%% of what the beaten soldiers and commanders cost to hire.\n"
		% [_times(int(p[0])), _times(int(p[1])), HELD, p[2]]
		+ "The Aurel Crown lives by settled land. A province away from its capital pays it %s gold a turn when new, then %s, a step every %s turns it is held without a break. Lose it, and the count starts again when it is retaken, unless that is within %d turns."
		% [s[0], ", ".join(s.slice(1)), p[3], FortData.RETAKE_TURNS])
