class_name ProsperityRules
## Prosperity (12-30; docs/design-notes/prosperity-1230.md): one number on every province, 0 to the most a land can reach, that the Crown builds and
## the Clans eat. The owner: a raid should "knock it back a few steps", the Clans are "a devouring horde almost", and their land runs down "to a set limit.
## They're not like a complete doomsday faction". It is a livelihood rule (LivelihoodRules), kept in the same string, and takes Settled Land's and
## Plunder's place; a game saved with those plays on with them.
##
##   EVERYBODY'S LAND   starts at `start` (a capital at the most) and grows a point every `years` turns nobody disturbs it, up to `rest`.
##   THE CROWN          builds: its land grows on past `rest` to the most, and each province pays `pays[prosperity]` more (or less) gold a turn.
##   THE CLANS          eat: taking a province knocks it back `knock` points at once, then it loses one a turn while they hold it, down to `floor`.
##                      Every point is `meal` gold. Beside that, land they hold pays only `hold` percent of its base income. And a battle won pays `spoils`
##                      percent of what the beaten cost to hire.
##   ANYONE ELSE        is paid as before; the land only keeps its number.
##
## A faction's own capital is outside all of it. A besieged province neither grows nor is eaten. Points eaten in the income phase are an income line (KEY_FEED),
## so forecasts, hovers and the treasury agree; the number moves right after the income is paid (turn_end).
##
##   "prosper:START:REST:YEARS:KNOCK:FLOOR:MEAL:HOLD:SPOILS:P0,P1,...,Pmax", and with dens in the stripped land (DenRules) that rule's numbers after it

const PREFIX := "prosper:"
const NO_DENS := "prosper:2:3:5:2:1:20:40:35:-3,-2,-1,1,2,3"  # what a game began with earlier on 12-30, and plays on with
## The third numbers (docs/cloud-run-1230-economy.md, "With dens and landmarks"): the Clans keep half of what held land pays and a point is 25 gold, and the
## Crown's land pays more only from 4 up. A saved game plays on with the numbers it was begun with.
const RULES := "prosper:2:3:5:2:1:25:50:35:-3,-2,-1,0,1,3" + DenRules.RULES
const NONE := -1  # Province.prosperity in a game without the rule
const FIELDS := ["start", "rest", "years", "knock", "floor", "meal", "hold", "spoils"]
const KEY_BUILD := "prosperity"  # the Crown's income line
const KEY_FEED := "feeding"  # the Clans' points eaten this turn
const KEY_HOLD := "held_land"  # what held land doesn't pay the Clans


static func on(state: GameState) -> bool:
	return state != null and state.sieges and state.livelihoods.begins_with(PREFIX)


## The rule as {field: int} plus "pays" [int] and "most", or {} when it is not a prosperity rule.
static func read(rules: String) -> Dictionary:
	if not _read.has(rules):
		_read[rules] = _parse(rules)
		(_read[rules] as Dictionary).make_read_only()
	return _read[rules]


static var _read := {}  # rule string -> what it says; asked for every province many times a turn


static func _parse(rules: String) -> Dictionary:
	if not rules.begins_with(PREFIX):
		return {}
	var p := rules.trim_prefix(PREFIX).split(":")
	if p.size() < FIELDS.size() + 1:
		return {}
	var out := {}
	if p.size() > FIELDS.size() + 1:
		out["dens"] = DenRules.read(Array(p.slice(FIELDS.size() + 1)))
		if out.dens.is_empty():
			return {}
	for i in FIELDS.size():
		if not p[i].is_valid_int() or int(p[i]) < (1 if FIELDS[i] == "years" else 0):
			return {}
		out[FIELDS[i]] = int(p[i])
	var pays := []
	for x in p[FIELDS.size()].split(","):
		if not x.is_valid_int():
			return {}
		pays.append(int(x))
	out["pays"] = pays
	out["most"] = pays.size() - 1
	if out.start > out.most or out.rest > out.most or out.floor > out.most:
		return {}
	return out


