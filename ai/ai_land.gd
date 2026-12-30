class_name AILand
extends RefCounted
## The computer and the land win (LandWin, games of three; docs/cloud-run-1222-landwin.md). A part of AIPlayer, like AISieges and AIWick:
## AIPlayer attaches it for one plan and asks it at a few places. It runs only with AIPlayer.land_play "hold" (the switch) in a game with
## the land win; with the switch off the computer plays the race as it did before (AIPlayer._read_land), and every other game is untouched. It reads who owns what, which every seat sees under fog, and otherwise only the seat's own view. No
## draw from the seat's RNG.
##
## Playing against it:
##   * break_claim   a rival holds the share and wins when this turn ends: before anything else, our armies march on enough of its
##                   provinces to bring it under, the surest first, leaving the garrison of the capital for last. Nothing calls them
##                   back (_cover_capital stands aside): if nobody breaks it the game is over anyway.
##   * nearer        a rival that is close, or holds it with turns left, counts as nearer when the main army picks whom to march on.
##   * capture_bonus its provinces are worth more to take.
## Playing for it:
##   * racing        from RACE_FROM provinces short of the share, every province is worth more, the main army may turn aside for one,
##                   and an army with nothing to take next door walks to the nearest one it can take (land_step) before it masses.
##   * close_out     when the provinces our free armies can walk into this turn, or this turn and next, make up the share, they go: before
##                   any of them asks whether to pull back, rest or mass. The capital's defence and its cover still come first.
##   * hold_claim    holding the share, our free armies stand on the threatened provinces we need before they go anywhere else.

## How far short of the share a computer starts taking land for its own sake (8 of 18 on Noonfork).
const RACE_FROM := 4
## What one more province is worth to the race, on top of its gold: ours while we race, and a close rival's while it does.
const RACE_WORTH := 6.0
const DENY_WORTH := 10.0
## How many moves nearer a rival's capital counts: close to the share, and holding it.
const NEAR_STEPS := 2
const HOLDING_STEPS := 3
## A break aims for this many provinces more than it needs, in expected captures: the rival takes land this turn too.
const SPARE := 0.75
## An unguarded province the rival's armies could still reach this turn is taken at most this surely.
const OPEN_RATE := 0.95
## A chance below this is not worth an army, even now.
const FAINT := 0.1
## hold_claim: an army stands on a threatened province when it is at least this strong against what can reach it there.
const STAND_RATIO := 0.8
const STEP_REACH := 3
## close_out: this turn's captures must be expected to come within this much of the share when they alone finish it...
const CLOSE_SLACK := 0.5
## ...and a province left for next turn counts for this much of one, since the rivals move in between.
const NEXT_TURN := 0.5
const HOLDING := "holding"
const CLOSE := "close"

var ai: AIPlayer = null
var on := false
var rival := ""  # the rival that is close or holds the share, "" for none
var rival_stage := ""
var racing := false  # we are within RACE_FROM of the share, or hold it
var holding := false  # we hold the share now
var breaking := false  # break_claim sent armies this turn
var closing := false  # close_out sent armies this turn
var standing := {}  # army id -> true: hold_claim's armies, which the capital's cover leaves where they stand
var _sent := {}  # army id -> [the army, the province it breaks]


func attach(p_ai: AIPlayer) -> void:
	ai = p_ai
	read()


## Reads the race from the state (again after a rebase: the land is the same, the state object is not).
func read() -> void:
	var s := ai._state
	on = LandWin.in_play(s) and AIPlayer.land_play == "hold"
	rival = ""
	rival_stage = ""
	racing = false
	holding = false
	breaking = false
	closing = false
	_sent = {}
	standing = {}
	if not on:
		return
	var front := LandWin.leader(s)  # who holds the share, else whoever is nearest it within LandWin.NEAR
	if front.is_empty():
		for f in ai._sorted_factions():
			if LandWin.land(s, f.id) >= LandWin.need(s) - LandWin.NEAR and (front.is_empty() or LandWin.land(s, f.id) > LandWin.land(s, front)):
				front = f.id
	if not front.is_empty() and front != ai._fid:
		rival = front
		rival_stage = HOLDING if LandWin.leader(s) == front else CLOSE
	holding = LandWin.leader(s) == ai._fid
	racing = LandWin.land(s, ai._fid) >= LandWin.need(s) - RACE_FROM


