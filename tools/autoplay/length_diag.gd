extends SceneTree
## Ticket 11's diagnosis (docs/tickets-1210/11-game-length.md, 12-11): where the turns of a computer-only game go. Replays the games
## of tools/autoplay/pairs.gd (a pair of factions, both seat orders, every system on) or of tools/autoplay/three_way.gd (games of
## three on Noonfork), seeded exactly as those tools seed them, watching each turn's start through the simulator's opt-in
## `on_plan` hook (nothing in the game changes), and labels every turn with one phase:
##   marching     before the first siege of a seated rival's fort (the opening, the Free Holds, the field battles); "contact" is
##                the part of it before the first battle between two seated factions (a duel)
##   besieging    a siege of a seated faction's fort by a seated rival stood at the turn's start, or began this turn
##   last_capital a faction that goes on to lose had no fighters outside its capital from this turn's start until its capital fell
##                (its last field army was destroyed, or never left): the winner closing on the last capital
##   stalemate    after the first rival siege, with no rival siege standing and nobody down to its capital: manoeuvre and stand-off
## (last_capital wins over besieging.) It also keeps every rival siege (length, how it ended), the milestones (first duel, first
## rival siege, each loser's last field army, each capital fall), and the "ahead" turns: from the first turn's start from which
## the eventual winner held at least AHEAD_RATIO times the fighters of every faction still standing, and more provinces, to the
## end, with what each such turn was (sieging the capital, at the gate, a march away).
##
##   godot --headless --path . -s tools/autoplay/length_diag.gd -- --pair kingdom,beasts --seed 1 --games 30 --jsonl OUT.jsonl
##   godot --headless --path . -s tools/autoplay/length_diag.gd -- --three-way --seed 1 --games 60 [--from K --to M] --jsonl OUT.jsonl
##   godot --headless --path . -s tools/autoplay/length_diag.gd -- --report OUT.jsonl [MORE.jsonl ...] [--out REPORT.md]
## --only-order A>B plays one seat order of a pair; --turn-cap T (default 60). A game's "turns", "winner" and "finished" are the
## same as pairs.gd's / three_way.gd's for its seed and seats (the hook only reads), so a run can be checked against theirs.

