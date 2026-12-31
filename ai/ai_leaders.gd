class_name AILeaders
extends RefCounted
## 12-30 (docs/cloud-run-1230-ledmarch.md): how the computer plays the led march (GameState.led_march: units march only with a commander, or
## with their ruler at their head). Called by AIPlayer behind on; nothing here runs, and no die is rolled, in a game without the rule.
##
##   muster   first of all, units and leaders of one province come together: a commander with no units takes the biggest unled army there (at a
##            fort of ours only as many as it commands, the rest being its garrison), and unled armies in the field join a led one. The orders
##            come first in the plan and the rest is planned on the board they leave, as OrderBook checks it.
##   begin    an army nobody leads holds this turn: it is no attacker, no relief and no field army of any later step (can_go).
##   ruler    a ruler whose build sends it to the field leads the biggest unled army it stands with; the two get the same march.
##   send     a commander with no units, or a small led army next door, goes to units that wait for a leader in the field.
##   hire     a commander is hired before the troops when units wait for one, the kind whose command is worth its price for them.
##   may_come a rival's army that nobody leads is no threat to march.

const FIELD_MIN := 2  # units in the field a commander is sent to
const RESCUE_MIN := 3  # ...and a led army next door goes to
const HIRE_MIN := 3  # units waiting (this turn's recruits not counted) a hire is worth
const UNIT_GOLD := 12  # what leading one more unit is worth in gold: a kind is hired when its command, for those waiting, is worth its price
const OVER := 1  # units over its command a commander still takes from a garrison

var on := false
var ai  # AIPlayer
var _host := ""  # the unled army our ruler leads this turn, or ""


func attach(p_ai) -> void:
	ai = p_ai
	on = OfficerRules.led_march_on(ai._state)
	_host = ""


func end() -> void:
	ai = null
	on = false
	_host = ""


## Whether `a` can march this turn (always, in a game without the rule).
func can_go(a: Army) -> bool:
	return not on or a == null or a.id == _host or not OfficerRules.needs_leader(ai._state, a)


func marchers(armies: Array) -> Array:
	return armies.filter(can_go) if on else armies


## Those of `armies` that nobody leads: [] in a game without the rule.
func waiting(armies: Array) -> Array:
	return armies.filter(func(a): return not can_go(a)) if on else []


## Whether a rival's army can march this turn, as far as we see (Forecast.may_march).
func may_come(a: Army) -> bool:
	return not on or Forecast.may_march(ai._state, a)


func _is_fort(p: Province) -> bool:
	return p != null and p.owner == ai._fid and (p.is_capital or p.has_fort or p.fort_level > 0)


# --- the musters ----------------------------------------------------------------------------------------

func muster() -> Array:
	var out := []
	if not on:
		return out
	var board: GameState = ai._state.deep_copy([])
	if board == null:
		return out
	var places := {}
	for a in ai._mine:
		places[a.location] = true
	var pids: Array = places.keys()
	pids.sort()
	for pid in pids:
		var fort := _is_fort(board.find_province(String(pid)))
		# 1. a commander with no units takes units, the biggest unled army first
		for id in _ids_at(board, pid, func(a): return a.commander != null and a.units.is_empty()):
			var lone := board.find_army(id)
			var host := _biggest_unled(board, pid)
			if lone == null or host == null:
				break
			var can: int = OfficerRules.command_of(lone.commander) + OVER
			if fort and host.units.size() > can:
				_give(board, MusterOrder.transfer(host.id, lone.id, _pick(host, can)), out)
			else:
				_give(board, MusterOrder.transfer(lone.id, host.id, [], true, 0), out)
		# 2. unled units join a led army: all of them in the field, as many as it can lead at a fort
		for id in _ids_at(board, pid, func(a): return OfficerRules.needs_leader(board, a)):
			var band := board.find_army(id)
			var lead := _most_room(board, pid)
			if band == null or lead == null:
				break
			if band.flame >= 0 and band.flame < lead.flame - (0 if fort else 1):
				continue  # a colder band would dim the host's flame
			var room: int = OfficerRules.command_of(lead.commander) + OVER - lead.units.size()
			if not fort or band.units.size() <= room:
				_give(board, MusterOrder.merge(band.id, lead.id), out)
			elif room > 0:
				_give(board, MusterOrder.transfer(band.id, lead.id, _pick(band, room)), out)
		# 3. the ruler leads one army: what nobody leads where it stands becomes one, when its build sends it to the field
		if _ruler_would_lead(board, String(pid)):
			var main := _biggest_unled(board, pid)
			for id in _ids_at(board, pid, func(a): return OfficerRules.needs_leader(board, a)):
				if main != null and id != main.id:
					var band := board.find_army(id)
					if band.flame >= main.flame:
						_give(board, MusterOrder.merge(id, main.id), out)
	if not out.is_empty():
		ai._stats["led_musters"] = out.size()
		ai._note("Finding leaders: %d of our bands and commanders come together where they stand, so that somebody leads them." % out.size())
	return out


