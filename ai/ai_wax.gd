class_name AIWax
extends RefCounted
## The computer and the wax economy (12-31, WaxRules): its own Candlewake gathers, carries home, raises pillars, saves and buys the elites that lift
## its horde; everyone else snuffs the Wake beside their land and goes for the pillars and for whoever carries the dead. Attached by AIPlayer on
## every plan; in a game without the wax economy every call answers nothing and no plan changes. It reads the state it plans on (under fog, its own
## view), never more.

const CARRY_REACH := 3  # how far from a place that melts them down the dead are worth carrying; farther, they are raised where they lie
const GO_HOME := 0.5  # the share of its load at which a band turns for home
const HOST_REACH := 1  # the main host makes no longer detour than this
const PILLAR_EVERY := 4  # one pillar for so many provinces
const PILLAR_KEEP := 12  # the wax left in hand after paying for one
const PILLAR_TURN := 6  # before it, every drop is an army
const SAVE_TURN := 10  # before it, every drop is an army
const SAVE_FROM := 0.6  # how near the next stage of the Candle the wax has to be before it is saved for
const SNUFF_KEEP := 40  # the gold a rival keeps in hand after paying the snuffers: an army comes first
const SNUFF_EVERY := 3  # turns between one snuffing and the next of the same rival
const PILLAR_WORTH := 14.0  # what a rival's pillar is worth to whoever takes the land, in the field moves' units
const HOME_RATIO := 1.4  # how much stronger than what could come the horde left at the capital has to be; behind walls it only has to last till the host is back
const HOME_WIN := 0.65
const ELITE_HORDE := 5  # with fewer of the horde there is nobody to lift
const ELITE_WAIT := 2  # turns of income an elite is worth waiting for
const DETAIL_FROM := 12  # an army at the capital this big leaves some of its horde to hold it
const DETAIL_SHARE := 0.5
const SPREAD_KEEP := 0.35  # the share of a stack's strength that stays together when its spare leaders go for land; strength grows faster than numbers (two bands of three are half of it)
const SPREAD_REACH := 4  # how far off that land may be
const LOAD_WORTH := 1.3  # an army carrying the dead is the better fight
const HARRY_UNTIL := 24  # until this turn everyone else harries the Candlewake: its candle is small, its elites few, its land thinly held
const HARRY_WORTH := 5.0  # what waxed land is worth on top until then, in the field moves' units: a third of a pillar
const HARRY_REACH := 4  # how far a raiding party goes for it
const HARRY_KEEP := 0.4  # the share of a stack's strength that stays when a party leaves it (strength grows faster than numbers: two bands of three are 0.44)

var ai = null  # the AIPlayer (untyped: the two refer to each other)
var on := false  # we live by wax
var against := false  # a rival does
var _rule := {}
var _pillar: WaxOrder = null
var _sent := false
var claimed := {}  # the provinces spread() sent somebody for: the field moves leave them to those


func attach(p_ai) -> void:
	ai = p_ai
	_pillar = null
	_sent = false
	claimed = {}
	_rule = WaxRules.rule(ai._state) if ai._state != null else {}
	on = not _rule.is_empty() and WaxRules.is_waxen(ai._state, String(ai._fid))
	against = not _rule.is_empty() and not on


func end() -> void:
	ai = null
	_pillar = null


# --- what the elites are worth ---------------------------------------------------------------------------

## What the elites among `units` give the horde among them, {"attack", "defense", "morale"}: the rough guess adds it (AIPlayer._power_units).
func lift(units: Array) -> Dictionary:
	var out := {"attack": 0, "defense": 0, "morale": 0}
	if _rule.is_empty() or units.is_empty() or String(units[0].owner) != WaxRules.waxen(ai._state):
		return out
	var seen := {}
	for u in units:
		var id: String = u.type.id
		if not seen.has(id):
			seen[id] = true
			for stat in Dictionary(_rule.lifts.get(id, {})):
				out[stat] += int(_rule.lifts[id][stat])
	return out


## How many `units` count for against a leader's command (WaxRules.command_units): their number, where nobody lives by wax.
func command(units: Array) -> int:
	if not on:
		return units.size()
	var horde := units.filter(is_horde).size()
	return WaxRules.command_units(ai._state, horde, units.size() - horde)


