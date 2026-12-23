extends SceneTree
## Three-way balance measure (bar line 10, docs/cloud-run-1209.md "12-09 (evening)"; card ASC-3WAY-1209): computer-only games of
## three on Noonfork with every system on (rulers, paths, magic, forts and sieges, independents, fog of war), on fixed seeds, every
## seat rotation of the three factions in turn (6 orders, so 60 games give each order 10). Each seat is the computer at Normal (the
## "ai" policy, as a computer seat plays: its build and temperament rolled from the seed and seat). Reports the win rate per seat and
## per faction (target each 25-42%), draws (target under 10%), unfinished games, the median game length, and when each faction went
## out. Games are written one JSON line each, so a run can be split over several processes and reported together.
##
##   godot --headless --path . -s tools/autoplay/three_way.gd -- --games 60 --seed 1 --jsonl OUT.jsonl [--from K --to M]
##   godot --headless --path . -s tools/autoplay/three_way.gd -- --report OUT.jsonl [MORE.jsonl ...] [--out REPORT.md]
## --from/--to play only games K..M-1 of the run (0-based), so two processes can share one run; --turn-cap T (default 60).

const Simulator := preload("res://tools/autoplay/simulator.gd")
const FACTIONS := ["kingdom", "beasts", "candlewake"]
const ORDERS := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
const MAP := "noonfork"
## 12-22: ASCENDANT_MAP3 plays the games of three on another map made for three (MapRegistry id); ASCENDANT_NEUTRALS a set of neutrals.
const WIN_BAND := [0.25, 0.42]
const DRAW_MAX := 0.10


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var report_at := args.find("--report")
	if report_at >= 0:
		var files := []
		var i := report_at + 1
		while i < args.size() and not args[i].begins_with("--"):
			files.append(args[i])
			i += 1
		var md := report(read_lines(files))
		print(md)
		var out := _arg(args, "--out", "")
		if not out.is_empty():
			var f := FileAccess.open(out, FileAccess.WRITE)
			f.store_string(md + "\n")
			f.close()
		quit(0)
		return
	var games := int(_arg(args, "--games", "60"))
	var first_seed := int(_arg(args, "--seed", "1"))
	var from := int(_arg(args, "--from", "0"))
	var to := int(_arg(args, "--to", str(games)))
	var cap := int(_arg(args, "--turn-cap", str(Simulator.TURN_CAP)))
	var path := _arg(args, "--jsonl", "")
	var f: FileAccess = null
	if not path.is_empty():
		f = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
		f.seek_end()
	for g in range(from, mini(to, games)):
		var t0 := Time.get_ticks_msec()
		var row := play(g, first_seed, cap)
		row["ms"] = Time.get_ticks_msec() - t0
		var line := JSON.stringify(row)
		print(line)
		if f != null:
			f.store_line(line)
			f.flush()
	quit(0)


