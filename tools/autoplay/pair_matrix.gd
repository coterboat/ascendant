extends RefCounted
## The pair-keyed balance matrix (cwbal; design/CANDLEWAKE.md §9, the bar "the Candlewake are a core faction", line 4): every pair of
## factions a game can seat (FactionData.ids: the Crown, the Clans and the Candlewake), in both seat orders, the computer ("ai") in
## both seats, every system on (rulers with each seat's rolled preset, so the presets are pooled; paths, magic, sieges, fog and
## independents), on one fixed list of seeds. Each game is seeded exactly as autoplay.gd seeds it, so a cell's game on seed S is
##   godot --headless --path . -s tools/autoplay/autoplay.gd -- --games 1 --seed S --p1 ai --p2 ai --seat1 A --seat2 B \
##     --magic --sieges --independents --fog
## and the matrix is deterministic from its seeds. tools/autoplay/pairs.gd runs it and prints the report.
##
## Bands (§9): C3 each pair 40-60% of its decisive games (draws and unfinished games apart), pooled over both seat orders;
## W1 the median flame a Candlewake battle began at 1.3-2.3; W2 guttering in 10-40% of Candlewake games, and no army (alive 4 turns
## or more) at the cap in more than 60% of its turns; W3 Harvest 10-20% of the Candlewake's force (the regulars it gained: its start
## army, its recruits, the Harvest and the Risen), read over the games whose Candlewake ruler has Harvest (the owner, 2026-12-12,
## card ASC-HARVEST-1211: a ruler without it, Mother Tallow, harvests nothing by rule and no longer dilutes the share; the Red Wake's
## 20-30% reads over the same games, and the matrix judges only 10-20%); W4 the median count of its provinces at the Wake-Line or deeper after turn 12 is 2
## or more, and the Wake's gold is at most 10% of its income; W5 the median decisive game 10-16 turns in the Candlewake pairs; W6
## the Risen 10-20% of its force; P1c each side of its fork (the Golden and the Red Wake) 40-60% of the decisive games it was sworn in
## (CW-11). Each W band is read over the games of the pairs that seat the Candlewake.

const Simulator := preload("res://tools/autoplay/simulator.gd")

const POLICY := "ai"
const SYSTEMS := {"magic": true, "sieges": true, "independents": true, "fog": true}
const WAKE := "candlewake"

const C3_BAND := [0.40, 0.60]
const W1_BAND := [1.3, 2.3]
const W2_BAND := [0.10, 0.40]
const W2_CAP_SHARE := 0.60
const W2_MIN_TURNS := 4
const W3_BAND := [0.10, 0.20]
const W4_MIN_WAKE := 2.0
const W4_MAX_COST := 0.10
const W5_BAND := [10.0, 16.0]
## W5 restated 2026-12-10: a Candlewake pair's median decisive game within this many turns of the Crown-Clans control's.
const W5_WITHIN := 3.0
const W6_BAND := [0.10, 0.20]
const P1C_BAND := [0.40, 0.60]
## The side of the Candlewake's fork whose Harvest band is its own (§9: 20-30%).
const RED_WAKE := "red_wake"


## The pairs: [[a, b]] for every two factions in FactionData.ids() order (Crown-Clans, Crown-Candlewake, Clans-Candlewake).
static func pairs() -> Array:
	var ids := FactionData.ids()
	var out := []
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			out.append([String(ids[i]), String(ids[j])])
	return out


## The cells: [{"id" ("kingdom>candlewake": seat 1 > seat 2), "pair" ("kingdom|candlewake", in pairs() order), "seats"}].
static func plan() -> Array:
	var out := []
	for p in pairs():
		for seats in [[p[0], p[1]], [p[1], p[0]]]:
			out.append({"id": "%s>%s" % seats, "pair": "%s|%s" % p, "seats": seats})
	return out


