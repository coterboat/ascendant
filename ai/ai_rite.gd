class_name AIRite
extends RefCounted
## The computer and the Ascension (RiteRules; 12-23, docs/cloud-run-1223-ending.md). A part of AIPlayer, like AILand: attached for one plan and
## asked at a few places. It does nothing in a game with another ending. It reads what every seat may read (the rites are public, and their
## places are in clear sight) and its own view; no draw from the seat's RNG.
##
## Going for it:
##   goal          close to earning it, or having earned it, with no Noonmark of ours: the main army's objective is the nearest one.
##   stand         the main army and enough others to hold gather at our Noonmark, and stay there while the rite runs.
##   ruler_step    the ruler goes to the Noonmark with them, and never leaves a running rite.
##   orders        the order to begin, once the ruler and enough guards stand there.
## Going against it:
##   oppose        a rival ascends: armies that can still get there in time march on the place, mass next to it, and attack when the odds are
##                 what NEED asks; the fewer turns are left, the less it asks. On the last turn everything next to it goes in.
## Armies that are too far to matter play on as always, so nobody turns passive on either side.

## The win chance an attack on the place asks for, by turns left; NEED_FAR above that. On the last turn, none.
const NEED := {1: 0.0, 2: 0.3, 3: 0.4}
const NEED_FAR := 0.5
## How strong our guard at the place must be against the nearest rivals and the next host: to begin, and to stop calling more.
const BEGIN_RATIO := 1.1
const GUARD_RATIO := 1.35
## How far a rival's army counts as a threat to the place, and how far we call guards from.
const THROUGH := 0.4
const RACE_LOST := 4
## From this many turns before the end nothing calls the marching armies back, the capital's cover included.
const COMMIT := 5
## An army this near the place stays near it.
const MENACE := 2
const THREAT_REACH := 2
const CALL_REACH := 3
## Close to earning it: this many provinces short.
const NEARLY := 2
## This many turns before the Noonmarks wake the ruler and its guard may gather at one; earlier they have better things to do.
const EARLY := 3

var ai: AIPlayer = null
var on := false
var rival := ""  # the rival whose rite is nearest its end
var place := ""  # where
var left := 0  # turn ends until it is done, at full speed
var ours := {}  # our own rite, {} for none
var site := ""  # the Noonmark we go for or hold
var ready := false  # we have earned it and may begin
var breaking := false  # armies are going in, and nothing may call them back
var standing := {}  # army id -> true: the guard of a rite that runs, or is about to, which the capital's cover leaves where it stands
var _sent := {}  # army id -> [army, province]
var _begin := false


func attach(p_ai: AIPlayer) -> void:
	ai = p_ai
	read()


func read() -> void:
	var s := ai._state
	on = RiteRules.in_play(s)
	rival = ""
	place = ""
	left = 0
	ours = {}
	site = ""
	ready = false
	breaking = false
	standing = {}
	_sent = {}
	_begin = false
	if not on:
		return
	for fid in RiteRules.order(s):
		if String(fid) != ai._fid:
			rival = String(fid)
			place = String(RiteRules.rite_of(s, rival).province)
			# at full speed: a rite slowed by another doubles its pace the turn that one ends, so nobody counts on the slow turns
			left = maxi(1, ceili((2 * RiteRules.turns_of(s, rival) - int(RiteRules.rite_of(s, rival).done)) / 2.0))
			break
	ours = RiteRules.rite_of(s, ai._fid)
	var e := RiteRules.earned(s, ai._fid)
	var wake := RiteRules.wakes_on(s)
	if ours.is_empty() and wake > 0 and wake - (s.current_turn + 1) > EARLY:
		return  # the Noonmarks sleep for a good while yet: a ruler waiting at one is a target
	ready = ours.is_empty() and bool(e.earned) and RiteRules.rests_until(s, ai._fid) == 0
	if not ours.is_empty():
		site = String(ours.province)
	elif RiteRules.rests_until(s, ai._fid) == 0 and (ready or int(e.land) >= int(e.need) - NEARLY):
		site = _best_site()


func end() -> void:
	ai = null
	_sent = {}


## The Noonmark to go for: ours before anyone's, then the nearest to our capital and our ruler.
func _best_site() -> String:
	var s := ai._state
	var best := ""
	var best_score := 1e9
	for pid in RiteRules.sites(s):
		var p := s.find_province(String(pid))
		var score := float(ai._bfs(ai._me.capital).get(p.id, 99))
		var army := RulerRules.ruler_army(s, ai._fid)
		if army != null:
			score += 0.5 * float(ai._bfs(army.location).get(p.id, 99))
		if p.owner != ai._fid:
			score += 3.0 + (2.0 if s.garrison_at(p.id) != null else 0.0)
		if score < best_score - 0.0001:
			best = p.id
			best_score = score
	return best