func _give(board: GameState, order: MusterOrder, out: Array) -> void:
	if bool(MusterRules.apply(board, ai._fid, order).get("ok", false)):
		out.append(order)


func _ids_at(board: GameState, pid, wanted: Callable) -> Array:
	var ids := []
	for a in TurnResolver._sorted_armies(board):
		if a.owner == ai._fid and a.location == String(pid) and a.ruler == null and wanted.call(a):
			ids.append(a.id)
	return ids


func _biggest_unled(board: GameState, pid) -> Army:
	var best: Army = null
	for id in _ids_at(board, pid, func(a): return OfficerRules.needs_leader(board, a)):
		var a := board.find_army(id)
		if best == null or a.units.size() > best.units.size():
			best = a
	return best


func _most_room(board: GameState, pid) -> Army:
	var best: Army = null
	var most := -999
	for id in _ids_at(board, pid, func(a): return a.commander != null and not a.units.is_empty()):
		var a := board.find_army(id)
		var room: int = OfficerRules.command_of(a.commander) - a.units.size()
		if room > most:
			best = a
			most = room
	return best


## `n` units of `a` for a leader, the last to join first; summoned creatures and mages stay with the rest while others can go.
func _pick(a: Army, n: int) -> Array:
	var idx := []
	for pass_two in [false, true]:
		for i in range(a.units.size() - 1, -1, -1):
			var odd: bool = a.units[i].type.summoned or MagicRules.is_mage(a.units[i].type)
			if idx.size() < n and odd == pass_two and not idx.has(i):
				idx.append(i)
	idx.sort()
	return idx


# --- who can march ----------------------------------------------------------------------------------------

func _ruler_would_lead(board: GameState, pid: String) -> bool:
	var r: Army = ai._ruler
	if r == null or r.location != pid or ai._ruler_role() != "field" or ai._rite.standing.has(r.id):
		return false
	var p := board.find_province(pid)
	return not (p != null and p.fort_level > 0 and p.owner == ai._fid and not ai._foes_at(pid).is_empty())  # inside a siege it stays


## After the musters: every army nobody leads has its job, which is to hold.
func begin() -> void:
	if not on:
		return
	_host = ""
	if ai._ruler != null and _ruler_would_lead(ai._state, ai._ruler.location):
		var main := _biggest_unled(ai._state, ai._ruler.location)
		if main != null:
			_host = main.id
	for a in ai._mine:
		if not can_go(a):
			ai._hold(a)


## The ruler goes where the army it leads goes, when it can fight there without throwing itself away (AIPlayer._ruler_spot); otherwise both
## stay, unless staying is worse. True when that settles the ruler's move.
func ruler_leads() -> bool:
	if not on or _host.is_empty() or ai._ruler == null or not ai._moves.has(_host):
		return false
	var dest := String(ai._moves[_host])
	var via := String(ai._vias.get(_host, ""))
	var spot: Dictionary = ai._ruler_spot(dest)
	var army: Army = ai._state.find_army(_host)
	if not bool(spot.ok):
		ai._hold(army)
		var here: Dictionary = ai._ruler_spot(ai._ruler.location)
		if bool(here.ok) or float(here.rate) >= float(spot.rate):
			return false  # both stay; the ruler's own move is planned as ever
		ai._move(army, dest, via)
	ai._move(ai._ruler, dest, via)
	ai._stats.ruler_moves += 1
	ai._stats["ruler_led"] = 1
	var who := RulerRules._cap(RulerRules.current_name(ai._state, ai._fid))
	ai._note_top("%s leads %s to %s." % [who, ai._army_names([army]), ai._province_name(dest)])
	return true


## Puts the ruler's march first among `ids`, and takes back the march of the army it leads when the two no longer go together.
func settle(ids: Array) -> void:
	if not on or ai._ruler == null:
		return
	if ai._moves.has(_host) and String(ai._moves.get(ai._ruler.id, "")) != String(ai._moves[_host]):
		ai._stats["ruler_parted"] = 1
		ids.erase(_host)
		ai._hold(ai._state.find_army(_host))
	if ids.has(ai._ruler.id):
		ids.erase(ai._ruler.id)
		ids.push_front(ai._ruler.id)