## Plays `cell` on every seed of `seeds` and returns the slim results (slim()).
static func play_cell(cell: Dictionary, seeds: Array, turn_cap: int = Simulator.TURN_CAP, probe: Callable = Callable()) -> Array:
	var out := []
	for s in seeds:
		var r := Simulator.play_game(int(s), cell.seats, [POLICY, POLICY], turn_cap, probe, SYSTEMS)
		out.append(slim(r, cell))
	return out


## What the matrix keeps of a play_game result: {"cell", "pair", "seed", "seats", "finished", "draw", "winner", "turns", "builds",
## "prizes", "mended" (12-22: the simulator's log of the prize provinces), "fork" (the side of its path the Candlewake swore to, "" for none; absent in results saved before 12-22), "problems" (violations, session and script errors), "wick": {faction id: the Wick log with "cap_turns" folded to "cap_armies"
## (armies alive W2_MIN_TURNS turns or more), "cap_over" (those at the cap in more than W2_CAP_SHARE of them) and "cap_max"}}.
static func slim(r: Dictionary, cell: Dictionary) -> Dictionary:
	var wick := {}
	for fid in r.get("wick", {}):
		var g: Dictionary = Dictionary(r.wick[fid]).duplicate(true)
		var armies := 0
		var over := 0
		var most := 0.0
		for aid in g.get("cap_turns", {}):
			var ct: Array = g.cap_turns[aid]
			if int(ct[0]) < W2_MIN_TURNS:
				continue
			armies += 1
			var share := float(ct[1]) / float(ct[0])
			most = maxf(most, share)
			over += 1 if share > W2_CAP_SHARE else 0
		g.erase("cap_turns")
		g["cap_armies"] = armies
		g["cap_over"] = over
		g["cap_max"] = most
		wick[fid] = g
	return {"cell": str(cell.id), "pair": str(cell.pair), "seed": int(r.seed), "seats": Array(r.seats).duplicate(),
		"finished": bool(r.finished), "draw": bool(r.draw), "winner": str(r.winner), "turns": int(r.turns),
		"builds": Dictionary(r.get("builds", {})).duplicate(),
		"fork": str(Dictionary(Dictionary(r.get("paths", {})).get(WAKE, {})).get("branch", "")),
		"prizes": Array(r.get("prizes", [])).duplicate(true), "mended": int(r.get("mended", 0)),  # 12-22 (NeutralRules); absent in older results
		"problems": Array(r.violations).size() + Array(r.errors).size() + Array(r.script_errors).size(), "wick": wick}


static func _decisive(r: Dictionary) -> bool:
	return bool(r.finished) and not bool(r.draw) and not str(r.winner).is_empty()


static func _in(v: float, band: Array) -> bool:
	return v >= float(band[0]) and v <= float(band[1])


## The counts of a set of slim results: {"games", "decisive", "draws", "unfinished", "wins" ({faction id: n}), "seat1" (wins of
## seat 1), "lengths" (decisive games' turns), "median"}.
static func tally(results: Array) -> Dictionary:
	var t := {"games": results.size(), "decisive": 0, "draws": 0, "unfinished": 0, "wins": {}, "seat1": 0, "lengths": [], "median": 0.0}
	for r in results:
		if not bool(r.finished):
			t.unfinished += 1
		elif bool(r.draw) or str(r.winner).is_empty():
			t.draws += 1
		else:
			t.decisive += 1
			t.wins[str(r.winner)] = int(t.wins.get(str(r.winner), 0)) + 1
			t.seat1 += 1 if str(r.winner) == str(r.seats[0]) else 0
			t.lengths.append(int(r.turns))
	t.median = float(Simulator.stats_of(t.lengths).median)
	return t


## The share of `faction_id` among the decisive games of `t` (tally), or -1 with none.
static func share(t: Dictionary, faction_id: String) -> float:
	return float(t.wins.get(faction_id, 0)) / float(t.decisive) if int(t.decisive) > 0 else -1.0