func _owned() -> bool:
	return not site.is_empty() and ai._state.find_province(site).owner == ai._fid


# --- against it ------------------------------------------------------------------------------------------------------------

func oppose() -> void:
	if not on or rival.is_empty():
		return
	var s := ai._state
	var home: String = ai._me.capital
	var last := left <= 1
	# Our own rite ends later than theirs: guarding it wins nothing, so in the last turns its guard marches too.
	var losing := not ours.is_empty() and left <= RACE_LOST and RiteRules.turns_left(s, rival) < RiteRules.turns_left(s, ai._fid)
	var near := []
	var far := []
	for a in ai._mine:
		if ai._busy.has(a.id) or a.units.is_empty() or (not ours.is_empty() and a.location == site and not losing):
			continue
		var d := ai._d(a.location, place)
		if a.location == home and not last and (left > d + 2 or ai._level == "easy"):
			continue  # the garrison goes when waiting any longer would come too late: they win anyway if nobody stops them
		if d == 1:
			near.append(a)
		elif d >= 2 and d <= left:
			far.append(a)
	var march := int(RiteRules.rite_of(s, rival).march) if int(RiteRules.rite_of(s, rival).march_turn) == s.current_turn + 1 else 0
	if not near.is_empty():
		var rate := _rate(near, march)
		var need := ai._risk(float(NEED.get(left, NEED_FAR)))
		var more: bool = left == 2 and far.any(func(a): return ai._d(a.location, place) == 2)  # wait a turn for them: next turn is the last
		if last or (rate >= need and not more) or rate >= AIPlayer.LIKELY_WIN:
			for a in near:
				ai._move(a, place)
				_sent[a.id] = [a, place]
			ai._stats["rite_attacks"] = 1
			ai._note_top("Marching on %s to stop %s of %s: %s." % [ai._province_name(place), RiteRules.rite_name(rival), ai._faction_name(rival),
				"it is done when this turn ends" if last else "about %d%% to win there" % PortableMath.round_i(rate * 100.0)])
		else:
			for a in near:
				if ai._safe_at(near, a.location) or left <= 2:
					ai._hold(a)
			ai._note_top("Gathering next to %s to stop %s: not strong enough yet (about %d%%), %d turns left." % [ai._province_name(place),
				RiteRules.rite_name(rival), PortableMath.round_i(rate * 100.0), left])
	breaking = left <= COMMIT
	for a in far:
		var step := _step(a, far.filter(func(b): return b.location == a.location))
		if not step.is_empty():
			ai._move(a, step)
			_sent[a.id] = [a, step]
			ai._stats["rite_marches"] = int(ai._stats.get("rite_marches", 0)) + 1


## Our chance against who holds the place: the ascender's armies there and next to it, less what this turn's host will have cost them.
func _rate(att: Array, march: int) -> float:
	var there := ai._foes_at(place).filter(func(a): return a.owner == rival)
	if there.is_empty():
		return 0.95
	var helpers := ai._foes_next_to(place).filter(func(a): return a.owner == rival)
	var ratio := ai._ratio(att, there + helpers, 1.0, ai._ground_bonus(place))
	if march > 0:
		var n := 0
		for a in there:
			n += a.units.size() + 1
		ratio *= 1.0 + minf(1.0, float(march) / maxi(1, n))
	return ai._rate_from_ratio(ratio)


## One step nearer the place for `a`, judged with everyone who goes from there (`together`): a safe one. When waiting would come too late:
## any that nobody stands on, else through whoever bars the road, where the odds are best (THROUGH, less with every turn gone); and when even
## that is hopeless, stand rather than wander off.
func _step(a: Army, together: Array) -> String:
	var step := ai._step_toward(a.location, place, together)
	var d := ai._d(a.location, place)
	if not step.is_empty():
		return step
	# Nobody who has come close goes home again for want of a safe step: they stand there and threaten (a fresh player saw the same army come
	# to the border and turn back three times, and stopped being afraid of it).
	var wait: String = a.location if d <= MENACE and ai._safe_at(together, a.location) else ""
	if left > d + 2:
		return wait
	var best := ""
	var best_rate := THROUGH if left > d else 0.0
	for n in ai._nbrs.get(a.location, []):
		if ai._d(n, place) != d - 1:
			continue
		var held := not ai._foes_at(n).is_empty()
		if not held and ai._state.garrison_at(n) == null:
			return n
		var rate := float(ai._attack_rate(together, n).rate) if held else ai._hold_rate(together, n)
		if rate > best_rate:
			best = n
			best_rate = rate
	return best if not best.is_empty() else (a.location if left <= d + 1 else wait)


