class_name ThreatWatch
extends RefCounted
## Newcomer round 16: the capital fell on turn 18 to an army whose plates had read "≈25" and "≈40" for four turns, and nothing said they
## were coming. The danger lines and the war horn speak when an enemy could strike THIS turn (Forecast.dangers); this looks two and three
## turns out: "the Clans can reach your capital in 2 turns with about 38".
##
## A rival counts when the armies of theirs you can see within that many steps of your capital, all together, would not be a likely win
## for what holds the capital now. The fight is Forecast's own danger battle (its test seeds, the top of a glimpse's range, the walls),
## as if those armies already stood next door. Pure and fog-safe: it reads the viewer's own view, never a remembered army, and nothing
## in the rules or the computer player reads it.

## How far ahead it looks, in turns (steps along the neighbour links, one a turn). One turn is Forecast.dangers' own.
const HORIZON := 3
## A threat already told is told again when it comes nearer, or grows by this much.
const GROWTH := 1.5
## A threat out of sight this many turns is forgotten: if it comes back, it is news again.
const FORGET_AFTER := 4
## Fewer fighters than this on the way is a raid, not a threat to a capital (measured on computer games: bands of 1-3 passing an empty
## capital were most of the false alarms). Next door, Forecast.dangers still names them.
const MIN_FIGHTERS := 5
const CODEX := "threat_watch"

static var _cache := {}


## The threats to `viewer`'s capital on its own view `state`, nearest first: [{"rival", "turns" (2..HORIZON), "fighters" (theirs, as
## seen), "approx" (a glimpse in it), "ours" (yours there now), "armies" (ids), "at" (the province of the biggest), "odds" (yours),
## "province" (the capital), "title", "text"}]. A rival who could already strike this turn is left to Forecast.dangers.
static func threats(state: GameState, viewer: String) -> Array:
	var f := state.find_faction(viewer) if state != null else null
	var cap := state.find_province(f.capital) if f != null else null
	if cap == null or cap.owner != viewer:
		return []
	var steps := FogRules.distances(state, cap.id, HORIZON)
	var near := {}  # rival -> [armies], every one within the horizon
	for a in state.armies:
		if a.owner == viewer or a.owner == IndependentData.FACTION_ID or not steps.has(a.location) \
				or String(a.seen.get("level", "")) == FogData.MEMORY or Forecast.fighters_of(a) <= 0:
			continue
		if not near.has(a.owner):
			near[a.owner] = []
		near[a.owner].append(a)
	if near.is_empty():
		return []
	var key := _key(state, viewer, cap, near)
	if _cache.has(key):
		return _cache[key]
	var now := {}
	for d in Forecast.dangers(state, viewer, cap.id):
		now[String(d.faction)] = true
	var out := []
	var rivals: Array = near.keys()
	rivals.sort()
	for fid in rivals:
		if now.has(fid) or near[fid].any(func(a): return a.location == cap.id):
			continue  # it can strike this turn, or is at the walls: the danger lines and the siege notice say so
		for turns in range(2, HORIZON + 1):
			var armies: Array = near[fid].filter(func(a): return int(steps[a.location]) <= turns)
			if not armies.any(func(a): return int(steps[a.location]) == turns):
				continue  # nobody new since the step before, which was no threat
			if int(WarHorn.seen_size(state, armies.map(func(a): return a.id)).fighters) < MIN_FIGHTERS:
				continue
			var danger := _danger_if_next_door(state, viewer, cap, String(fid), armies)
			if not danger.is_empty():
				out.append(_threat(state, viewer, cap, String(fid), armies, turns, danger))
				break
	out.sort_custom(func(x, y): return int(x.turns) < int(y.turns) if int(x.turns) != int(y.turns) else int(x.fighters) > int(y.fighters))
	if _cache.size() > 64:
		_cache.clear()
	_cache[key] = out
	return out