const Simulator := preload("res://tools/autoplay/simulator.gd")
const PairMatrix := preload("res://tools/autoplay/pair_matrix.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

const AHEAD_RATIO := 2.0
const TARGET := 16  # the brief's upper aim (10-16 turns)
const PHASES := ["marching", "besieging", "last_capital", "stalemate"]
const FAR := 99

var _seats := []
var _snaps := {}  # turn -> the snapshot of the true state at that turn's start
var _provinces_total := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var report_at := args.find("--report")
	if report_at >= 0:
		var files := []
		var i := report_at + 1
		while i < args.size() and not args[i].begins_with("--"):
			files.append(args[i])
			i += 1
		var md := report(ThreeWay.read_lines(files))
		print(md)
		var out := ThreeWay._arg(args, "--out", "")
		if not out.is_empty():
			var f := FileAccess.open(out, FileAccess.WRITE)
			f.store_string(md + "\n")
			f.close()
		quit(0)
		return
	var first_seed := int(ThreeWay._arg(args, "--seed", "1"))
	var games := int(ThreeWay._arg(args, "--games", "30"))
	var cap := int(ThreeWay._arg(args, "--turn-cap", str(Simulator.TURN_CAP)))
	var path := ThreeWay._arg(args, "--jsonl", "")
	var f: FileAccess = null
	if not path.is_empty():
		f = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
		f.seek_end()
	var jobs := []  # [group, seed, seats, options]
	if args.has("--three-way"):
		var from := int(ThreeWay._arg(args, "--from", "0"))
		var to := int(ThreeWay._arg(args, "--to", str(games)))
		for g in range(from, mini(to, games)):
			var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
			jobs.append(["three_way", first_seed + g, seats, {"rulers": true, "paths": true, "magic": true, "sieges": true,
				"independents": true, "fog": true, "map": ThreeWay.MAP, "fog_probe": false}])
	else:
		var pair := ThreeWay._arg(args, "--pair", "kingdom,beasts").split(",")
		var only := ThreeWay._arg(args, "--only-order", "")
		var group := "%s|%s" % [pair[0], pair[1]]
		for seats in [[pair[0], pair[1]], [pair[1], pair[0]]]:
			if not only.is_empty() and only != "%s>%s" % seats:
				continue
			for s in range(first_seed, first_seed + games):
				jobs.append([group, s, seats, PairMatrix.SYSTEMS.duplicate()])
	for job in jobs:
		var t0 := Time.get_ticks_msec()
		var row := play(str(job[0]), int(job[1]), Array(job[2]), Dictionary(job[3]), cap)
		row["ms"] = Time.get_ticks_msec() - t0
		var line := JSON.stringify(row)
		print(line)
		if f != null:
			f.store_line(line)
			f.flush()
	quit(0)


## Plays one game with the hook on and returns its row: {"group", "seed", "seats", "finished", "draw", "winner", "turns",
## "labels" (one phase per turn, turn 1 first), "phases" ({phase: turns}), "contact" (turns before the first duel), "first_duel",
## "first_siege", "sieges" ([{"province", "owner", "besieger", "capital", "start", "end", "turns", "how"}]), "losers" ([{"faction",
## "fell", "last_field" (the turn its last field army was gone by, 0 if it never was), "waited"}]), "ahead" ({"from", "turns",
## "kinds": {kind: turns}}), "capital_taken" (the siege log's), "errors"}.
func play(group: String, game_seed: int, seats: Array, options: Dictionary, cap: int) -> Dictionary:
	_seats = seats
	_snaps = {}
	options["on_plan"] = _on_plan
	var r := Simulator.play_game(game_seed, seats, _ais(seats.size()), cap, Callable(), options)
	var T := int(r.turns)
	var sieges_log: Dictionary = r.get("sieges", {})
	# Losers and when they fell.
	var losers := []
	if seats.size() >= 3:
		for o in r.get("fallen_order", []):
			losers.append({"faction": str(o.faction), "fell": int(o.turn)})
	elif bool(r.finished) and not bool(r.draw) and not str(r.winner).is_empty():
		for fid in seats:
			if str(fid) != str(r.winner):
				losers.append({"faction": str(fid), "fell": T})
	elif bool(r.finished) and bool(r.draw):
		for fid in seats:
			losers.append({"faction": str(fid), "fell": T})
	# Each loser's last field army: the first turn k such that every snapshot from k to its fall shows no fighters outside its
	# capital; the army was gone by the end of turn k - 1. It counts as destroyed (turns k .. fell are spent on its last capital)
	# only when fewer than half of the fighters it had outside at turn k - 1's start turned up at home (else it came home: "home").
	for l in losers:
		var k := int(l.fell)
		while k >= 1 and _snaps.has(k) and int(_snaps[k].field.get(l.faction, 0)) == 0:
			k -= 1
		var first_bare := k + 1
		l["last_field"] = 0
		l["waited"] = 0
		l["bare_from"] = first_bare if first_bare <= int(l.fell) else 0
		l["how"] = "none"
		if first_bare > int(l.fell):
			continue
		if first_bare <= 1 or not _snaps.has(first_bare - 1) or not _snaps.has(first_bare):
			l.how = "never_out"
			continue
		var before: Dictionary = _snaps[first_bare - 1]
		var after: Dictionary = _snaps[first_bare]
		var out_before := int(before.field.get(l.faction, 0))
		var came_home := int(after.home.get(l.faction, 0)) - int(before.home.get(l.faction, 0))
		if float(came_home) * 2.0 >= float(out_before):
			l.how = "home"
			continue
		l.how = "destroyed"
		l.last_field = first_bare
		l.waited = int(l.fell) - first_bare + 1
	# Rival sieges, from the snapshots (standing at a turn's start) and the siege log (begun this turn).
	var sieges := _sieges(sieges_log, T)
	var first_siege := 0
	for sg in sieges:
		first_siege = int(sg.start) if first_siege == 0 else mini(first_siege, int(sg.start))
	var first_duel: int = int(r.duels[0]) if not Array(r.duels).is_empty() else 0
	var labels := []
	var counts := {}
	for p in PHASES:
		counts[p] = 0
	for t in range(1, T + 1):
		var label := "marching"
		if first_siege > 0 and t >= first_siege:
			label = "stalemate"
			if sieges.any(func(sg): return int(sg.start) <= t and t <= int(sg.end)):
				label = "besieging"
		if losers.any(func(l): return int(l.last_field) > 0 and int(l.last_field) <= t and t <= int(l.fell)):
			label = "last_capital"
		labels.append(label)
		counts[label] += 1
	var ahead := _ahead(str(r.winner), T, losers)
	return {"group": group, "seed": game_seed, "seats": seats, "finished": bool(r.finished), "draw": bool(r.draw),
		"winner": str(r.winner), "turns": T, "labels": labels, "phases": counts,
		"contact": (first_duel - 1) if first_duel > 0 else T, "first_duel": first_duel, "first_siege": first_siege, "sieges": sieges,
		"losers": losers, "ahead": ahead, "capital_taken": sieges_log.get("capital_taken", {}),
		"errors": Array(r.violations).size() + Array(r.errors).size() + Array(r.script_errors).size(),
		"land": _land(T), "provinces_total": _provinces_total}


## Each turn's start, the provinces each faction still standing held ([{faction id: n}], turn 1 first): what a land-share victory
## would have read (a readout of the games as played, not a rule).
func _land(T: int) -> Array:
	var out := []
	for t in range(1, T + 1):
		out.append(Dictionary(_snaps[t].provinces).duplicate() if _snaps.has(t) else {})
	return out


static func _ais(n: int) -> Array:
	var out := []
	for i in n:
		out.append("ai")
	return out


func _is_seat(fid: String) -> bool:
	return _seats.has(fid)


func _fighters(a: Army) -> int:
	return a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)