## Game `g` of a run from `first_seed`: seed first_seed + g, seats in ORDERS[g % 6]. One row: {"seed", "seats", "winner", "winner_seat",
## "draw", "finished", "turns", "fallen" ([{"faction", "turn", "by"}]), "violations", "errors"}.
static func play(g: int, first_seed: int, cap: int) -> Dictionary:
	var seats: Array = ORDERS[g % ORDERS.size()].map(func(k): return FACTIONS[k])
	var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
		"map": OS.get_environment("ASCENDANT_MAP3") if not OS.get_environment("ASCENDANT_MAP3").is_empty() else MAP,
		"fog_probe": false, "land_win": OS.get_environment("ASCENDANT_LAND") == "1"}  # LandWin, measured on and off
	# ASCENDANT_HEADSTART=GOLD: each faction in turn begins with that much more gold (the seat it sits in turns over with the seed too).
	var head := int(OS.get_environment("ASCENDANT_HEADSTART"))
	var ahead: String = FACTIONS[((first_seed + g) / 6) % 3] if head > 0 else ""
	# ASCENDANT_STRONG=1: one faction in turn plays at Normal against two at Easy, the bench's stand-in for a player who is winning.
	var strong: String = FACTIONS[((first_seed + g) / 6) % 3] if OS.get_environment("ASCENDANT_STRONG") == "1" else ""
	options["head_start"] = ahead
	options["head_gold"] = head
	var race := {"holding": 0, "broken": 0}  # the land win: counts begun and counts broken off
	var curve := []  # 12-23, the snowball: after each turn, for each faction in FACTIONS order, [provinces, its fighters, what they cost, its income]
	var fights := []  # battles each turn, anyone's: a game that goes quiet is a dull one
	options["on_turn"] = func(_turn: int, _start: GameState, state: GameState, events: Array):
		fights.append(events.filter(func(e): return WickRules.BATTLE_TYPES.has(String(e.get("type", "")))).size())
		curve.append(FACTIONS.map(func(fid): return _standing(state, fid)))
		for e in events:
			if String(e.get("type", "")) == LandWin.LEAD:
				race.holding += 1
			elif String(e.get("type", "")) == LandWin.BROKEN:
				race.broken += 1
	var r := Simulator.play_game(first_seed + g, seats, seats.map(func(fid): return "ai" if strong.is_empty() or fid == strong else "ai_easy"), cap, Callable(), options)
	var checks := {}
	for v in r.violations:
		checks[String(v.check)] = int(checks.get(String(v.check), 0)) + 1
	return {"seed": first_seed + g, "seats": seats, "winner": r.winner, "winner_seat": r.winner_seat, "draw": r.draw,
		"by_land": r.get("by_land", false), "race": race, "prizes": r.get("prizes", []), "hosts": r.get("hosts", []), "sites": r.get("sites", {}), "mended": int(r.get("mended", 0)),  # 12-22: the simulator's log of the prize provinces
		"map": String(options.map) if not OS.get_environment("ASCENDANT_MAP").begins_with("new") \
			else MapGen.id_for(3, first_seed + g, OS.get_environment("ASCENDANT_MAP").trim_prefix("new").trim_prefix("-")),  # 12-23: the new land it was played on (the simulator made it)
		"neutrals": OS.get_environment("ASCENDANT_NEUTRALS"),
		"finished": r.finished, "turns": r.turns, "fallen": r.get("fallen_order", []).map(func(o): return {"faction": o.faction,
			"turn": o.turn, "by": o.by}),
		"pairs": r.get("pairs", {}), "fights": fights, "curve": curve, "head": ahead, "strong": strong,
		"capital_falls": r.get("capital_falls", []),
		"builds": r.get("builds", {}), "force": _force(r),  # 12-22: where the Candlewake's regulars came from
		"violations": r.violations.size(), "checks": checks, "errors": r.errors.size() + r.script_errors.size(),
		"first_problem": (r.violations + r.errors + r.script_errors).slice(0, 1)}


static func _standing(state: GameState, fid: String) -> Array:
	var fighters := 0
	var worth := 0
	for a in state.armies:
		if a.owner == fid:
			for u in a.units + ([a.commander] if a.commander != null else []):
				fighters += 1
				worth += u.type.cost
	return [state.provinces.filter(func(p): return p.owner == fid).size(), fighters, worth, int(TurnResolver.income_of(state, fid).total)]


## Where the regulars of the faction that keeps a flame came from in game `r` (the simulator's Wick log; band W3's count).
static func _force(r: Dictionary) -> Dictionary:
	var g: Dictionary = Dictionary(r.get("wick", {})).get("candlewake", {})
	return {"start": int(g.get("start_regulars", 0)), "recruited": int(g.get("recruited", 0)), "harvested": int(g.get("harvested", 0)),
		"risen": int(g.get("risen", 0))}


static func read_lines(files: Array) -> Array:
	var rows := []
	for path in files:
		var text := FileAccess.get_file_as_string(String(path))
		for line in text.split("\n", false):
			var row = JSON.parse_string(line)
			if row is Dictionary:
				rows.append(row)
	return rows