## The Wick bands over the slim results that seat `faction_id` (a faction keeping a flame): {"games", "w1" (median battle flame),
## "w2" (share of games with guttering), "w2_over" (armies over the cap share), "w2_max", "w3" (Harvest's share of the force in
## the games whose ruler has Harvest, has_harvest), "w3_games" and "w3_force" (those games and their force), "w3_all" (Harvest's
## share over every game, the reading before 2026-12-12, for the record), "w6" (the Risen's share of the force),
## "w4_wake" (median provinces at the Wake-Line or deeper after turn 12, over the games that got there), "w4_cost" (Wake gold /
## income), "w5" (median decisive length of those games), "force" (regulars gained)}.
static func wick_bands(results: Array, faction_id: String = WAKE) -> Dictionary:
	var flames := []
	var games := 0
	var guttered := 0
	var over := 0
	var most := 0.0
	var force := 0
	var harvested := 0
	var h_games := 0
	var h_force := 0
	var h_harvested := 0
	var risen := 0
	var wake12 := []
	var cost := 0
	var income := 0
	var lengths := []
	for r in results:
		var g: Dictionary = Dictionary(r.get("wick", {})).get(faction_id, {})
		if g.is_empty():
			continue
		games += 1
		flames.append_array(g.get("battle_flames", []))
		guttered += 1 if int(g.get("guttered", 0)) > 0 else 0
		over += int(g.get("cap_over", 0))
		most = maxf(most, float(g.get("cap_max", 0.0)))
		var gained := int(g.get("start_regulars", 0)) + int(g.get("recruited", 0)) + int(g.get("harvested", 0)) + int(g.get("risen", 0))
		force += gained
		harvested += int(g.get("harvested", 0))
		if has_harvest(r, faction_id):
			h_games += 1
			h_force += gained
			h_harvested += int(g.get("harvested", 0))
		risen += int(g.get("risen", 0))
		if int(g.get("wake_at_12", -1)) >= 0:
			wake12.append(int(g.wake_at_12))
		cost += int(g.get("wake_cost", 0))
		income += int(g.get("income", 0))
		if _decisive(r):
			lengths.append(int(r.turns))
	return {"games": games, "w1": float(Simulator.stats_of(flames).median), "w1_mean": float(Simulator.stats_of(flames).mean),
		"battles": flames.size(), "w2": float(guttered) / maxf(1.0, games), "w2_games": guttered, "w2_over": over, "w2_max": most,
		"force": force, "w3": float(h_harvested) / maxf(1.0, h_force), "w3_games": h_games, "w3_force": h_force,
		"w3_all": float(harvested) / maxf(1.0, force), "w6": float(risen) / maxf(1.0, force),
		"w4_wake": float(Simulator.stats_of(wake12).median), "w4_games": wake12.size(), "w4_cost": float(cost) / maxf(1.0, income),
		"w5": float(Simulator.stats_of(lengths).median), "w5_games": lengths.size()}


## P1c over slim results: {side of the fork: {"decisive", "wins", "share", "ok"}} for each side the Candlewake swore to, {} where no result
## says (saved before 12-22). Each side also has "w3", Harvest's share of its force in the games whose ruler has it (-1: none).
static func forks(results: Array) -> Dictionary:
	var out := {}
	for r in results:
		var side := str(r.get("fork", ""))
		if side.is_empty():
			continue
		if not out.has(side):
			var rs := results.filter(func(x): return str(x.get("fork", "")) == side)
			var t := tally(rs)
			var wk := wick_bands(rs)
			out[side] = {"decisive": int(t.decisive), "wins": int(t.wins.get(WAKE, 0)), "share": share(t, WAKE), "ok": _in(share(t, WAKE), P1C_BAND),
				"w3": float(wk.w3) if int(wk.w3_games) > 0 else -1.0}
	return out