## The hook: the true state at each turn's start, read once per turn (the first seat's plan).
func _on_plan(turn: int, _fid: String, _view: GameState, truth: GameState, _orders: Array, _policy) -> void:
	if _snaps.has(turn):
		return
	var snap := {"field": {}, "home": {}, "provinces": {}, "sieges": [], "near": {}}
	_provinces_total = truth.provinces.size()
	var caps := {}
	for fid in _seats:
		var f := truth.find_faction(str(fid))
		if f == null or f.out_turn > 0:
			continue
		caps[str(fid)] = f.capital
		snap.field[str(fid)] = 0
		snap.home[str(fid)] = 0
		snap.provinces[str(fid)] = 0
	for p in truth.provinces:
		if snap.provinces.has(p.owner):
			snap.provinces[p.owner] += 1
	for a in truth.armies:
		if not snap.field.has(a.owner):
			continue
		if a.location == str(caps[a.owner]):
			snap.home[a.owner] += _fighters(a)
		else:
			snap.field[a.owner] += _fighters(a)
	for p in truth.provinces:
		if p.fort_level <= 0 or p.siege_since <= 0 or not _is_seat(p.owner):
			continue
		var by := ""
		for a in truth.armies:
			if a.location == p.id and a.owner != p.owner and _is_seat(a.owner):
				by = a.owner
		if not by.is_empty():
			snap.sieges.append({"province": p.id, "owner": p.owner, "besieger": by, "since": p.siege_since, "walls": p.walls,
				"capital": caps.get(p.owner, "") == p.id})
	# How near each faction's nearest army with fighters stands to each rival capital (moves).
	for b in caps:
		var dist := FogRules.distances(truth, str(caps[b]), 12)
		for a in caps:
			if a == b:
				continue
			var best := FAR
			for army in truth.armies:
				if army.owner == a and _fighters(army) > 0:
					best = mini(best, int(dist.get(army.location, FAR)))
			snap.near["%s>%s" % [a, b]] = best
	_snaps[turn] = snap