## The markdown report of `rows` (play()'s rows).
static func report(rows: Array) -> String:
	var n := rows.size()
	if n == 0:
		return "No games."
	var by_seat := [0, 0, 0]
	var by_faction := {}
	var seated := {}
	var draws := 0
	var unfinished := 0
	var lengths := []
	var violations := 0
	var errors := 0
	var checks := {}
	var first_out := {}
	var out_turns := {}
	for fid in FACTIONS:
		by_faction[fid] = 0
		seated[fid] = 0
		first_out[fid] = 0
		out_turns[fid] = []
	for r in rows:
		for fid in r.seats:
			seated[fid] += 1
		violations += int(r.violations)
		for c in r.get("checks", {}):
			checks[c] = int(checks.get(c, 0)) + int(r.checks[c])
		errors += int(r.errors)
		if not bool(r.finished):
			unfinished += 1
			continue
		lengths.append(int(r.turns))
		if bool(r.draw):
			draws += 1
		elif int(r.winner_seat) > 0:
			by_seat[int(r.winner_seat) - 1] += 1
			by_faction[String(r.winner)] += 1
		var fallen: Array = r.fallen
		if not fallen.is_empty():
			first_out[String(fallen[0].faction)] += 1
		for o in fallen:
			out_turns[String(o.faction)].append(int(o.turn))
	lengths.sort()
	var median := 0.0
	if not lengths.is_empty():
		median = lengths[lengths.size() / 2] if lengths.size() % 2 == 1 else (lengths[lengths.size() / 2 - 1] + lengths[lengths.size() / 2]) / 2.0
	var md := "## Three-way games on %s%s (computer at Normal in every seat, every system on)\n\n" % [
		{"new": "a new land each (small)", "new-m": "a new land each (medium)", "new-l": "a new land each (large)"}.get(OS.get_environment("ASCENDANT_MAP"),
			MapRegistry.display_name(String(rows[0].get("map", MAP)))), ", neutrals: %s" % String(rows[0].neutrals) if not String(rows[0].get("neutrals", "")).is_empty() else ""]
	md += "- **Games:** %d (seeds %d-%d), every seat order of the three factions in turn; %d finished, %d unfinished at the turn cap.\n" % [
		n, int(rows[0].seed), int(rows[-1].seed), n - unfinished, unfinished]
	md += "- **Median length:** %s turns (finished games; min %s, max %s).\n" % [str(median), str(lengths[0]) if not lengths.is_empty() else "-",
		str(lengths[-1]) if not lengths.is_empty() else "-"]
	md += "- **Won by land:** %d.\n" % rows.filter(func(r): return bool(r.get("by_land", false))).size()
	md += "- **Draws:** %d (%s) — target under %d%%: %s.\n" % [draws, _pct(draws, n), int(DRAW_MAX * 100), _verdict(float(draws) / n <= DRAW_MAX, float(draws) / n - DRAW_MAX)]
	var parts := []
	for c in checks:
		parts.append("%s %d" % [c, checks[c]])
	md += "- **Problems:** %d invariant violations%s, %d errors.\n\n" % [violations, " (%s)" % ", ".join(parts) if not parts.is_empty() else "", errors]
	md += "| | wins | of games | win rate | target 25-42% |\n|---|---|---|---|---|\n"
	for s in 3:
		var rate := float(by_seat[s]) / n
		md += "| Seat %d | %d | %d | %s | %s |\n" % [s + 1, by_seat[s], n, _pct(by_seat[s], n), _band(rate)]
	for fid in FACTIONS:
		var rate := float(by_faction[fid]) / maxi(1, seated[fid])
		md += "| %s | %d | %d | %s | %s |\n" % [Simulator.faction_name(fid), by_faction[fid], seated[fid], _pct(by_faction[fid], seated[fid]), _band(rate)]
	md += "\n| Faction | out first | went out (games) | median turn out |\n|---|---|---|---|\n"
	for fid in FACTIONS:
		var t: Array = out_turns[fid]
		t.sort()
		md += "| %s | %d | %d | %s |\n" % [Simulator.faction_name(fid), first_out[fid], t.size(), str(t[t.size() / 2]) if not t.is_empty() else "-"]
	md += pairs_report(rows)
	md += cheap_falls_report(rows)
	md += prizes_report(rows)
	return md


## 12-22 (NeutralRules): when the prize provinces fell. The first time a Noonwatch was broken in each game (median, earliest, the
## games where it was by turn 8: a speed bump; the games where none ever fell: too strong), how often a prize changed hands
## afterwards, who broke the first one, and how many garrisons mended after an attack that failed. "" for games without prizes.
static func prizes_report(rows: Array) -> String:
	var with := rows.filter(func(r): return r.has("prizes"))
	if with.is_empty() or with.all(func(r): return Array(r.prizes).is_empty() and int(r.get("mended", 0)) == 0):
		return ""
	var firsts := []
	var early := 0
	var never := 0
	var retaken := 0
	var broken := 0
	var mended := 0
	var by := {}
	var winner_first := 0
	for r in with:
		var guards: Array = Array(r.prizes).filter(func(p): return bool(p.guard))
		broken += guards.size()
		retaken += Array(r.prizes).size() - guards.size()
		mended += int(r.get("mended", 0))
		if guards.is_empty():
			never += 1
			continue
		firsts.append(int(guards[0].turn))
		if int(guards[0].turn) <= 8:
			early += 1
		by[String(guards[0].faction)] = int(by.get(String(guards[0].faction), 0)) + 1
		if String(guards[0].faction) == String(r.winner):
			winner_first += 1
	firsts.sort()
	var parts := []
	for fid in FACTIONS:
		parts.append("%s %d" % [Simulator.faction_name(fid), int(by.get(fid, 0))])
	var md := "\n- **The first Noonmark fell** in %d of %d games: median turn %s (earliest %s, latest %s); by turn 8 in %d; never in %d (%s).\n" % [
		firsts.size(), with.size(), str(firsts[firsts.size() / 2]) if not firsts.is_empty() else "-", str(firsts[0]) if not firsts.is_empty() else "-",
		str(firsts[-1]) if not firsts.is_empty() else "-", early, never, _pct(never, with.size())]
	md += "- **Guards broken:** %d in all (%.1f a game); a Noonmark then changed hands %d times; the first was broken by: %s; by the game's winner in %d of %d.\n" % [
		broken, float(broken) / with.size(), retaken, ", ".join(parts), winner_first, firsts.size()]
	md += "- **Garrisons that mended (after an attack that failed, or a ritual's wounds):** %d.\n" % mended
	return md