func is_horde(u: Unit) -> bool:
	return Array(_rule.get("horde", [])).has(u.type.id)


## The factor a garrison's worth is multiplied by for the horde it will lift: counting the whole horde we field, not only who stands at home.
func recruit_factor(units: Array) -> float:
	if not on:
		return 1.0
	var horde := 0
	var others := 0
	for a in ai._mine:
		for u in a.units:
			if is_horde(u):
				horde += 1
			else:
				others += 1
	var share := float(horde) / maxf(1.0, float(horde + others))
	var l := lift(units)
	return 1.0 + share * (float(l.attack) / 7.0 + float(l.defense) / 9.0 + float(l.morale) / 16.0)


## Whether the capital is in real danger: a rival within a few moves is an ordinary turn on a map of three.
func _pressed() -> bool:
	return ai._capital_short or not ai._threats_to(String(ai._me.capital)).is_empty() and float(ai._home_rate) < HOME_WIN


## The elite to buy before anything else: {"buy": UnitType or null, "save": true when it is worth waiting a turn or two for}. One of each kind lifts
## the whole horde, so a kind we have none of comes before another of one we have, the strongest lift first.
func elite(gold: int) -> Dictionary:
	var out := {"buy": null, "save": false}
	if not on or ai._level == "easy":
		return out
	var have := {}
	var horde := 0
	for a in ai._mine:
		for u in a.units:
			have[u.type.id] = true
			horde += 1 if is_horde(u) else 0
	if horde < ELITE_HORDE:
		return out
	var best: UnitType = null
	var worth := 0.0
	for ut in ai._me.unit_types:
		var l: Dictionary = _rule.lifts.get(ut.id, {})
		if l.is_empty() or have.has(ut.id) or ut.cost <= 0:
			continue
		var w: float = (float(l.get("attack", 0)) + float(l.get("defense", 0)) + 0.5 * float(l.get("morale", 0))) / maxf(1.0, float(ai._price(ut)))
		if w > worth and ai._price(ut) <= gold + ELITE_WAIT * maxi(1, int(TurnResolver.income_of(ai._state, String(ai._fid)).total)):
			best = ut
			worth = w
	if best != null:
		if ai._price(best) <= gold:
			out.buy = best
		else:
			out.save = not _pressed()
			if out.save:
				ai._note("Saving wax for %s, who will lift the horde." % best.name)
	return out


# --- who stays at home -------------------------------------------------------------------------------------

## The horde that will hold the capital by itself, told off from the army whose leader is wanted in the field: [MusterOrder], or []. The free dead
## rise at the capital and join whoever leads there, so without this the whole horde stands behind its own walls (12-31, the first trace games).
## The plan goes on from the board with it done. Fewest first, never more than DETAIL_SHARE of the army.
func detail() -> Array:
	if not on or not ai._leaders.on or ai._level == "easy":
		return []
	var state: GameState = ai._state
	var cap := state.find_province(String(ai._me.capital))
	if cap == null or cap.owner != String(ai._fid) or not ai._foes_at(cap.id).is_empty():
		return []
	var led: Army = null
	var stay: Army = null
	for a in ai._mine_at(cap.id):
		if a.commander != null and a.units.size() >= DETAIL_FROM and (led == null or a.units.size() > led.units.size()):
			led = a
		elif OfficerRules.needs_leader(state, a) and (stay == null or a.units.size() > stay.units.size()):
			stay = a
	if led == null or stay != null and _holds_alone(cap.id):
		return []
	var horde := range(led.units.size()).filter(func(i): return is_horde(led.units[i]))
	for share in [0.2, 0.35, DETAIL_SHARE]:
		var n := mini(horde.size(), ceili(led.units.size() * float(share)))
		if n <= 0:
			break
		var order := MusterOrder.transfer(led.id, stay.id if stay != null else "", horde.slice(0, n))
		if not MusterForecast.refusal(state, String(ai._fid), order).is_empty():
			break
		ai._rebase(MusterRules.project(state, String(ai._fid), [order]))
		if _holds_alone(cap.id):
			ai._stats["wax_details"] = 1
			ai._note("Leaving %d of the dead to hold %s, so that the rest can march." % [n, cap.name])
			return [order]
		ai._rebase(state)
	return []