## Rival sieges: begun at a siege_started event of the log (or first seen standing), ended at the last turn they stood at a turn's
## start or the turn the log says they ended (fallen or lifted), whichever is later; a capital siege running at the game's end
## ends on its last turn.
func _sieges(log: Dictionary, T: int) -> Array:
	var out := []
	var open := {}  # province -> the entry being built
	var starts := {}  # province -> [start turns from the log]
	for s in log.get("started", []):
		if _is_seat(str(s.owner)) and _is_seat(str(s.besieger)):
			if not starts.has(str(s.province)):
				starts[str(s.province)] = []
			starts[str(s.province)].append(int(s.turn))
	var ends := {}
	for e in log.get("ended", []):
		if _is_seat(str(e.owner)) and _is_seat(str(e.besieger)):
			if not ends.has(str(e.province)):
				ends[str(e.province)] = []
			ends[str(e.province)].append({"turn": int(e.turn), "how": str(e.kind) + ("/" + str(e.by) if not str(e.by).is_empty() else "")})
	for t in range(1, T + 2):
		var standing := {}
		if _snaps.has(t):
			for sg in _snaps[t].sieges:
				standing[str(sg.province)] = sg
		for pid in open.keys():
			if standing.has(pid) and int(standing[pid].since) == int(open[pid].since):
				open[pid].end = t
				open[pid].walls = int(standing[pid].walls)
				continue
			out.append(open[pid])  # gone by this turn's start: it ended on turn t - 1
			open.erase(pid)
		for pid in standing:
			if not open.has(pid):
				var sg: Dictionary = standing[pid]
				open[pid] = {"province": pid, "owner": str(sg.owner), "besieger": str(sg.besieger), "capital": bool(sg.capital),
					"since": int(sg.since), "start": int(sg.since), "end": t, "walls": int(sg.walls)}
	for pid in open:
		open[pid].end = T
		out.append(open[pid])
	# Sieges begun and ended within one turn (never standing at a turn's start), from the log.
	for pid in starts:
		for st in starts[pid]:
			if not out.any(func(sg): return str(sg.province) == pid and int(sg.start) == int(st)):
				out.append({"province": pid, "owner": "", "besieger": "", "capital": false, "since": int(st), "start": int(st),
					"end": int(st), "walls": -1})
	for sg in out:
		sg["turns"] = int(sg.end) - int(sg.start) + 1
		sg["how"] = "running"  # no siege end in the log: the besieger left, or it ended with no siege event
		for e in ends.get(str(sg.province), []):
			if int(e.turn) >= int(sg.start) and int(e.turn) <= int(sg.end) + 1:
				sg.how = e.how
		var ct: Dictionary = log.get("capital_taken", {})
		if not ct.is_empty() and str(ct.province) == str(sg.province) and int(ct.turn) >= int(sg.start) and int(ct.turn) <= int(sg.end) + 1:
			sg.how = "taken/" + str(ct.how)
			sg.end = int(ct.turn)
			sg.turns = int(sg.end) - int(sg.start) + 1
	out.sort_custom(func(x, y): return int(x.start) < int(y.start))
	return out


## The turns the eventual winner was clearly ahead and the game went on: from the first turn's start from which, to the end, it
## held AHEAD_RATIO times the fighters of every rival still standing and more provinces than each. Each such turn is put down as
## "siege_capital" (it besieged a standing rival's capital), "gate" (an army one move from it, no siege), "march_N" (its nearest
## army N moves away) for the weakest standing rival.
func _ahead(winner: String, T: int, losers: Array) -> Dictionary:
	if winner.is_empty() or T == 0:
		return {"from": 0, "turns": 0, "kinds": {}}
	var from := 0
	for t in range(T, 0, -1):
		if not _snaps.has(t):
			break
		var s: Dictionary = _snaps[t]
		var mine := int(s.field.get(winner, 0)) + int(s.home.get(winner, 0))
		var ok: bool = s.field.has(winner)
		for fid in s.field:
			if fid == winner:
				continue
			var theirs := int(s.field[fid]) + int(s.home[fid])
			if float(mine) < AHEAD_RATIO * float(theirs) or int(s.provinces[winner]) <= int(s.provinces[fid]):
				ok = false
		if not ok:
			break
		from = t
	var kinds := {}
	if from > 0:
		for t in range(from, T + 1):
			var s: Dictionary = _snaps[t]
			var target := ""
			for fid in s.field:
				if fid != winner and (target.is_empty() or int(s.field[fid]) + int(s.home[fid]) < int(s.field[target]) + int(s.home[target])):
					target = fid
			var kind := "march_?"
			if s.sieges.any(func(sg): return bool(sg.capital) and str(sg.owner) == target and str(sg.besieger) == winner):
				kind = "siege_capital"
			else:
				var d := int(s.near.get("%s>%s" % [winner, target], FAR))
				kind = "gate" if d <= 1 else "march_%d" % mini(d, 4)
			kinds[kind] = int(kinds.get(kind, 0)) + 1
	return {"from": from, "turns": (T - from + 1) if from > 0 else 0, "kinds": kinds}