func end() -> void:
	ai = null
	_sent = {}


## Whether a rival wins when this turn ends unless its land is broken.
func last_turn() -> bool:
	return on and rival_stage == HOLDING and LandWin.held(ai._state, rival) >= LandWin.HOLD - 1


# --- against it -----------------------------------------------------------------------------------

func break_claim() -> void:
	if not last_turn():
		return
	var s := ai._state
	var need := LandWin.land(s, rival) - LandWin.need(s) + 1
	var targets := []
	for p in ai._sorted_provinces():
		if p.owner != rival:
			continue
		if s.sieges and p.fort_level > 0 and p.walls > 0 and not ai._foes_at(p.id).is_empty():
			continue  # behind standing walls: it can't be taken by marching in this turn (AISieges storms it if it can)
		targets.append(p.id)
	var expected := 0.0
	var sent := []
	var names := []
	# The field armies first, the capital's garrison only when they are not enough (the easy computer keeps its garrison home).
	for with_home in ([false, true] if ai._level != "easy" else [false]):
		while expected < float(need) + SPARE:
			var best := {}
			for pid in targets:
				var near := ai._free_next_to(pid).filter(func(a): return with_home or a.location != ai._me.capital)
				var o := _way_in(pid, near)
				if o.is_empty() or float(o.rate) < FAINT:
					continue
				if best.is_empty() or float(o.rate) > float(best.rate) + 0.0001 \
						or (absf(float(o.rate) - float(best.rate)) <= 0.0001 and float(o.power) < float(best.power) - 0.0001):
					best = o
			if best.is_empty():
				break
			for a in best.armies:
				ai._move(a, best.pid)
				sent.append(a)
				_sent[a.id] = [a, best.pid]
			targets.erase(best.pid)
			names.append(ai._province_name(best.pid))
			expected += float(best.rate)
	if sent.is_empty():
		ai._note_top("The %s win by land when this turn ends, and no army of ours can reach land of theirs to stop it." % ai._faction_name(rival))
		return
	breaking = true
	ai._stats["land_breaks"] = names.size()
	ai._note_top("Stopping the %s, who win by land when this turn ends: %s %s on %s (%d of their provinces must fall)." % [
		ai._faction_name(rival), ai._army_names(sent), "marches" if sent.size() == 1 else "march", RulerRules._and_list(names), need])


## The capital's defence and the forts judge every army that stands there, the ones break_claim sent included, and may hold them: the
## march goes on.
func march_on() -> void:
	for id in _sent:
		ai._move(_sent[id][0], String(_sent[id][1]))


## How `near` (our free armies next to it) would take `pid` this turn: {"pid", "armies", "rate", "power"}, or {}. An unguarded
## province takes the fewest of them, weakest first, that stand up to what could reach it; a guarded one takes them all.
func _way_in(pid: String, near: Array) -> Dictionary:
	if near.is_empty():
		return {}
	if not ai._foes_at(pid).is_empty():
		return {"pid": pid, "armies": near, "rate": float(ai._attack_rate(near, pid).rate), "power": _power(near)}
	var by := near.duplicate()
	by.sort_custom(func(x, y):
		var px := ai._army_power(x)
		var py := ai._army_power(y)
		return px < py or (px == py and x.id < y.id))
	var threat := ai._threats_to(pid)
	var armies := []
	var rate := 0.0
	for a in by:
		armies.append(a)
		rate = OPEN_RATE if threat.is_empty() else minf(OPEN_RATE, ai._rate_from_ratio(ai._ratio(armies, threat, 1.0, 1.0)))
		if rate >= AIPlayer.LIKELY_WIN:
			break
	if not threat.is_empty():
		rate = maxf(rate, 0.5)  # they would have to guess this province among all of theirs
	return {"pid": pid, "armies": armies, "rate": rate, "power": _power(armies)}


func _power(armies: Array) -> float:
	var sum := 0.0
	for a in armies:
		sum += ai._army_power(a)
	return sum


