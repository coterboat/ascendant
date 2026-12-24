class_name MendRules
## Rest and mending (12-23; data/mending.gd has the numbers and why). Pure functions, no scene.
##
## THE RULE. In a turn an army neither marches nor fights, each of its wounded units and its commander mend a share of their maximum hit
## points, rounded up (MendData.FORT_PCT): every turn in a fort of its own, every second turn on its own open land, never on anyone else's. (An army that stands on
## undefended rival land takes it that same turn, so in practice "anyone else's" is a siege camp.) No rest in a fort under siege, where a rival's curse lies, or for a Candlewake army whose flame is out (it loses health instead). Rulers don't need it: they heal a
## quarter a turn wherever they are (RulerRules). The Free Holds' garrisons never mend: a second attack finds what the first one left.
## What was there before adds on top and needs no rest: Hallowed Land and the Forges, Mending Light, the blessings, Feast of Victory.
##
##   on(state), has(state, lever)
##   gain(max_hp, pct) -> int                   what one fighter mends
##   rest(state, army, facts) -> Dictionary     {"tier", "pct", "why"}: how `army` mends this turn, "" and 0 when it doesn't
##   step(state, events, moved)                 the turn's step (TurnResolver.resolve, after income)
##   forecast(state, faction_id, orders) -> Dictionary   EVERY source together, for the screens: see there
##   forecast_army(state, faction_id, army_id, orders) -> Dictionary   one army of it

const PHASE := "mending"
const CODEX := "rest"


static func on(state: GameState) -> bool:
	return state != null and not state.healing.is_empty()


static func has(state: GameState, lever: String) -> bool:
	return on(state) and state.healing.split("+").has(lever)


## What a fighter with `max_hp` mends at `pct` percent, rounded up.
static func gain(max_hp: int, pct: int) -> int:
	return (max_hp * pct + 99) / 100 if pct > 0 else 0


static func _fort(p: Province) -> bool:
	return p != null and (p.has_fort or p.fort_level > 0)


## How `army` mends as `state` stands. `facts`: {"moved", "fought", "won"}, each {army id: true}. "tier" is "fort", "land", a lever's id, or ""
## when it doesn't mend; "why" is the whole reason in a sentence, either way.
static func rest(state: GameState, army: Army, facts: Dictionary = {}) -> Dictionary:
	var none := func(why: String) -> Dictionary: return {"tier": "", "pct": 0, "why": why}
	if not on(state) or army == null or army.owner == IndependentData.FACTION_ID:
		return none.call("")
	var p := state.find_province(army.location)
	var where := p.name if p != null else ""
	if not MagicRules.can_heal(state, army.owner, army.location):
		return none.call("Nobody mends under the curse at %s." % where)
	if WickRules.carries_flame(army) and army.flame == 0:
		return none.call("Its flame is out: at flame 0 it loses health instead of mending.")
	if Dictionary(facts.get("fought", {})).has(army.id):
		return none.call("It fought this turn, so it didn't rest.")
	if _lever(state, army, "warm_wax") and WickRules.carries_flame(army) and army.flame >= int(MendData.LEVERS.warm_wax.flame):
		if Dictionary(facts.get("moved", {})).has(army.id) or p == null or p.owner != army.owner or not (_fort(p) or land_mends(state)):
			return _by_lever("warm_wax")
	if Dictionary(facts.get("moved", {})).has(army.id):
		return none.call("It marches this turn, so it doesn't rest.")
	if p == null or p.owner != army.owner:
		if _lever(state, army, "surgeons") and army.commander != null:
			return _by_lever("surgeons")
		return none.call("There is no rest in a siege camp: an army mends on its own land.")
	if SiegeRules.is_besieged(state, p.id):
		return none.call("There is no rest at %s while it is under siege." % where)
	if _fort(p):
		return {"tier": "fort", "pct": MendData.FORT_PCT, "why": "Resting in your fort at %s: each wounded fighter mends %d%% of its full health." % [where, MendData.FORT_PCT]}
	var due := land_mends(state)
	return {"tier": "land", "pct": MendData.FORT_PCT if due else 0, "why": "%s On your own open land each wounded fighter mends %d%% of its full health every second turn; in a fort of yours, every turn." % [
		"Resting at %s." % where if due else "It mends next turn, if it is still resting at %s." % where, MendData.FORT_PCT]}


## Whether this is a turn in which open land mends (every LAND_EVERY-th).
static func land_mends(state: GameState) -> bool:
	return (state.current_turn + 1) % MendData.LAND_EVERY == 0


static func _lever(state: GameState, army: Army, id: String) -> bool:
	return has(state, id) and army.owner == String(MendData.LEVERS[id].faction)