static func _r(state: GameState) -> Dictionary:
	return read(state.livelihoods)


static func most(state: GameState) -> int:
	return int(_r(state).most)


## The gold one point eaten is worth to a horde.
static func point_gold(state: GameState) -> int:
	return int(_r(state).meal)


## Gives every province that has none its first number: a capital the most, any other land `start`.
static func settle(state: GameState) -> void:
	if not state.livelihoods.begins_with(PREFIX):
		return
	var r := _r(state)
	for p in state.provinces:
		if p.prosperity < 0:
			p.prosperity = int(r.most) if p.is_capital and not p.owner.is_empty() else int(r.start)
			p.tilled = 0
		p.prosperity = mini(p.prosperity, int(r.most))


## Whether `p` is its owner's own capital, which the rule leaves alone.
static func is_home(state: GameState, p: Province) -> bool:
	var f := state.find_faction(p.owner)
	return f != null and f.capital == p.id


static func eats(state: GameState, faction_id: String) -> bool:
	return on(state) and faction_id == LivelihoodRules.RAIDERS


static func builds(state: GameState, faction_id: String) -> bool:
	return on(state) and faction_id == LivelihoodRules.SETTLERS


## The points `p` could still lose to a horde.
static func left_to_eat(state: GameState, p: Province) -> int:
	return maxi(0, p.prosperity - int(_r(state).floor))


## Whether `p` is a horde's own land with nothing left to eat.
static func is_stripped(state: GameState, p: Province) -> bool:
	return eats(state, p.owner) and not is_home(state, p) and left_to_eat(state, p) == 0


## What taking `p` takes from it: {"points", "gold", "from", "to"}.
static func bite(state: GameState, p: Province) -> Dictionary:
	var r := _r(state)
	var n := mini(int(r.knock), left_to_eat(state, p))
	return {"points": n, "gold": n * int(r.meal), "from": p.prosperity, "to": p.prosperity - n}


## The gold every point above the floor is worth to a horde that takes `p` and stays: what the computer hunts.
static func whole_meal(state: GameState, p: Province) -> int:
	return left_to_eat(state, p) * int(_r(state).meal)


## The turn's capture of `p` by `faction_id`: a horde knocks it back; for anybody the quiet turns begin again.
static func taken(state: GameState, faction_id: String, p: Province) -> void:
	if not on(state):
		return
	if eats(state, faction_id) and not own_capital(state, faction_id, p):
		p.prosperity = int(bite(state, p).to)
	p.tilled = 0


## Whether the owner took `p` in the turn being resolved: it was bitten then, and isn't eaten again the same turn.
static func _just_taken(state: GameState, p: Province) -> bool:
	var turn := state.current_turn + 1
	return p.owned_since == turn or int(p.lost.get("turn", 0)) == turn


## Whether this turn's end eats a point of `p`.
static func _eaten_now(state: GameState, p: Province) -> bool:
	return eats(state, p.owner) and not is_home(state, p) and left_to_eat(state, p) > 0 and not _just_taken(state, p) \
		and not SiegeRules.is_besieged(state, p.id)


## What held land pays less for a horde (0 or below), before what it eats.
static func hold_cut(state: GameState, p: Province) -> int:
	return floori(p.income * int(_r(state).hold) / 100.0) - p.income


## `p`'s lines for its owner, as RulerRules.province_income_parts lists them, or [].
static func income_parts(state: GameState, p: Province) -> Array:
	if p == null or not on(state) or p.owner.is_empty() or is_home(state, p):
		return []
	var r := _r(state)
	var out := []
	if builds(state, p.owner):
		var pay := int(r.pays[p.prosperity])
		if pay != 0:
			out.append({"key": KEY_BUILD, "name": "Prosperity %d of %d" % [p.prosperity, r.most], "value": pay, "note": growth_note(state, p)})
	elif eats(state, p.owner):
		var cut := hold_cut(state, p)
		if cut != 0:
			out.append({"key": KEY_HOLD, "name": "A horde, not farmers", "value": cut, "note": "land they hold pays the Clans %d%% of its base income" % r.hold})
		if _eaten_now(state, p):
			out.append({"key": KEY_FEED, "name": "Feeding on the land", "value": int(r.meal),
				"note": "prosperity %d → %d%s" % [p.prosperity, p.prosperity - 1, ", then it is stripped" if left_to_eat(state, p) == 1 else ""]})
	return out