# --- leaders on the way -------------------------------------------------------------------------------------

## Units that wait for a leader in the field: [Army], the biggest first.
func _waiting_field(least: int) -> Array:
	var out: Array = waiting(ai._mine).filter(func(a): return a.units.size() >= least and a.location != ai._me.capital)
	out.sort_custom(func(x, y): return x.units.size() > y.units.size() or (x.units.size() == y.units.size() and x.id < y.id))
	return out


func send() -> void:
	if not on:
		return
	var served := {}
	for lone in ai._mine:
		if lone.commander == null or not lone.units.is_empty() or ai._busy.has(lone.id):
			continue
		var goal: Army = null
		for w in _waiting_field(FIELD_MIN):
			if served.has(w.location) or w.location == lone.location:
				continue
			if goal == null or ai._d(lone.location, w.location) < ai._d(lone.location, goal.location):
				goal = w
		if goal == null:
			if _is_fort(ai._state.find_province(lone.location)):
				ai._hold(lone)  # this turn's recruits join it here
			continue
		var step: String = _step(lone, goal.location)
		if step.is_empty():
			continue
		served[goal.location] = true
		ai._move(lone, step)
		ai._stats["leaders_sent"] = int(ai._stats.get("leaders_sent", 0)) + 1
		ai._note("Sending %s to lead our %d units at %s." % [OfficerRules.short_name(lone.commander), goal.units.size(), ai._province_name(goal.location)])
	for w in _waiting_field(RESCUE_MIN):
		if served.has(w.location) or not ai._foes_at(w.location).is_empty():
			continue
		var near: Array = ai._free_next_to(w.location).filter(func(a): return a.commander != null and a.units.size() <= w.units.size() + 2)
		if near.is_empty():
			continue
		near.sort_custom(func(x, y): return x.units.size() < y.units.size() or (x.units.size() == y.units.size() and x.id < y.id))
		ai._move(near[0], w.location)
		served[w.location] = true
		ai._stats["leaders_sent"] = int(ai._stats.get("leaders_sent", 0)) + 1
		ai._note("%s fetches our units at %s, whom nobody leads." % [RulerRules._cap(ai._army_names([near[0]])), ai._province_name(w.location)])


## A commander's step toward `target`: straight to it when it is next door and no rival stands there, else through land no rival's army can
## reach this turn, our own first.
func _step(lone: Army, target: String) -> String:
	var d: int = ai._d(lone.location, target)
	var best := ""
	var best_key := 999
	for n in ai._nbrs.get(lone.location, []):
		if ai._d(n, target) != d - 1 or not ai._foes_at(n).is_empty() or ai._holds.has(n):
			continue
		if n != target and not ai._threats_to(n).is_empty():
			continue
		var key := 0 if ai._state.find_province(n).owner == ai._fid else 1
		if key < best_key:
			best = n
			best_key = key
	return best


# --- hiring ------------------------------------------------------------------------------------------------

## The commander to hire this turn, or null. `base`: our armies that stand in the capital after this turn's moves; `gold` what is left.
func hire(base: Array, gold: int) -> UnitType:
	if not on or not AIPlayer.hire_commanders:
		return null
	if ai._mine.any(func(a): return a.commander != null and a.units.is_empty() and not ai._moves.has(a.id)):
		return null  # one of ours still looks for units
	var home := 0
	for a in base:
		if OfficerRules.needs_leader(ai._state, a):
			home += ai._wax.command(a.units)  # 12-31: the horde needs little telling
	var far := 0
	for a in waiting(ai._mine):
		if a.location != ai._me.capital:
			far = maxi(far, ai._wax.command(a.units))
	var need := maxi(home, far)
	if need < HIRE_MIN:
		return null
	var best: UnitType = null
	var best_worth := 0
	for k in OfficerRules.kinds(ai._me):
		var price: int = ai._price(k)
		if k.cost <= 0 or price > gold or OfficerRules.is_caster(k):
			continue
		var worth: int = mini(need, int(OfficerData.COMMAND.get(k.id, OfficerData.COMMAND_OTHER)) + OVER) * UNIT_GOLD - price
		if ai._wax.on:
			worth -= price / 2  # 12-31: the same wax would buy an elite
		if worth > best_worth:
			best = k
			best_worth = worth
	return best