# --- the report ---------------------------------------------------------------------------------------------------------------

static func quant(values: Array, q: float) -> float:
	if values.is_empty():
		return 0.0
	var v := values.duplicate()
	v.sort()
	var pos := q * (v.size() - 1)
	var lo := int(floor(pos))
	var hi := mini(lo + 1, v.size() - 1)
	return float(v[lo]) + (float(v[hi]) - float(v[lo])) * (pos - lo)


static func _q5(values: Array) -> String:
	if values.is_empty():
		return "- | - | - | - | -"
	return "%s | %s | %s | %s | %s" % [_n(quant(values, 0.25)), _n(quant(values, 0.5)), _n(quant(values, 0.75)), _n(quant(values, 0.9)),
		_n(quant(values, 1.0))]


static func _n(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, round(v)) else "%.1f" % v


static func _mean(values: Array) -> float:
	var t := 0.0
	for v in values:
		t += float(v)
	return t / maxf(1.0, values.size())


static func report(rows: Array) -> String:
	var groups := {}
	for r in rows:
		var g := str(r.group)
		if not groups.has(g):
			groups[g] = []
		groups[g].append(r)
	var md := "## Where the turns go (tools/autoplay/length_diag.gd)\n\n"
	md += "Quantiles are linear (q25 | median | q75 | q90 | max). Phases per game partition its turns: marching (before the first rival siege), besieging (a rival siege standing), last_capital (a loser with nothing outside its capital, to its fall), stalemate (the rest after the first siege).\n"
	for g in groups:
		var rs: Array = groups[g]
		var all_t := rs.map(func(r): return int(r.turns))
		var fin: Array = rs.filter(func(r): return bool(r.finished))
		var dec: Array = fin.filter(func(r): return not bool(r.draw))
		var dec_t := dec.map(func(r): return int(r.turns))
		md += "\n### %s: %d games, %d decisive, %d draws, %d unfinished\n\n" % [g, rs.size(), dec.size(), fin.size() - dec.size(), rs.size() - fin.size()]
		md += "| turns (q25 \\| med \\| q75 \\| q90 \\| max) | value |\n|---|---|\n"
		md += "| decisive games | %s |\n" % _q5(dec_t)
		md += "| all games (unfinished at the cap) | %s |\n" % _q5(all_t)
		md += "| decisive games at 16 turns or fewer | %d of %d |\n\n" % [dec_t.filter(func(t): return t <= TARGET).size(), dec.size()]
		md += "| phase (decisive games) | q25 | median | q75 | q90 | max | mean | mean, games > 16 | mean, games <= 16 | share of the excess |\n|---|---|---|---|---|---|---|---|---|---|\n"
		var long: Array = dec.filter(func(r): return int(r.turns) > TARGET)
		var short: Array = dec.filter(func(r): return int(r.turns) <= TARGET)
		var gap := _mean(long.map(func(r): return int(r.turns))) - _mean(short.map(func(r): return int(r.turns)))
		var keys := ["contact"] + PHASES
		for p in keys:
			var get_p := func(r): return int(r.contact) if p == "contact" else int(r.phases[p])
			var vals := dec.map(get_p)
			var ml := _mean(long.map(get_p))
			var ms := _mean(short.map(get_p))
			var share := "-" if p == "contact" or long.is_empty() or short.is_empty() or gap <= 0.0 else "%.0f%%" % (100.0 * (ml - ms) / gap)
			md += "| %s | %s | %.1f | %.1f | %.1f | %s |\n" % [p + (" (part of marching)" if p == "contact" else ""), _q5(vals), _mean(vals), ml, ms, share]
		md += "\n(the excess: games > 16 average %.1f turns more than games <= 16; %d and %d games)\n\n" % [gap, long.size(), short.size()]
		var winners := {}
		for r in long:
			winners[str(r.winner)] = true
		for w in winners:
			var lw: Array = long.filter(func(r): return str(r.winner) == w)
			var wp := []
			for p in PHASES:
				wp.append("%s %.1f" % [p, _mean(lw.map(func(r): return int(r.phases[p])))])
			md += "- Games > 16 that %s won (%d, %d turns above 16 in all): mean %s.\n" % [w, lw.size(),
				lw.reduce(func(a, r): return a + int(r.turns) - TARGET, 0), ", ".join(wp)]
		md += "\n"
		# Sieges.
		var sg_all := []
		for r in dec:
			sg_all.append_array(r.sieges)
		var caps: Array = sg_all.filter(func(s): return bool(s.capital))
		var others: Array = sg_all.filter(func(s): return not bool(s.capital) and str(s.owner) != "")
		md += "| rival sieges (decisive games) | n | q25 | median | q75 | q90 | max | how they ended |\n|---|---|---|---|---|---|---|---|\n"
		md += "| of a capital | %d | %s | %s |\n" % [caps.size(), _q5(caps.map(func(s): return int(s.turns))), _hows(caps)]
		md += "| of another fort | %d | %s | %s |\n" % [others.size(), _q5(others.map(func(s): return int(s.turns))), _hows(others)]
		md += "| per game, sieges begun | %d games | %s | |\n" % [dec.size(), _q5(dec.map(func(r): return Array(r.sieges).size()))]
		var by_besieger := {}
		for s in sg_all:
			if str(s.besieger).is_empty():
				continue
			var k := "%s on %s" % [s.besieger, s.owner]
			if not by_besieger.has(k):
				by_besieger[k] = [0, 0]
			by_besieger[k][0] += 1
			by_besieger[k][1] += int(s.turns)
		var parts := []
		for k in by_besieger:
			parts.append("%s: %d sieges, %d turns" % [k, by_besieger[k][0], by_besieger[k][1]])
		md += "\n- Sieges by who besieged whom: %s.\n" % "; ".join(parts)
		var bes_turns := {}
		for r in dec:
			for s in r.sieges:
				if not str(s.besieger).is_empty():
					var key := "%s>%s" % [s.besieger, s.owner]
					bes_turns[key] = int(bes_turns.get(key, 0)) + int(s.turns)
		# Milestones.
		var waits := []
		var bare := []
		var hows := {}
		for r in dec:
			for l in r.losers:
				hows[str(l.get("how", "?"))] = int(hows.get(str(l.get("how", "?")), 0)) + 1
				if int(l.last_field) > 0:
					waits.append(int(l.waited))
				if int(l.get("bare_from", 0)) > 0:
					bare.append(int(l.fell) - int(l.bare_from) + 1)
		var hparts := []
		for k in hows:
			hparts.append("%s %d" % [k, hows[k]])
		md += "- Losers (%d falls) by how their last field army went: %s (destroyed: beaten in the field; home: it came home; never_out; none: it still had one at the start of the fall turn).\n" % [
			hows.values().reduce(func(a, b): return a + b, 0), ", ".join(hparts)]
		md += "- Turns from the last field army destroyed to the capital's fall (last_capital): %s over %d falls; turns a loser spent with nothing outside its capital before it fell, however it got there: %s over %d.\n" % [
			_q5(waits), waits.size(), _q5(bare), bare.size()]
		var excess := 0
		var excess_un := 0
		for r in rs:
			excess += maxi(0, int(r.turns) - TARGET)
			excess_un += maxi(0, int(r.turns) - TARGET) if not bool(r.finished) else 0
		var by_winner := {}
		for r in dec:
			if int(r.turns) > TARGET:
				by_winner[str(r.winner)] = int(by_winner.get(str(r.winner), 0)) + int(r.turns) - TARGET
		var wparts := []
		for k in by_winner:
			wparts.append("%s won %d" % [k, by_winner[k]])
		md += "- Turns above 16, summed over the group's games: %d (%d of them in unfinished games, counted to the cap; in decisive games, by winner: %s).\n" % [
			excess, excess_un, ", ".join(wparts)]
		md += "- First duel turn: %s; first rival siege turn: %s.\n" % [_q5(dec.map(func(r): return int(r.first_duel))),
			_q5(dec.filter(func(r): return int(r.first_siege) > 0).map(func(r): return int(r.first_siege)))]
		var ahead_t := dec.map(func(r): return int(r.ahead.turns))
		var kinds := {}
		for r in dec:
			for k in r.ahead.kinds:
				kinds[k] = int(kinds.get(k, 0)) + int(r.ahead.kinds[k])
		var kparts := []
		for k in kinds:
			kparts.append("%s %d" % [k, kinds[k]])
		md += "- Winner clearly ahead (%.0fx the fighters of each rival standing and more provinces) to the end: %s turns (q25 | med | q75 | q90 | max); those turns were %s.\n" % [
			AHEAD_RATIO, _q5(ahead_t), ", ".join(kparts)]
		md += _land_line(rs)
		# Unfinished games: what their turns were.
		var un: Array = rs.filter(func(r): return not bool(r.finished))
		if not un.is_empty():
			var uc := {}
			for r in un:
				for p in r.phases:
					uc[p] = int(uc.get(p, 0)) + int(r.phases[p])
			var up := []
			for p in PHASES:
				up.append("%s %d" % [p, int(uc.get(p, 0))])
			md += "- Unfinished games' turns: %s (seeds %s).\n" % [", ".join(up), ", ".join(un.map(func(r): return "%d %s" % [int(r.seed), ">".join(r.seats)]))]
	return md