## Whether those nobody leads hold `pid` against all that could come.
func _holds_alone(pid: String) -> bool:
	var stay: Array = ai._leaders.waiting(ai._mine_at(pid))
	if stay.is_empty():
		return false
	var next_door: Array = ai._threats_to(pid)
	if not next_door.is_empty():
		return ai._ratio(stay, next_door, ai._ground_bonus(pid), 1.0) >= HOME_RATIO and ai._defense_rate(pid, stay, next_door) >= HOME_WIN
	var near: Array = ai._foes.filter(func(e): return int(ai._d(e.location, pid)) == 2)
	return near.is_empty() or ai._ratio(stay, ai._fog.top(near), ai._ground_bonus(pid), 1.0) >= AIPlayer.GARRISON_RATIO


# --- where our armies go -----------------------------------------------------------------------------------

## The nearest place that melts the dead down from `pid`, and how far: {"pid", "d"}, or {}.
func _nearest_home(pid: String) -> Dictionary:
	var best := {}
	for p in ai._sorted_provinces():
		if WaxRules.melts_at(ai._state, String(ai._fid), p.id):
			var d: int = ai._d(pid, p.id)
			if d >= 0 and (best.is_empty() or d < int(best.d)):
				best = {"pid": p.id, "d": d}
	return best


func _load(armies: Array) -> int:
	return armies.reduce(func(n, a): return n + a.bodies, 0)


## Where the group `g` goes for the wax this turn, or "": it stays by a pillar its caster is raising, or takes its load home once that is worth the walk.
func step(g: Dictionary, is_main: bool) -> String:
	if not on:
		return ""
	var here: String = g.loc
	if WaxRules.rising(ai._state.find_province(here)) and g.armies.any(func(a): return WaxRules.can_raise(ai._state, a)) and ai._safe_at(g.armies, here):
		ai._note("Holding at %s: a pillar is rising there." % ai._province_name(here))
		return here
	var load := _load(g.armies)
	if load <= 0:
		return ""
	var home := _nearest_home(here)
	if home.is_empty() or int(home.d) <= 0 or int(home.d) > (HOST_REACH if is_main else CARRY_REACH + 1):
		return ""
	var cap: int = g.armies.reduce(func(n, a): return n + WaxRules.load_cap(ai._state, a), 0)
	if load < ceili(cap * GO_HOME) and DeadRules.count_at(ai._state, here) > 0:
		return ""
	for n in ai._nbrs.get(here, []):
		if int(ai._d(n, String(home.pid))) == int(home.d) - 1 and ai._state.find_province(n).owner == String(ai._fid) and ai._safe_at(g.armies, n):
			ai._note("Carrying %d dead home to %s: %d wax." % [load, ai._province_name(String(home.pid)), load * int(_rule.body)])
			return n
	return ""


## What a capture of `p` is worth on top of the field moves' value: a rival's pillar there, and early on any land of theirs (harry).
func capture_bonus(p: Province) -> float:
	if not against or p == null:
		return 0.0
	return (PILLAR_WORTH if not p.pillar.is_empty() else 0.0) + (HARRY_WORTH if _harrying() and p.owner == WaxRules.waxen(ai._state) else 0.0)


func _harrying() -> bool:
	return against and ai._level != "easy" and ai._state.current_turn <= HARRY_UNTIL