## How many moves nearer `faction_id`'s capital counts when we pick whom to march on.
func nearer(faction_id: String) -> int:
	if not on or faction_id != rival:
		return 0
	return HOLDING_STEPS if rival_stage == HOLDING else NEAR_STEPS


# --- for it ---------------------------------------------------------------------------------------

## What taking `p` is worth to the race, in gold a turn.
func capture_bonus(p: Province) -> float:
	if not on:
		return 0.0
	return (RACE_WORTH if racing else 0.0) + (DENY_WORTH if not rival.is_empty() and p.owner == rival else 0.0)


## Whether the main army may turn aside from its road to take `p`.
func may_turn_aside(p: Province) -> bool:
	return on and (racing or (not rival.is_empty() and p.owner == rival))


## While we race: a safe step from `here` for `armies` toward the nearest province we could take, no army having `claimed` it, or "".
func land_step(here: String, armies: Array, claimed: Dictionary) -> String:
	if not on or not racing or armies.is_empty():
		return ""
	var best := ""
	var best_step := ""
	var best_d := STEP_REACH + 1
	var best_worth := -1.0
	for p in ai._sorted_provinces():
		if p.owner == ai._fid or claimed.has(p.id) or not ai._foes_at(p.id).is_empty():
			continue
		var d := ai._d(here, p.id)
		if d < 2 or d > STEP_REACH or d > best_d:
			continue  # next door is _best_capture's business
		var worth: float = float(p.income) + capture_bonus(p)
		if d == best_d and worth <= best_worth + 0.0001:
			continue
		if not ai._safe_at(armies, p.id) or ai._hold_rate(armies, p.id) < ai._risk(float(AIPlayer.HOLD_ATTACK_RATE[ai._level])):
			continue
		var step := ai._step_toward(here, p.id, armies)
		if step.is_empty():
			continue
		best = p.id
		best_step = step
		best_d = d
		best_worth = worth
	if best.is_empty():
		return ""
	claimed[best] = true
	ai._note("Taking land for the win: heading for %s (we hold %d of the %d provinces it takes)." % [ai._province_name(best),
		LandWin.land(ai._state, ai._fid), LandWin.need(ai._state)])
	return best_step


## The land win within reach: when the open provinces our free armies can take this turn make up the share, or this turn's and next
## turn's together do, each of those armies marches on one. Only then: a computer that takes land instead of every retreat wins too
## much with whoever leads most (docs/cloud-run-1223-ai.md, ASCENDANT_RETREAT). An army the capital's defence has given a job is not
## asked, and _cover_capital may still call one back: a capital that falls before the count is done loses the game.
func close_out() -> void:
	if not on or not AIPlayer.closes_land or holding or last_turn():
		return
	var s := ai._state
	var short := LandWin.need(s) - LandWin.land(s, ai._fid)
	if short <= 0 or short > RACE_FROM:
		return
	var free := ai._mine.filter(func(a): return not ai._busy.has(a.id))
	var now := _pair_off(free, {}, {})
	if now.is_empty():
		return
	var expected := 0.0
	var ends := {}
	for pid in now:
		expected += float(now[pid].rate)
		ends[now[pid].army.id] = pid
	if now.size() < short or expected < float(short) - CLOSE_SLACK:
		var next := _pair_off(free, ends, now)
		if now.size() + next.size() < short:
			return
		for pid in next:
			expected += float(next[pid].rate) * NEXT_TURN
		if expected < float(short) - CLOSE_SLACK:
			return
	closing = true
	var sent := []
	var names := []
	for pid in now:
		ai._move(now[pid].army, pid)
		sent.append(now[pid].army)
		names.append(ai._province_name(pid))
	ai._stats["land_closes"] = names.size()
	ai._stats.captures += names.size()
	ai._note_top("Finishing the win by land: %s %s on %s (we hold %d of the %d provinces it takes)." % [ai._army_names(sent),
		"marches" if sent.size() == 1 else "march", RulerRules._and_list(names), LandWin.land(s, ai._fid), LandWin.need(s)])