## What `faction_id` would be paid more or less a turn for `p` once it holds it, without what it eats: for the computer's plans.
static func income_if(state: GameState, faction_id: String, p: Province) -> int:
	if eats(state, faction_id):
		return hold_cut(state, p)
	if builds(state, faction_id):
		return int(_r(state).pays[p.prosperity])
	return 0


## How high `p` grows under its present owner.
static func top(state: GameState, p: Province) -> int:
	var r := _r(state)
	return int(r.most) if builds(state, p.owner) else int(r.rest)


## The quiet turns a point takes on `p`: `years`, or half of them (rounded up) where a landmark ripens its owner's land (12-31, the Reliquary).
static func years_of(state: GameState, p: Province) -> int:
	var years := int(_r(state).years)
	return ceili(years / 2.0) if NeutralRules.ripens(p, p.owner) else years


## "4 of 5 in 3 turns, if nobody disturbs it", or that it is as high as it goes.
static func growth_note(state: GameState, p: Province) -> String:
	if p.prosperity >= top(state, p):
		return "as prosperous as land gets" if p.prosperity >= most(state) else "as far as land grows by itself"
	if SiegeRules.is_besieged(state, p.id):
		return "besieged: it does not grow"
	return "%d of %d in %s, if nobody takes it" % [p.prosperity + 1, most(state), TooltipText.count(maxi(1, years_of(state, p) - p.tilled), "turn")]


## After the turn's income is paid: the eaten land loses its point and quiet land ripens. Returns, for the two peoples whose living it is,
## {faction id: [{"id", "from", "to"}]} of the provinces whose number moved.
static func turn_end(state: GameState) -> Dictionary:
	var out := {}
	if not on(state):
		return out
	var r := _r(state)
	for p in state.provinces:
		if is_home(state, p) or SiegeRules.is_besieged(state, p.id):
			continue
		var from := p.prosperity
		if eats(state, p.owner):
			if _eaten_now(state, p):
				p.prosperity -= 1
		elif p.prosperity < top(state, p):
			p.tilled += 1
			if p.tilled >= years_of(state, p):
				p.tilled = 0
				p.prosperity += 1
		if p.prosperity != from and (eats(state, p.owner) or builds(state, p.owner)):
			if not out.has(p.owner):
				out[p.owner] = []
			out[p.owner].append({"id": p.id, "from": from, "to": p.prosperity})
	return out


# --- words ---------------------------------------------------------------------------------------------

static func points(n: int) -> String:
	return "%d %s" % [n, "point" if n == 1 else "points"]


## The turn report's line of turn_end for `faction_id`.
static func turn_text(state: GameState, faction_id: String, moved: Array) -> String:
	var names := []
	for m in moved:
		names.append("%s %d → %d" % [state.find_province(m.id).name, m.from, m.to])
	if eats(state, faction_id):
		return "The %s fed on their land for %d gold. Prosperity: %s." % [_name(state, faction_id), moved.size() * int(_r(state).meal), ", ".join(names)]
	return "The land of the %s prospers: %s." % [_name(state, faction_id), ", ".join(names)]


## The clause a move forecast adds for a capture by a horde, or "".
static func forecast_text(state: GameState, faction_id: String, p: Province) -> String:
	if not eats(state, faction_id) or p.owner == faction_id or own_capital(state, faction_id, p):
		return ""
	var b := bite(state, p)
	if int(b.points) == 0:
		return "The land is stripped (prosperity %d): there is nothing to eat." % p.prosperity
	var rest := whole_meal(state, p) - int(b.gold)
	return "You eat %s of prosperity for %d gold at once%s." % [points(b.points), b.gold, ", and %d more while you hold it" % rest if rest > 0 else ""]