static func _by_lever(id: String) -> Dictionary:
	var row: Dictionary = MendData.LEVERS[id]
	return {"tier": id, "pct": int(row.pct), "why": "%s: %s" % [row.name, row.text]}


## The fighters that rest: units, then the commander. Not the ruler.
static func _fighters(a: Army) -> Array:
	return a.units + ([a.commander] if a.commander != null else [])


## The Pack Feeds (MendData.LEVERS.hunt), right after a battle (TurnResolver._fight), in place: the winner's fighters still standing mend, if the
## winner is the Clans and what it beat was more than a levy. What it gave goes into the battle's own event ("fed": {"faction", "fighters", "healed"}).
static func after_win(state: GameState, sides: Dictionary, winner: String, destroyed: Array, event: Dictionary) -> void:
	if not has(state, "hunt") or winner != String(MendData.LEVERS.hunt.faction):
		return
	var beaten := []
	for fid in sides:
		if fid != winner:
			beaten.append_array(sides[fid])
	if beaten.all(func(a): return String(a.id).begins_with("levy-")):  # a province's levy (12-22's province defense): no prey
		return
	var n := 0
	var hp := 0
	for a in sides.get(winner, []):
		if destroyed.has(a.id) or not MagicRules.can_heal(state, winner, a.location):
			continue
		for u in _fighters(a):
			var mx := RulerRules.unit_max_hp(state, u)
			var got := mini(mx - u.current_hp, gain(mx, int(MendData.LEVERS.hunt.pct)))
			if got > 0:
				u.current_hp += got
				n += 1
				hp += got
	if hp > 0:
		event.numbers["fed"] = {"faction": winner, "fighters": n, "healed": hp}
		event.text += " " + fed_text(event)


## "The pack feeds: +14 hit points to 6 fighters." for a battle event that fed anyone, "" otherwise.
static func fed_text(event: Dictionary) -> String:
	var fed: Dictionary = event.get("numbers", {}).get("fed", {})
	return "" if fed.is_empty() else "The pack feeds: +%d hit points to %d %s." % [int(fed.healed), int(fed.fighters), "fighter" if int(fed.fighters) == 1 else "fighters"]


## The mending step, in place: every army of every faction by `rest`, one "mended" event a faction. `moved`: {army id: true}, the armies
## that marched this turn; who fought and won is read from `events`.
static func step(state: GameState, events: Array, moved: Dictionary) -> void:
	if not on(state):
		return
	var facts: Dictionary = WickRules.battle_facts(events)
	facts["moved"] = moved
	var by := {}  # faction id -> the event's numbers
	for a in TurnResolver._sorted_armies(state):
		var how := rest(state, a, facts)
		if int(how.pct) <= 0:
			continue
		for u in _fighters(a):
			var mx := RulerRules.unit_max_hp(state, u)
			var got := mini(mx - u.current_hp, gain(mx, int(how.pct)))
			if got <= 0:
				continue
			if not by.has(a.owner):
				by[a.owner] = {"healed": [], "fighters": 0, "total": 0, "provinces": [], "armies": []}
			var n: Dictionary = by[a.owner]
			n.healed.append({"army": a.id, "province": a.location, "unit": u.type.id, "before": u.current_hp, "after": u.current_hp + got, "max": mx, "tier": how.tier})
			u.current_hp += got
			n.fighters += 1
			n.total += got
			if not n.provinces.has(a.location):
				n.provinces.append(a.location)
			if not n.armies.has(a.id):
				n.armies.append(a.id)
	var fids := by.keys()
	fids.sort()
	for fid in fids:
		var n: Dictionary = by[fid]
		n.provinces.sort()
		var places: Array = n.provinces.map(func(pid): return state.find_province(pid).name)
		events.append(TurnResolver._event("mended", PHASE, n.provinces.duplicate(), [fid], n.armies.duplicate(), "rest",
			{"fighters": n.fighters, "total": n.total, "healed": n.healed},
			"Rest: %s of %s mended %d hit points at %s." % ["1 wounded fighter" if int(n.fighters) == 1 else "%d wounded fighters" % n.fighters,
				AscensionRules._the_faction(state, fid), n.total, RulerRules._and_list(places)], CODEX))


# --- the forecast ------------------------------------------------------------------------------------------