static func _hows(sieges: Array) -> String:
	var c := {}
	for s in sieges:
		c[str(s.how)] = int(c.get(str(s.how), 0)) + 1
	var parts := []
	for k in c:
		parts.append("%s %d" % [k, c[k]])
	return ", ".join(parts)


## A readout, not a rule (the ticket's suggested land-share victory): the first turn at whose end a faction would have held at least
## LAND_SHARE of the map's provinces for LAND_HOLD turns running, read from the turn starts of the games as they were played. The
## computer would play differently under such a rule, so this is a bound on reach, not a forecast.
const LAND_SHARE := 0.5
const LAND_HOLD := 3


static func land_win_turn(r: Dictionary) -> int:
	var land: Array = r.get("land", [])
	var total := int(r.get("provinces_total", 0))
	if land.is_empty() or total <= 0:
		return 0
	var run := {}
	for i in land.size():
		var held: Dictionary = land[i]
		for fid in held:
			run[fid] = int(run.get(fid, 0)) + 1 if float(held[fid]) >= LAND_SHARE * total else 0
			if int(run[fid]) >= LAND_HOLD:
				return i  # the snapshot of turn i + 1 is the end of turn i: held at the end of turns i - 2 .. i
	return 0


static func _land_line(rs: Array) -> String:
	if rs.is_empty() or not Dictionary(rs[0]).has("land"):
		return ""
	var met := 0
	var saved := []
	var lengths := []
	for r in rs:
		var w := land_win_turn(r)
		var t := int(r.turns)
		if w > 0 and w < t:
			met += 1
			saved.append(t - w)
			lengths.append(w)
		else:
			lengths.append(t)
	return "- Readout (not a rule): a faction held %d%% of the provinces at %d turn ends running before the game ended in %d of %d games, %s turns early (q25 | med | q75 | q90 | max); ending the games there would give lengths %s (q25 | med | q75 | q90 | max; the computer's play under such a rule not modelled).\n" % [
		int(LAND_SHARE * 100), LAND_HOLD, met, rs.size(), _q5(saved), _q5(lengths)]
