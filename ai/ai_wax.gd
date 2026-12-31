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
const SNUFF_KEEP := 14  # the gold a rival keeps in hand after paying the snuffers
const PILLAR_WORTH := 14.0  # what a rival's pillar is worth to whoever takes the land, in the field moves' units
const LOAD_WORTH := 1.3  # an army carrying the dead is the better fight

var ai = null  # the AIPlayer (untyped: the two refer to each other)
var on := false  # we live by wax
var against := false  # a rival does
var _rule := {}
var _pillar: WaxOrder = null
var _sent := false


func attach(p_ai) -> void:
	ai = p_ai
	_pillar = null
	_sent = false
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


## What a capture of `p` is worth on top of the field moves' value: a rival's pillar there.
func capture_bonus(p: Province) -> float:
	return PILLAR_WORTH if against and p != null and not p.pillar.is_empty() else 0.0


## How much better a fight against `held` is for the dead they carry.
func target_weight(held: Array) -> float:
	return LOAD_WORTH if against and held.any(func(a): return a.bodies > 0) else 1.0


# --- what we spend and save --------------------------------------------------------------------------------

## Chooses this turn's pillar, once the moves are known, and answers the wax it holds back from the troops.
func plan() -> int:
	if not on or ai._level == "easy" and ai._state.current_turn % 2 == 1:
		return 0
	var cost := int(_rule.pillar.cost)
	var purse: int = ai._me.gold - ai._gold_reserved - ai._ritual_gold
	if purse < cost / 2 or ai._capital_threatened() or ai._capital_short or ai._state.current_turn < PILLAR_TURN:
		return 0
	var state: GameState = ai._state
	var fid := String(ai._fid)
	var land := 0
	var have := 0
	for p in state.provinces:
		if p.owner == fid:
			land += 1
			have += 0 if p.pillar.is_empty() else 1
	if have >= land / PILLAR_EVERY:
		return 0
	var paid := purse >= cost + PILLAR_KEEP
	var best: Army = null
	var best_worth := 0
	for a in ai._mine:
		var p := state.find_province(a.location)
		if not ai._foes_at(a.location).is_empty() or not WaxRules.can_raise(state, a) or not WaxRules.pillar_site_refusal(state, fid, a.location).is_empty():
			continue
		var to := String(ai._moves.get(a.id, a.location))
		if to != a.location and (state.find_province(to).owner != fid or not ai._foes_at(to).is_empty()):
			continue  # it marches on something
		if not ai._safe_at([a] + ai._friends_ending_at(a.location, [a]), a.location):
			continue
		var worth := 1 + p.neighbors.filter(func(n): return state.find_province(String(n)).owner == fid).size() + mini(3, int(ai._d(a.location, ai._me.capital)))
		if worth > best_worth:
			best = a
			best_worth = worth
	if best == null:
		_send(fid)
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
func _send(fid: String) -> void:
	var state: GameState = ai._state
	for a in ai._mine:
		if ai._moves.has(a.id) or not WaxRules.can_raise(state, a) or not ai._foes_at(a.location).is_empty():
			continue
		var best := ""
		var worth := 0
		for n in ai._nbrs.get(a.location, []):
			var p := state.find_province(n)
			if p.owner != fid or not WaxRules.pillar_site_refusal(state, fid, n).is_empty() or not ai._threats_to(n).is_empty() or not ai._foes_at(n).is_empty():
				continue
			var w := 1 + p.neighbors.filter(func(m): return state.find_province(String(m)).owner == fid).size()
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
	if not on or ai._state.current_turn < SAVE_TURN or ai._capital_threatened() or ai._capital_short or ai._level == "easy":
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
		if ai._capital_threatened() or ai._me.gold < int(_rule.snuff.cost) + SNUFF_KEEP:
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