## The marches nothing may call back: the last chance to stop a rival, and the guard of our own rite.
func march_on() -> void:
	if not breaking:
		return
	for id in _sent:
		ai._move(_sent[id][0], String(_sent[id][1]))


# --- for it -------------------------------------------------------------------------------------------------------------------

## The main army's objective while we want a Noonmark we don't hold, or "".
func goal() -> String:
	return "" if not on or site.is_empty() or _owned() or not rival.is_empty() else site


## Who could come at `pid`: every rival army within THREAT_REACH, and the host that marches next (the first one, before we begin).
func _threat(pid: String) -> Array:
	var s := ai._state
	var out := ai._foes.filter(func(a): return ai._d(a.location, pid) <= THREAT_REACH)
	if RiteRules.marches(s):
		var n: int = int(ours.march) if not ours.is_empty() else RiteRules.march_size(RiteRules.fighters_of(s, ai._fid), 0)
		out = out + [RiteRules.march_army(s, pid, n)]
	return out


func _strength(guard: Array, threat: Array) -> float:
	return 0.0 if guard.is_empty() else ai._ratio(guard, threat, ai._ground_bonus(site), 1.0)


## After the capital's defence, before the attacks: the guard of our Noonmark, called and kept until it is strong enough.
func stand() -> void:
	if not on or not _owned() or (ours.is_empty() and not ready):
		return
	var threat := _threat(site)
	var free := ai._mine.filter(func(a): return not ai._busy.has(a.id) and not a.units.is_empty() and a.location != ai._me.capital \
		and ai._d(a.location, site) <= (CALL_REACH if ours.is_empty() else maxi(CALL_REACH, RiteRules.turns_left(ai._state, ai._fid) - 1)))
	var power := {}
	for a in free:
		power[a.id] = ai._army_power(a)
	free.sort_custom(func(x, y):  # who stands there first, then the strongest, the nearest breaking ties
		var hx := 0 if x.location == site else 1
		var hy := 0 if y.location == site else 1
		if hx != hy:
			return hx < hy
		if absf(power[x.id] - power[y.id]) > 0.001:
			return power[x.id] > power[y.id]
		return x.id < y.id)
	var guard := []
	for a in free:
		if _strength(guard, threat) >= GUARD_RATIO:
			break
		if a.location == site:
			ai._hold(a)
		else:
			var step := site if ai._d(a.location, site) == 1 else ai._step_toward(a.location, site, [a])
			if step.is_empty():
				continue
			ai._move(a, step)
		guard.append(a)
	if guard.is_empty():
		return
	for a in guard:
		standing[a.id] = true
	if ours.is_empty():
		var there := guard.filter(func(a): return a.location == site or ai._d(a.location, site) == 1)
		var ruler := ai._ruler
		_begin = RiteRules.wakes_on(ai._state) == 0 and ruler != null and ruler.location == site and _strength(there, threat) >= BEGIN_RATIO
		ai._note_top("%s: %s gathers at %s." % ["Beginning %s" % RiteRules.rite_name(ai._fid) if _begin else "Making ready for %s" % RiteRules.rite_name(ai._fid),
			ai._army_names(guard), ai._province_name(site)])
	else:
		ai._note_top("Holding %s for %s, %d turns to go: %s stands there." % [ai._province_name(site), RiteRules.rite_name(ai._fid),
			RiteRules.turns_left(ai._state, ai._fid), ai._army_names(guard)])


## Whether the ruler's move is decided here: it stays with a running rite, and goes to the Noonmark when we have earned it.
func ruler_step() -> bool:
	if not on or ai._ruler == null or not _owned() or (ours.is_empty() and not ready):
		return false
	var here: String = ai._ruler.location
	if here == site:
		if not ours.is_empty() or _begin or bool(ai._ruler_spot(site).ok):
			ai._hold(ai._ruler)
			return true
		return false
	if not ours.is_empty():
		return false
	for o in ai._ruler_steps(site, "to begin %s at %s" % [RiteRules.rite_name(ai._fid), ai._province_name(site)]):
		var spot := ai._ruler_spot(String(o.to))
		if not bool(spot.ok):
			continue
		var via := String(o.via)
		if not via.is_empty() and not RulerRules.road_vias(ai._state, ai._fid, ai._ruler.id, o.to).has(via):
			via = ""
		ai._move(ai._ruler, String(o.to), via)
		ai._stats.ruler_moves += 1
		return true
	return false


func orders(out: Array) -> Array:
	if not _begin or _strength(ai._armies_ending_at(site), _threat(site)) < BEGIN_RATIO:
		return []  # what was planned after the guard was counted has called some of it away
	if OrderBook.ruler_marches(ai._state, ai._fid, out) or not RiteRules.check_begin(ai._state, ai._fid).is_empty():
		return []
	return [RiteOrder.new()]