## What every army of `faction_id` heals by the end of this turn with `orders` as they stand, and why: the one answer for every screen
## (health bars, cards, tooltips). It runs the turn's own healing steps, in the turn's order, on a copy: guttering, rest, Hallowed Land or the Forges, Mending
## Light, the ruler's quarter, blessings and curses. Musters, a sacrifice and marches in `orders` count. It takes nobody's attack into account:
## "battle" is true where the army will or may well fight this turn, and then the numbers are only what it would get unhurt.
##
## {army id (as it is after the musters in `orders`): {
##   "army", "province" (where it ends the turn), "battle": bool,
##   "total": hit points gained in all (less any lost to guttering or a curse),
##   "tier", "why": rest()'s, the sentence to show,
##   "fighters": [{"kind" ("unit" | "commander" | "ruler"), "index" (in Army.units; -1 for the other two), "name", "before", "after", "max", "heal" (after - before),
##       "parts": [{"source" (words: "Rest", "Hallowed Land", ...), "hp"}]}]}}
## Units in Army.units order, then the commander, then the ruler. An army with nobody hurt is there too, with "total" 0. Works with resting off as well.
static func forecast(state: GameState, faction_id: String, orders: Array = []) -> Dictionary:
	var out := {}
	if state == null or state.find_faction(faction_id) == null:
		return out
	var board := RulerRules.state_after_orders(state, faction_id, orders)
	var s := board.deep_copy([])
	if s == null:
		return out
	var moved := {}
	var storms := {}
	for o in orders:
		if o is MoveOrder and s.find_army(o.army_id) != null and s.find_army(o.army_id).owner == faction_id:
			moved[o.army_id] = true
			s.find_army(o.army_id).location = o.to
		elif o is SiegeOrder:
			storms[o.province if o.is_storm() else o.army_id] = true
	var people := {}  # army id -> [[unit, kind, index]]
	for a in s.armies:
		if a.owner != faction_id:
			continue
		var list := []
		for i in a.units.size():
			list.append([a.units[i], "unit", i])
		if a.commander != null:
			list.append([a.commander, "commander", -1])
		if a.ruler != null:
			list.append([a.ruler, "ruler", -1])
		people[a.id] = list
		var fights: bool = storms.has(a.location) or storms.has(a.id) or s.armies.any(func(x): return x.owner != faction_id and x.location == a.location) and moved.has(a.id)
		out[a.id] = {"army": a.id, "province": a.location, "battle": fights, "total": 0, "tier": "", "why": "",
			"fighters": list.map(func(m): return {"kind": m[1], "index": m[2], "name": m[0].type.name, "before": m[0].current_hp, "after": m[0].current_hp,
				"max": m[0].type.hp if m[1] == "ruler" else RulerRules.unit_max_hp(s, m[0]), "heal": 0, "parts": []})}
	var note := func(source: String) -> void:
		for aid in people:
			for i in people[aid].size():
				var f: Dictionary = out[aid].fighters[i]
				var now: int = people[aid][i][0].current_hp
				if now != int(f.after):
					f.parts.append({"source": source, "hp": now - int(f.after)})
					f.after = now
	WickRules.wick_step(s, [], board)
	note.call("Guttering")
	var facts := {"moved": moved, "fought": {}, "won": {}}
	for aid in out:
		if out[aid].battle:
			facts.fought[aid] = true  # no rest in a turn with a battle
		var how := rest(s, s.find_army(aid), facts)
		out[aid].tier = how.tier
		# players, round 2 (Clans, t13): "It fights this turn" on an army ordered to besiege, beside "no battle this turn"
		out[aid].why = "It marches this turn, so it doesn't rest." if moved.has(aid) else "It fights this turn, so it doesn't rest." if out[aid].battle else how.why
		if int(how.pct) > 0:
			for u in _fighters(s.find_army(aid)):
				var mx := RulerRules.unit_max_hp(s, u)
				u.current_hp = maxi(u.current_hp, mini(mx, u.current_hp + gain(mx, int(how.pct))))
	note.call("Rest")
	AscensionRules.province_rules_step(s, faction_id)
	note.call(String(AscensionRules.province_rule(s, faction_id).get("name", "")).trim_prefix("the ").capitalize())
	RulerRules.apply_mending_light(s, faction_id)
	note.call("Mending Light")
	RulerRules.heal_ruler(s, faction_id)
	note.call("A ruler's healing")
	MagicRules.enchantment_step(s, s.current_turn + 1)
	note.call("Blessings and curses")
	for aid in out:
		for f in out[aid].fighters:
			f.heal = int(f.after) - int(f.before)
			out[aid].total += int(f.heal)
	return out


## forecast's entry for one army, {} when it isn't there.
static func forecast_army(state: GameState, faction_id: String, army_id: String, orders: Array = []) -> Dictionary:
	return forecast(state, faction_id, orders).get(army_id, {})