## The owner, 12-31, on how to beat them: "definitely just harassing them early". While the candle is small everyone else keeps one raiding party on
## the Candlewake's land: a led army the rest can spare goes for a province of theirs nobody stands in, a pillar's first, then the nearest. Land it
## takes pays them nothing and its Wake is gone. The party goes on to the next when it can and comes away when it would be caught.
func harry() -> void:
	if not _harrying():
		return
	var who := WaxRules.waxen(ai._state)
	var foes: Array = ai._units(ai._foes)
	var best := {}
	var groups: Array = ai._free_groups()
	for i in groups.size():
		var g: Dictionary = groups[i]
		var here := String(g.loc)
		for a in g.armies:
			if a.commander == null or a.ruler != null or a.units.is_empty():
				continue
			var rest: Array = g.armies.filter(func(b): return b != a)
			if i == 0 and rest.is_empty():
				continue  # the main army is no raiding party
			if not rest.is_empty() and (ai._power_units(ai._units(rest), foes) < HARRY_KEEP * float(g.power) or not ai._safe_at(rest, here)):
				continue
			if rest.is_empty() and here == String(ai._me.capital):
				continue
			for p in ai._sorted_provinces():
				if p.owner != who or ai._is_enemy_capital(p.id) or claimed.has(p.id) or not ai._foes_at(p.id).is_empty():
					continue
				var d: int = ai._d(here, p.id)
				if d < 1 or d > HARRY_REACH or ai._hold_rate([a], p.id) < ai._risk(float(AIPlayer.HOLD_ATTACK_RATE[ai._level])):
					continue
				var worth := (3.0 if not p.pillar.is_empty() else 0.0) - d
				if not best.is_empty() and worth <= float(best.worth):
					continue
				var step: String = p.id if d == 1 else ai._step_toward(here, p.id, [a])
				if step.is_empty() or not ai._safe_at([a], step):
					continue
				best = {"worth": worth, "army": a, "to": p.id, "step": step, "here": here}
	if best.is_empty():
		return
	claimed[best.to] = true
	ai._move(best.army, String(best.step), "")
	ai._stats["wax_harry"] = int(ai._stats.get("wax_harry", 0)) + 1
	ai._note("Harrying the Candlewake: %s from %s for %s, while its candle is small." % [ai._count_text([best.army]), ai._province_name(best.here), ai._province_name(best.to)])


## How much better a fight against `held` is for the dead they carry.
func target_weight(held: Array) -> float:
	return LOAD_WORTH if against and held.any(func(a): return a.bodies > 0) else 1.0


## The horde grows by the dozen and every band of it gathers to the same place, and the field moves send all who stand in one place the same way:
## a rival won by land while the biggest army on the map took one province a turn (12-31, the first 12 games of the look). So a stack with leaders to
## spare tells the smaller ones off, each for a province it takes and holds by itself, near ones first and off the road the rest will take, and the rest go on as one.
func spread() -> void:
	if not on or ai._level == "easy":
		return
	var foes: Array = ai._units(ai._foes)
	for g in ai._free_groups():
		var here := String(g.loc)
		if here == String(ai._me.capital) and _pressed():
			continue
		var led: Array = g.armies.filter(func(a): return a.commander != null and a.ruler == null and not a.units.is_empty() and a.bodies == 0)
		if led.size() < 2:
			continue
		var power := {}
		for a in led:
			power[a.id] = ai._power_units(ai._units([a]), foes)
		led.sort_custom(func(x, y): return power[x.id] < power[y.id] or (power[x.id] == power[y.id] and x.id < y.id))
		led.pop_back()  # the strongest leads the rest
		var goal: String = ai._objective_for(here)
		var road := {}  # the way the rest will go: whoever is told off goes another
		for n in ai._nbrs.get(here, []):
			if not goal.is_empty() and int(ai._d(n, goal)) < int(ai._d(here, goal)):
				road[n] = true
		var stay: Array = g.armies.duplicate()
		for a in led:
			var rest := stay.filter(func(b): return b != a)
			if ai._power_units(ai._units(rest), foes) < SPREAD_KEEP * float(g.power) or not ai._safe_at(rest, here):
				break
			var to: String = ai._best_capture({"loc": here, "armies": [a], "power": power[a.id]}, false, "", claimed.merged(road))
			var step := to
			if to.is_empty():
				var far := _far_land(here, a, road)
				to = String(far.get("pid", ""))
				step = String(far.get("step", ""))
			if step.is_empty() or ai._wick.on and not ai._wick.worth_ending([a], step):
				continue
			claimed[to] = true
			stay = rest
			ai._move(a, step, "")
			ai._stats["wax_spread"] = int(ai._stats.get("wax_spread", 0)) + 1
			ai._note("Sending %s from %s for %s: the rest are enough without it." % [ai._count_text([a]), ai._province_name(here), ai._province_name(to)])