## One army for each open province next to where it stands (`ends`: army id -> where it stands instead, for next turn), as many
## provinces as can be paired: {province id: {"army", "rate"}}. `taken` holds the provinces already spoken for.
func _pair_off(armies: Array, ends: Dictionary, taken: Dictionary) -> Dictionary:
	var ways := {}  # province id -> [{"army", "rate", "power"}], the surest first
	for p in ai._sorted_provinces():
		if p.owner == ai._fid or taken.has(p.id) or not ai._foes_at(p.id).is_empty():
			continue
		var list := []
		for a in armies:
			if not ai._nbrs.get(p.id, []).has(String(ends.get(a.id, a.location))):
				continue
			var hold: float = ai._hold_rate([a], p.id)
			if hold < ai._risk(float(AIPlayer.HOLD_ATTACK_RATE[ai._level])):
				continue
			var way := _way_in(p.id, [a])
			list.append({"army": a, "rate": float(way.rate) * hold, "power": float(way.power)})
		if list.is_empty():
			continue
		list.sort_custom(func(x, y):
			if absf(x.rate - y.rate) > 0.0001:
				return x.rate > y.rate
			return x.power < y.power or (x.power == y.power and x.army.id < y.army.id))
		ways[p.id] = list
	var order: Array = ways.keys()
	order.sort_custom(func(x, y):
		var rx := float(ways[x][0].rate)
		var ry := float(ways[y][0].rate)
		return rx > ry if absf(rx - ry) > 0.0001 else x < y)
	var by_army := {}  # army id -> [province id, its way in]
	for pid in order:
		_pair(pid, ways, by_army, {})
	var out := {}
	for pid in order:
		for id in by_army:
			if by_army[id][0] == pid:
				out[pid] = by_army[id][1]
	return out


## Finds `pid` an army, moving the armies already paired to other provinces where that frees one.
func _pair(pid: String, ways: Dictionary, by_army: Dictionary, seen: Dictionary) -> bool:
	for way in ways[pid]:
		var id: String = way.army.id
		if seen.has(id):
			continue
		seen[id] = true
		if not by_army.has(id) or _pair(String(by_army[id][0]), ways, by_army, seen):
			by_army[id] = [pid, way]
			return true
	return false


## Holding the share: free armies stand on the threatened provinces, until enough land is safe to keep it.
func hold_claim() -> void:
	if not on or not holding:
		return
	var s := ai._state
	var open := []
	var safe := 0
	for p in ai._sorted_provinces():
		if p.owner != ai._fid:
			continue
		var threat := ai._threats_to(p.id)
		if threat.is_empty():
			safe += 1
			continue
		var there := ai._armies_ending_at(p.id)
		if not there.is_empty() and ai._ratio(there, threat, ai._ground_bonus(p.id), 1.0) >= STAND_RATIO and there.all(func(a): return ai._busy.has(a.id)):
			safe += 1
			continue
		open.append({"pid": p.id, "threat": threat, "power": _power(threat)})
	open.sort_custom(func(x, y): return x.power < y.power or (x.power == y.power and x.pid < y.pid))  # the cheapest to keep first
	var kept := []
	for o in open:
		if safe >= LandWin.need(s):
			break
		var free := ai._mine.filter(func(a): return not ai._busy.has(a.id) and ai._d(a.location, o.pid) <= 1)
		free.sort_custom(func(x, y):
			var hx := 0 if x.location == o.pid else 1
			var hy := 0 if y.location == o.pid else 1
			return hx < hy or (hx == hy and x.id < y.id))
		var guard := []
		var enough := false
		for a in free:
			guard.append(a)
			if ai._ratio(guard, o.threat, ai._ground_bonus(o.pid), 1.0) >= STAND_RATIO:
				enough = true
				break
		if not enough or not ai._foes_at(o.pid).is_empty():
			continue
		for a in guard:
			ai._move(a, o.pid)
			standing[a.id] = true
		kept.append(ai._province_name(o.pid))
		safe += 1
	if not kept.is_empty():
		ai._note_top("Holding on for the win by land: standing at %s (we need %d of the map's %d provinces when turn %d ends)." % [
			RulerRules._and_list(kept), LandWin.need(s), s.provinces.size(), s.current_turn + LandWin.HOLD - LandWin.held(s, ai._fid)])