## Whether `faction_id`'s ruler in the slim result `r` has Harvest, from the ruler's data (its ability is "harvest", as WickRules.harvest
## reads it), by the build the game recorded for it (a preset id or an explicit build). False with no build recorded.
static func has_harvest(r: Dictionary, faction_id: String) -> bool:
	var id := str(Dictionary(r.get("builds", {})).get(faction_id, ""))
	if id.is_empty():
		return false
	var build := Simulator.parse_build(id, faction_id)
	if build.has("error"):
		return false
	return String(RulerRules.ruler_data(str(build.ruler)).get("ability", "")) == "harvest"


## Judges slim results: {"cells": {cell id: tally}, "pairs": {pair: tally + "share" (of its first faction)}, "c3": {pair: bool},
## "c3_ok", "wick": wick_bands, "w": {"W1".."W6": bool}, "w5_ok", "problems"}. Cells and pairs with no games are left out.
static func judge(results: Array) -> Dictionary:
	var j := {"cells": {}, "pairs": {}, "c3": {}, "c3_ok": true, "wick": {}, "w": {}, "w5_ok": false, "problems": 0}
	for c in plan():
		var rs := results.filter(func(r): return str(r.cell) == str(c.id))
		if not rs.is_empty():
			j.cells[c.id] = tally(rs)
	for p in pairs():
		var key := "%s|%s" % p
		var rs := results.filter(func(r): return str(r.pair) == key)
		if rs.is_empty():
			continue
		var t := tally(rs)
		t["share"] = share(t, str(p[0]))
		j.pairs[key] = t
		j.c3[key] = int(t.decisive) > 0 and _in(float(t.share), C3_BAND)
		j.c3_ok = j.c3_ok and bool(j.c3[key])
	for r in results:
		j.problems += int(r.get("problems", 0))
	var wk := wick_bands(results)
	j.wick = wk
	j["forks"] = forks(results)
	if int(wk.games) > 0:
		j.w["W1"] = _in(float(wk.w1), W1_BAND)
		j.w["W2"] = _in(float(wk.w2), W2_BAND) and int(wk.w2_over) == 0
		j.w["W3"] = int(wk.w3_games) > 0 and _in(float(wk.w3), W3_BAND)
		j.w["W4"] = float(wk.w4_wake) >= W4_MIN_WAKE and float(wk.w4_cost) <= W4_MAX_COST
		j.w["W5"] = _in(float(wk.w5), W5_BAND)
		j.w["W6"] = _in(float(wk.w6), W6_BAND)
		j.w5_ok = bool(j.w.W5)
	# W5 as restated (the director's ruling, 2026-12-10; docs/cloud-run-1209.md, bar line 4): the untouched Crown-Clans control itself
	# runs past 10-16 with every system on, so each Candlewake pair is held to the control's median: within W5_WITHIN turns of it, with
	# its win share inside C3. Judged when the control pair was played; "w5_band" keeps the design's 10-16 verdict for the record.
	var control := "kingdom|beasts"
	if j.pairs.has(control) and int(j.pairs[control].decisive) > 0:
		var ok := true
		var any := false
		for key in j.pairs:
			if not String(key).contains("candlewake"):
				continue
			any = true
			var near := absf(float(j.pairs[key].median) - float(j.pairs[control].median)) <= W5_WITHIN
			j.pairs[key]["w5_near"] = near
			ok = ok and near and bool(j.c3[key])
		if any:
			j["w5_band"] = bool(j.w.get("W5", false))
			j["w5_control"] = float(j.pairs[control].median)
			j.w5_ok = ok
	return j


static func _name(fid: String) -> String:
	return Simulator.faction_name(fid)


static func _pct(v: float) -> String:
	return "n/a" if v < 0.0 else "%d%%" % roundi(v * 100.0)


static func _mark(ok: bool) -> String:
	return "pass" if ok else "MISS"