## The nearest province farther than next door that `a` alone would take and hold, and its first step there: {"pid", "step"}, or {}.
func _far_land(here: String, a: Army, road: Dictionary) -> Dictionary:
	var best := {}
	var best_d := SPREAD_REACH + 1
	for p in ai._sorted_provinces():
		if p.owner == String(ai._fid) or claimed.has(p.id) or ai._is_enemy_capital(p.id) or not ai._foes_at(p.id).is_empty():
			continue
		var d: int = ai._d(here, p.id)
		if d < 2 or d >= best_d or not ai._safe_at([a], p.id) or ai._hold_rate([a], p.id) < ai._risk(float(AIPlayer.HOLD_ATTACK_RATE[ai._level])):
			continue
		var step: String = ai._step_toward(here, p.id, [a])
		if not step.is_empty() and not road.has(step):
			best = {"pid": p.id, "step": step}
			best_d = d
	return best


# --- what we spend and save --------------------------------------------------------------------------------

## Our provinces a pillar could go up in, less those it would stand next to; [] when we have as many as our land calls for.
func _sites() -> Array:
	var fid := String(ai._fid)
	var land := 0
	var have := 0
	var out := []
	for p in ai._sorted_provinces():
		if p.owner != fid:
			continue
		land += 1
		if not p.pillar.is_empty():
			have += 1
		elif WaxRules.pillar_site_refusal(ai._state, fid, p.id).is_empty() and ai._threats_to(p.id).is_empty() and ai._foes_at(p.id).is_empty():
			out.append(p.id)
	return out if have < land / PILLAR_EVERY else []


func _site_worth(pid: String) -> int:
	var fid := String(ai._fid)
	return 1 + ai._state.find_province(pid).neighbors.filter(func(n): return ai._state.find_province(String(n)).owner == fid).size() + mini(3, int(ai._d(pid, ai._me.capital)))


## The commander who raises our pillars (a Vigil-Keeper) goes to a place for one before anyone sends it to fight: before the field moves.
func raisers() -> void:
	if not on or ai._level == "easy" or ai._state.current_turn < PILLAR_TURN:
		return
	var sites := _sites()
	for a in ai._mine:
		if sites.is_empty() or ai._busy.has(a.id) or a.commander == null or not OfficerRules.is_caster(a.commander.type) or not WaxRules.can_raise(ai._state, a):
			continue
		if sites.has(a.location):
			ai._hold(a)  # plan() pays for it, now or once the wax is there
			return
		var best := ""
		var worth := -99
		for pid in sites:
			var w: int = _site_worth(pid) - 3 * int(ai._d(a.location, pid))
			if w > worth:
				best = pid
				worth = w
		var step: String = ai._leaders._step(a, best)
		if not step.is_empty() and ai._state.find_province(step).owner == String(ai._fid) and TurnResolver.check_move(ai._state, String(ai._fid), MoveOrder.new(a.id, step), {}, null).is_empty():
			ai._move(a, step, "")
			ai._note("Sending %s to %s to raise a pillar." % [OfficerRules.short_name(a.commander), ai._province_name(best)])
			return


## A Vigil-Keeper to raise pillars with, when we have a place for one and nobody who can walk there; null otherwise.
func hire(gold: int) -> UnitType:
	if not on or ai._level == "easy" or not OfficerRules.in_play(ai._state) or ai._state.current_turn < PILLAR_TURN or _pressed() or _sites().is_empty():
		return null
	if ai._mine.any(func(a): return a.commander != null and OfficerRules.is_caster(a.commander.type)):
		return null
	for k in OfficerRules.kinds(ai._me):
		if OfficerRules.is_caster(k) and ai._price(k) <= gold:
			return k
	return null


## Chooses this turn's pillar, once the moves are known, and answers the wax it holds back from the troops.
func plan() -> int:
	if not on or ai._level == "easy" and ai._state.current_turn % 2 == 1:
		return 0
	var cost := int(_rule.pillar.cost)
	var purse: int = ai._me.gold - ai._gold_reserved - ai._ritual_gold
	if purse < cost / 2 or _pressed() or ai._state.current_turn < PILLAR_TURN:
		return 0
	var state: GameState = ai._state
	var fid := String(ai._fid)
	var sites := _sites()
	if sites.is_empty():
		return 0
	var paid := purse >= cost + PILLAR_KEEP
	var best: Army = null
	var best_worth := 0
	for a in ai._mine:
		if not sites.has(a.location) or not WaxRules.can_raise(state, a):
			continue
		var to := String(ai._moves.get(a.id, a.location))
		if to != a.location and (state.find_province(to).owner != fid or not ai._foes_at(to).is_empty()):
			continue  # it marches on something
		if not ai._safe_at([a] + ai._friends_ending_at(a.location, [a]), a.location):
			continue
		var worth := _site_worth(a.location)
		if worth > best_worth:
			best = a
			best_worth = worth
	if best == null:
		_send(fid, sites)
		return purse if _sent else 0
	if not paid:
		ai._hold(best)
		ai._note("Saving wax for a pillar at %s." % ai._province_name(best.location))
		return purse  # next turn, or the one after
	_pillar = WaxOrder.new(WaxOrder.PILLAR, best.id)
	if not WaxRules.refusal(state, fid, _pillar, ai._magic.casts).is_empty():
		_pillar = null
		return 0
	ai._hold(best)
	ai._note("Raising a pillar at %s." % ai._province_name(best.location))
	return cost