## The capital cover (12-10): the games in which a seat's capital fell to an army smaller than the forces that seat had elsewhere on
## the map at the turn's start (its host was away and could have held it), by the faction that lost it. Rows from before the
## measure carry no "capital_falls" and count as none.
static func cheap_falls_report(rows: Array) -> String:
	var games := 0
	var falls := 0
	var by := {}
	for r in rows:
		var cheap: Array = Array(r.get("capital_falls", [])).filter(func(c): return bool(c.get("cheap", false)))
		falls += Array(r.get("capital_falls", [])).size()
		if cheap.is_empty():
			continue
		games += 1
		for c in cheap:
			by[String(c.faction)] = int(by.get(String(c.faction), 0)) + 1
	var parts := []
	for fid in FACTIONS:
		parts.append("%s %d" % [Simulator.faction_name(fid), int(by.get(fid, 0))])
	return "- **A capital fell to a smaller army than its seat had elsewhere** in %d of %d games (%d capitals fell in all; by who lost it: %s).\n" % [
		games, rows.size(), falls, ", ".join(parts)]


## Newcomer round 6 ("it felt like 2 against 1"): do the rivals fight each other? Battles between each pair of factions (a battle of all
## three counts for every pair), the games in which they met at least once, and, in the games where a faction went out, whether the two
## left had fought each other before it fell (a "pile-on" when they had not: both only fought the one that fell).
static func pairs_report(rows: Array) -> String:
	var keys := []
	for i in FACTIONS.size():
		for j in range(i + 1, FACTIONS.size()):
			var ab := [FACTIONS[i], FACTIONS[j]]
			ab.sort()
			keys.append("%s|%s" % ab)
	var battles := {}
	var games := {}
	for k in keys:
		battles[k] = 0
		games[k] = 0
	var all_three := 0
	var fell_games := 0
	var survivors_fought := 0
	var total := 0
	for r in rows:
		var pairs: Dictionary = r.get("pairs", {})
		var met := 0
		for k in keys:
			var turns: Array = pairs.get(k, [])
			battles[k] += turns.size()
			total += turns.size()
			if not turns.is_empty():
				games[k] += 1
				met += 1
		if met == keys.size():
			all_three += 1
		var fallen: Array = r.get("fallen", [])
		if fallen.is_empty():
			continue
		fell_games += 1
		var first: Dictionary = fallen[0]
		var left: Array = FACTIONS.filter(func(f): return f != String(first.faction))
		left.sort()
		var before: Array = (pairs.get("%s|%s" % left, []) as Array).filter(func(t): return int(t) <= int(first.turn))
		if not before.is_empty():
			survivors_fought += 1
	var md := "\n| Pair | battles | share of battles | games they met |\n|---|---|---|---|\n"
	for k in keys:
		var names: Array = Array(String(k).split("|")).map(func(f): return Simulator.faction_name(String(f)))
		md += "| %s vs %s | %d | %s | %d of %d |\n" % [names[0], names[1], battles[k], _pct(battles[k], total), games[k], rows.size()]
	md += "\n- **All three pairs fought** in %d of %d games.\n" % [all_three, rows.size()]
	md += "- **The two left fought each other before the first faction fell** in %d of %d games where one fell (%s); the rest were a pile-on.\n" % [
		survivors_fought, fell_games, _pct(survivors_fought, fell_games)]
	return md


static func _band(rate: float) -> String:
	if rate < WIN_BAND[0]:
		return "under by %.1f points" % ((WIN_BAND[0] - rate) * 100.0)
	if rate > WIN_BAND[1]:
		return "over by %.1f points" % ((rate - WIN_BAND[1]) * 100.0)
	return "in band"


static func _verdict(ok: bool, over: float) -> String:
	return "met" if ok else "over by %.1f points" % (over * 100.0)


static func _pct(a, b) -> String:
	return "%.1f%%" % (100.0 * float(a) / maxf(1.0, float(b)))


static func _arg(args: PackedStringArray, key: String, fallback: String) -> String:
	var i := args.find(key)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else fallback