## The report: a table a pair (both seat orders pooled) and a seat order, then the W bands.
static func to_markdown(j: Dictionary, seeds_text: String = "") -> String:
	var L := ["### The pair matrix (cwbal; design/CANDLEWAKE.md §9): every system on, independents on, presets pooled%s" % (
		"" if seeds_text.is_empty() else ", seeds " + seeds_text), "",
		"| pair / seat order | games | decisive | win share | draws | unfinished | median decisive turns | C3 |", "|---|---|---|---|---|---|---|---|"]
	for p in pairs():
		var key := "%s|%s" % p
		if not j.pairs.has(key):
			continue
		var t: Dictionary = j.pairs[key]
		L.append("| **%s - %s** (both orders) | %d | %d | %s %s | %d | %d | %s | %s |" % [_name(p[0]), _name(p[1]), t.games, t.decisive,
			_name(p[0]), _pct(float(t.share)), t.draws, t.unfinished, Simulator._num(t.median), _mark(bool(j.c3[key]))])
		for seats in [[p[0], p[1]], [p[1], p[0]]]:
			var cid := "%s>%s" % seats
			if not j.cells.has(cid):
				continue
			var c: Dictionary = j.cells[cid]
			L.append("| %s first, %s second | %d | %d | %s %s | %d | %d | %s | |" % [_name(seats[0]), _name(seats[1]), c.games, c.decisive,
				_name(p[0]), _pct(share(c, str(p[0]))), c.draws, c.unfinished, Simulator._num(c.median)])
	var wk: Dictionary = j.wick
	if int(wk.get("games", 0)) > 0:
		L.append("")
		L.append("**The Candlewake's bands** (%d games in the pairs that seat them):" % wk.games)
		L.append("- **W1** median flame a battle began at %s (mean %.2f, %d army-battles; band 1.3-2.3): %s" % [Simulator._num(wk.w1),
			float(wk.w1_mean), wk.battles, _mark(bool(j.w.W1))])
		L.append("- **W2** guttering in %d of %d games (%s; band 10-40%%); armies at the cap in more than 60%% of their turns: %d (most %s): %s" % [
			wk.w2_games, wk.games, _pct(float(wk.w2)), wk.w2_over, _pct(float(wk.w2_max)), _mark(bool(j.w.W2))])
		L.append("- **W3** Harvest %s of the force in games with a Harvest ruler (%d games, %d regulars gained; band 10-20%%): %s. Over all %d games, Tallow's included: %s" % [
			_pct(float(wk.w3)) if int(wk.w3_games) > 0 else "n/a", wk.w3_games, wk.w3_force, _mark(bool(j.w.W3)), wk.games, _pct(float(wk.w3_all))])
		L.append("- **W4** median provinces at the Wake-Line or deeper after turn 12: %s (%d games got there; band 2+); the Wake's gold %s of income (band at most 10%%): %s" % [
			Simulator._num(wk.w4_wake), wk.w4_games, _pct(float(wk.w4_cost)), _mark(bool(j.w.W4))])
		L.append("- **W5** median decisive game %s turns (%d decisive games; design band 10-16): %s" % [Simulator._num(wk.w5), wk.w5_games, _mark(bool(j.w.W5))])
		L.append("- **W6** the Risen %s of the force (band 10-20%%): %s" % [_pct(float(wk.w6)), _mark(bool(j.w.W6))])
	var sides: Dictionary = j.get("forks", {})
	if not sides.is_empty():
		var ids := sides.keys()
		ids.sort()
		L.append("- **P1c** each side of their path (band 40-60%% of its decisive games): %s" % "; ".join(ids.map(func(id): return "%s %s (%d of %d; Harvest %s%s): %s" % [
			String(AscensionRules.branch_data(id).get("name", id)), _pct(float(sides[id].share)), sides[id].wins, sides[id].decisive, _pct(float(sides[id].w3)),
			", band 20-30%" if id == RED_WAKE else "", _mark(bool(sides[id].ok))])))
	L.append("- **C3:** %s. **Problems** (invariant violations, session and script errors): %d." % [_mark(bool(j.c3_ok)), j.problems])
	return "\n".join(L)