static func own_capital(state: GameState, faction_id: String, p: Province) -> bool:
	var f := state.find_faction(faction_id)
	return f != null and f.capital == p.id


static func taken_text(state: GameState, faction_id: String, p: Province, got: Dictionary, before: int, after: int) -> String:
	return "Plunder: the %s ate %s of %s's prosperity (%d → %d) for %d gold. Gold: %d → %d." % [_name(state, faction_id), points(int(got.points)), p.name,
		int(got.from), int(got.to), int(got.gold), before, after]


## What a province card says of `p`: its number, and what that means for its owner.
static func card_text(state: GameState, p: Province) -> String:
	var now := ""
	if is_home(state, p):
		pass
	elif eats(state, p.owner):
		now = ", being eaten" if left_to_eat(state, p) > 0 else ", stripped"
	elif SiegeRules.is_besieged(state, p.id):
		now = ", besieged"
	elif p.prosperity < top(state, p):
		now = ", grows in %s" % TooltipText.count(maxi(1, years_of(state, p) - p.tilled), "turn")
	return "Prosperity: %d of %d%s" % [p.prosperity, most(state), now]


static func card_tip(state: GameState, p: Province) -> String:
	var r := _r(state)
	if is_home(state, p):
		return "A people's own capital always prospers: it neither grows nor is eaten while they hold it. A horde that takes it eats it like any land."
	var said := ""
	if eats(state, p.owner):
		said = "The Clans are eating it: %d gold a point, one point a turn, until it is down to %d." % [r.meal, r.floor] if left_to_eat(state, p) > 0 \
			else "The Clans have stripped it. It pays them %d%% of its base income and nothing more; it grows again once somebody else holds it." % r.hold
	else:
		said = "It grows a point every %s nobody takes it: %s." % [TooltipText.count(years_of(state, p), "turn"), growth_note(state, p)]
		if years_of(state, p) < int(r.years):
			said += " Other land takes %s: %s ripens it." % [TooltipText.count(int(r.years), "turn"), LandmarkData.row(p.landmark).name]
		if builds(state, p.owner):
			said += " It pays the Crown %s gold a turn for it now, %s at %d." % [LivelihoodRules._signed(int(r.pays[p.prosperity])), LivelihoodRules._signed(int(r.pays[r.most])), r.most]
		else:
			said += " Only the Aurel Crown builds land past %d." % r.rest
	var worth := whole_meal(state, p)
	if not eats(state, p.owner) and worth > 0:
		said += " To the Thornmane Clans it is worth %d gold if they take it and stay." % worth
	return said


static func _name(state: GameState, faction_id: String) -> String:
	var f := state.find_faction(faction_id)
	return f.faction_name if f != null else faction_id


## The rule in its own numbers, for the tooltip and the codex.
static func rule_text(rules: String) -> String:
	var r := read(rules)
	if r.is_empty():
		return ""
	var pays := (r.pays as Array).map(func(x): return LivelihoodRules._signed(int(x)))
	return ("Every province has a prosperity from 0 to %d. Land starts at %d and grows a point every %d turns nobody takes it, up to %d. " % [r.most, r.start, r.years, r.rest]
		+ "The Aurel Crown builds: its land grows on to %d, and each province away from its capital pays %s gold a turn at prosperity 0 to %d. " % [r.most, ", ".join(pays), r.most]
		+ "The Thornmane Clans eat: a province they take loses %s at once and one more each turn they hold it, down to %d, and every point is %d gold. " % [points(int(r.knock)), r.floor, r.meal]
		+ "Held land pays them only %d%% of its base income, and every battle they win pays %d%% of what the beaten cost to hire." % [r.hold, r.spoils]
		+ DenRules.rule_text(r.get("dens", {}), int(r.meal)))