## Sends a caster with nothing to do to the nearest quiet place next door where a pillar could stand.
func _send(fid: String, sites: Array) -> void:
	var state: GameState = ai._state
	for a in ai._mine:
		if ai._moves.has(a.id) or not WaxRules.can_raise(state, a) or not ai._foes_at(a.location).is_empty():
			continue
		var best := ""
		var worth := 0
		for n in ai._nbrs.get(a.location, []):
			if not sites.has(n):
				continue
			var w := _site_worth(n)
			if w > worth:
				best = n
				worth = w
		if not best.is_empty() and TurnResolver.check_move(state, fid, MoveOrder.new(a.id, best), {}, null).is_empty():
			ai._move(a, best, "")
			ai._note("Sending a caster to %s to raise a pillar." % ai._province_name(best))
			_sent = true
			return


## The wax kept unspent for the Great Candle's next stage: only when nothing threatens us, the elites are bought, and the stage is near.
func saving() -> int:
	if not on or ai._state.current_turn < SAVE_TURN or _pressed() or ai._level == "easy":
		return 0
	var kinds := {}
	for a in ai._mine:
		for u in a.units:
			if _rule.lifts.has(u.type.id):
				kinds[u.type.id] = true
	if kinds.size() < 2:
		return 0
	var keep := 0
	for need in _rule.candle:
		if ai._me.gold >= SAVE_FROM * int(need):
			keep = int(need)
	return mini(keep, ai._me.gold)


# --- the orders ----------------------------------------------------------------------------------------------

## The wax orders beside `out`, the orders planned so far.
func orders(out: Array) -> Array:
	var add := []
	if on:
		if _pillar != null:
			_give(add, out, _pillar)
		for a in ai._mine:
			var ends := String(ai._moves.get(a.id, a.location))
			if DeadRules.count_at(ai._state, ends) <= 0 and a.bodies <= 0:
				continue
			var home := _nearest_home(ends)
			var near := not home.is_empty() and int(home.d) > 0 and int(home.d) <= CARRY_REACH
			var host: bool = String(ai._wick.host_dest) == ends
			var want: bool = near and not host and a.ruler == null
			if want != a.hauling:
				_give(add, out, WaxOrder.new(WaxOrder.CARRY if want else WaxOrder.RAISE, a.id))
	elif against and ai._level != "easy":
		var who := WaxRules.waxen(ai._state)
		if ai._state.current_turn % SNUFF_EVERY != 0 or ai._me.gold < int(_rule.snuff.cost) + SNUFF_KEEP:
			return add
		var best := ""
		var deepest := MarkRules.threshold(ai._state, who, MarkData.stage_index(who, "wake_line")) - 1
		var e := MarkRules.end_clock(ai._state)
		for p in ai._sorted_provinces():
			if p.owner == who and WaxRules.snuff_refusal(ai._state, String(ai._fid), p.id).is_empty():
				var held := e - int(ai._state.marks[p.id].mark.since_turn)
				if held > deepest:
					best = p.id
					deepest = held
		if not best.is_empty() and _give(add, out, WaxOrder.new(WaxOrder.SNUFF, "", best)):
			ai._note("Snuffing the Wake at %s." % ai._province_name(best))
	return add


func _give(add: Array, out: Array, order: WaxOrder) -> bool:
	if not WaxRules.check(ai._state, String(ai._fid), order, out + add).is_empty():
		return false
	add.append(order)
	ai._stats["wax_" + order.action] = int(ai._stats.get("wax_" + order.action, 0)) + 1
	return true