## Forecast's danger at the capital if `armies` stood next door this turn, against what holds it now; {} for a likely win.
static func _danger_if_next_door(state: GameState, viewer: String, cap: Province, fid: String, armies: Array) -> Dictionary:
	var mine := state.armies.filter(func(a): return a.owner == viewer and a.location == cap.id)
	if mine.is_empty():
		return {"kind": "open", "odds": {}}
	var ids := armies.map(func(a): return a.id)
	var top := state
	if Forecast.is_fog_view(state):
		var places := {}
		for a in armies:
			places[a.location] = true
		for pid in places:
			top = Forecast.top_of_range(top, viewer, String(pid))
	if top == state:
		top = state.deep_copy()
	if top == null:
		return {}
	var there: Array = top.armies.filter(func(a): return ids.has(a.id))
	var step := _last_step(top, cap)
	# Whoever stands there is lifted off the test board. An army of the viewer's left in place made the board one no game allows, the test
	# battle could not be fought, and the warning was dropped without a word: 52 of the Crown two turns off, and the capital fell on the next
	# (players, round 5, Candlewake t24).
	top.armies = top.armies.filter(func(a): return ids.has(a.id) or a.location != step.id)
	for a in there:
		a.location = step.id
		a.seen = {}  # already at the top of its range: not raised a second time
	var p := top.find_province(cap.id)
	return Forecast._danger_from(top, viewer, p, fid, there, top.armies.filter(func(a): return a.owner == viewer and a.location == cap.id))


## The neighbour of the capital the test puts them in: one with no fort where there is one, for an army at a fort is a siege.
static func _last_step(state: GameState, cap: Province) -> Province:
	for pid in cap.neighbors:
		if state.find_province(pid).fort_level <= 0:
			return state.find_province(pid)
	var p := state.find_province(cap.neighbors[0])
	p.fort_level = 0
	p.has_fort = false
	p.walls = 0
	p.siege_since = 0
	return p


static func _threat(state: GameState, viewer: String, cap: Province, fid: String, armies: Array, turns: int, danger: Dictionary) -> Dictionary:
	var ids := armies.map(func(a): return a.id)
	var seen := WarHorn.seen_size(state, ids)
	var ours := WarHorn.fighters_at(state, viewer, cap.id)
	var biggest: Army = armies[0]
	for a in armies:
		if Forecast.fighters_of(a) > Forecast.fighters_of(biggest):
			biggest = a
	var at := state.find_province(biggest.location)
	var who := TurnReportText.faction_short(state, fid)
	var n := int(seen.fighters)
	var fighters := "about %d fighter%s" % [n, "" if n == 1 else "s"]
	var verdict := "No army of yours holds it now" if ours <= 0 else "The %d you have there now: %s" % [ours, Forecast.odds_short(danger.odds).replace("won ", "you won ")]
	var text := "%s can reach %s, your capital, in %d turns with %s (%s at %s). %s. Bring an army home, recruit there, or stand in their way." % [
		RulerRules._cap(who), cap.name, turns, fighters, "all of them" if armies.size() == 1 else "the most", at.name if at != null else "sea", verdict]
	return {"rival": fid, "turns": turns, "fighters": n, "approx": bool(seen.approx), "ours": ours, "armies": ids, "at": biggest.location,
		"odds": danger.odds, "province": cap.id, "text": text,
		"title": "%s can reach %s in %d turns" % [RulerRules._cap(who), cap.name, turns]}


## The ones of `list` (threats()) worth a notice on `turn`, and `told` ({rival: {"turns", "fighters", "turn"}}) brought up to date: a rival
## not told yet, one nearer than when it was told, or one grown by GROWTH.
static func news(list: Array, told: Dictionary, turn: int) -> Array:
	for fid in told.keys():
		if turn - int(told[fid].turn) > FORGET_AFTER:
			told.erase(fid)
	var out := []
	for t in list:
		var fid := String(t.rival)
		var was: Dictionary = told.get(fid, {})
		if was.is_empty() or int(t.turns) < int(was.turns) or float(t.fighters) >= GROWTH * float(was.fighters):
			out.append(t)
			told[fid] = {"turns": int(t.turns), "fighters": int(t.fighters), "turn": turn}
		else:
			was["turn"] = turn
	return out


static func _key(state: GameState, viewer: String, cap: Province, near: Dictionary) -> String:
	var parts := ["%d|%s|%s|%d|%d" % [state.current_turn, viewer, cap.id, cap.walls, cap.fort_level]]
	var armies := state.armies.filter(func(a): return a.owner == viewer and a.location == cap.id)
	for fid in near:
		armies.append_array(near[fid])
	for a in armies:
		var hp := 0
		for u in a.units:
			hp += u.current_hp
		parts.append("%s@%s:%d/%d/%d/%s" % [a.id, a.location, a.units.size(), hp, 1 if a.ruler != null else 0, JSON.stringify(a.seen)])
	return "|".join(parts)
