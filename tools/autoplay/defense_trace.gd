extends SceneTree
## What province defense (DefenseRules) does in the bench's games of three: the same games as three_way.gd (Noonfork, every system on,
## the computer at Normal, seed and seat rotation by game number), with the rule on, counting per game and per faction what the levies
## did: raises bought and their gold, battles a levy fought alone and beside an army, how those ended, levy fighters lost, and provinces
## taken after beating a levy against provinces taken with nobody there. One JSON line a game.
##   ASCENDANT_LAND=1 godot --headless --path . -s tools/autoplay/defense_trace.gd -- --games 30 --seed 1 [--from K --to M] --jsonl OUT.jsonl
##   godot --headless --path . -s tools/autoplay/defense_trace.gd -- --report OUT.jsonl [MORE.jsonl ...]

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var at := args.find("--report")
	if at >= 0:
		print(report(ThreeWay.read_lines(Array(args.slice(at + 1)).filter(func(a): return not String(a).begins_with("--")))))
		quit(0)
		return
	var games := int(ThreeWay._arg(args, "--games", "30"))
	var first_seed := int(ThreeWay._arg(args, "--seed", "1"))
	var from := int(ThreeWay._arg(args, "--from", "0"))
	var to := int(ThreeWay._arg(args, "--to", str(games)))
	var path := ThreeWay._arg(args, "--jsonl", "")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE) if not path.is_empty() else null
	for g in range(from, mini(to, games)):
		var line := JSON.stringify(play(g, first_seed))
		print(line)
		if f != null:
			f.store_line(line)
			f.flush()
	quit(0)


static func play(g: int, first_seed: int) -> Dictionary:
	var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
	# The rule and its variants come from the environment, as for the bench (Simulator.defense_on, ASCENDANT_DEFENSE_STRONG, _DELAY, _NOSPOILS).
	var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true, "map": ThreeWay.MAP,
		"fog_probe": false, "land_win": OS.get_environment("ASCENDANT_LAND") == "1"}
	var by := {}
	for fid in seats:
		by[fid] = {"raises": 0, "gold": 0, "income": 0, "alone": 0, "alone_held": 0, "beside": 0, "beside_held": 0, "levies_lost": 0,
			"took_levied": 0, "took_open": 0, "attacks_on_levy": 0, "lost_to_levy": 0, "battles": 0, "attacks": 0, "attacks_lost": 0,
			"attacks_weaker": 0, "contested": 0, "answered": 0, "taken_after_hold": 0}
	var flags := {}  # the switches as the game itself had them, read inside the game (a row proves which rule it played)
	var fought := []  # per turn: whether any battle was fought anywhere
	var leaders := []  # per turn: the faction alone in front by provinces owned, "" on a tie
	var claims := {}  # design B: province id -> the owner whose levy was beaten there last turn
	options["on_turn"] = func(_turn: int, _start: GameState, state: GameState, events: Array):
		if state == null:
			if OS.get_environment("DBG") == "1":
				for e in events:
					print("DBG ", _turn, " ", e.get("type"), " ", e.get("provinces"), " ", e.get("factions"), " ", e.get("armies"), " ", e.get("cause"), " ", String(e.get("text", "")).left(160))
			return  # the resolved state did not validate; the simulator records the error
		flags["defense"] = state.defense
		flags["strong"] = state.defense_strong
		flags["delay"] = state.defense_delay
		flags["no_spoils"] = DefenseRules.no_spoils
		flags["seats"] = state.factions.size()
		var any := false
		var open_claims := claims.duplicate()
		claims.clear()
		for e in events:
			var type := String(e.get("type", ""))
			var numbers: Dictionary = e.get("numbers", {})
			if type == "defense_raised":
				by[e.factions[0]].raises += 1
				by[e.factions[0]].gold += int(numbers.get("cost", 0))
			elif type == "income":
				by[e.factions[0]].income += int(numbers.get("income", 0))
			elif type == "battle" or type == "border_battle":
				any = true
				var defender := String(numbers.get("defender", ""))
				var strengths: Dictionary = numbers.get("strengths", {})
				for fid in e.factions:
					if not by.has(fid):
						continue
					by[fid].battles += 1
					if not defender.is_empty() and fid != defender:
						by[fid].attacks += 1
						if String(numbers.winner) != fid:
							by[fid].attacks_lost += 1
						if int(strengths.get(fid, 0)) < int(strengths.get(defender, 0)):
							by[fid].attacks_weaker += 1
				if numbers.has("levy"):
					var levy: Dictionary = numbers.levy
					var owner := String(levy.faction)
					var alone := true
					for side in numbers.get("report", {}).get("sides", []):
						if String(side.faction) == owner and int(side.fighters_start) > int(levy.before):
							alone = false
					var held := String(numbers.winner) == owner
					by[owner]["alone" if alone else "beside"] += 1
					if held:
						by[owner]["alone_held" if alone else "beside_held"] += 1
					by[owner].levies_lost += int(levy.before) - int(levy.after)
					for fid in e.factions:
						if fid != owner and by.has(fid):
							by[fid].attacks_on_levy += 1
							if held:
								by[fid].lost_to_levy += 1
							elif alone:
								by[fid].took_levied += 1
			elif type == "province_contested":
				by[e.factions[1]].contested += 1
				claims[String(e.provinces[0])] = String(e.factions[1])
			elif type == "captured" and by.has(e.factions[0]):
				if String(e.get("cause", "")) == "undefended_enemy":
					by[e.factions[0]].took_open += 1
				elif String(e.get("cause", "")) == "held_a_turn":
					by[e.factions[0]].taken_after_hold += 1
		for pid in open_claims:  # the turn after a levy was beaten: the owner still has the province, so its answer worked (or the army left)
			var p := state.find_province(String(pid))
			if p != null and p.owner == String(open_claims[pid]) and by.has(p.owner):
				by[p.owner].answered += 1
		fought.append(any)
		var owned := {}
		for p in state.provinces:
			if by.has(p.owner):
				owned[p.owner] = int(owned.get(p.owner, 0)) + 1
		var best := ""
		var tie := false
		for fid in seats:
			if best.is_empty() or int(owned.get(fid, 0)) > int(owned.get(best, 0)):
				best = fid
				tie = false
			elif int(owned.get(fid, 0)) == int(owned.get(best, 0)):
				tie = true
		leaders.append("" if tie else best)
	var r := Simulator.play_game(first_seed + g, seats, ["ai", "ai", "ai"], Simulator.TURN_CAP, Callable(), options)
	var last := fought.slice(fought.size() - maxi(1, fought.size() / 3))
	# Decided turn: the first turn from which the winner was alone in front by provinces for the rest of the game.
	var decided := leaders.size()
	while decided > 0 and String(leaders[decided - 1]) == String(r.winner):
		decided -= 1
	return {"decided": decided + 1 if not String(r.winner).is_empty() else 0, "seed": first_seed + g, "seats": seats, "winner": r.winner, "turns": r.turns, "by_land": r.get("by_land", false),
		"flags": flags, "finished": r.finished, "fallen": r.get("fallen_order", []).size(), "by": by,
		"quiet_last_third": last.count(false), "last_third": last.size(), "quiet": fought.count(false),
		"errors": r.errors.size() + r.script_errors.size() + r.violations.size()}


## The markdown rows of `rows`: the band, the length, and what the levies and the armies did, a game.
static func report(rows: Array) -> String:
	var n := maxi(1, rows.size())
	var total := {}
	var wins := {}
	var turns := []
	var quiet := 0
	var third := 0
	var by_land := 0
	var out_n := 0
	var errors := 0
	var unfinished := 0
	var decided := []
	for row in rows:
		if int(row.get("decided", 0)) > 0:
			decided.append(int(row.decided))
		turns.append(int(row.turns))
		wins[String(row.winner)] = int(wins.get(String(row.winner), 0)) + 1
		quiet += int(row.get("quiet_last_third", 0))
		third += int(row.get("last_third", 0))
		by_land += 1 if row.get("by_land", false) else 0
		out_n += int(row.get("fallen", 0))
		errors += int(row.get("errors", 0))
		unfinished += 0 if row.get("finished", true) else 1
		for fid in row.by:
			if not total.has(fid):
				total[fid] = {}
			for key in row.by[fid]:
				total[fid][key] = int(total[fid].get(key, 0)) + int(row.by[fid][key])
	turns.sort()
	decided.sort()
	var median: float = float(turns[turns.size() / 2]) if turns.size() % 2 == 1 else (turns[turns.size() / 2 - 1] + turns[turns.size() / 2]) / 2.0
	var seen := {}
	for row in rows:
		seen[JSON.stringify(row.get("flags", {}))] = int(seen.get(JSON.stringify(row.get("flags", {})), 0)) + 1
	var lines := ["Switches as read inside the games: %s" % JSON.stringify(seen), "%d games. Won: Crown %.1f%% / Clans %.1f%% / Candlewake %.1f%%. Median %.1f turns. By land %d, put out %d, unfinished %d, errors %d. Turns with no battle anywhere in the last third: %.1f%% (%.1f a game)." % [
		rows.size(), 100.0 * int(wins.get("kingdom", 0)) / n, 100.0 * int(wins.get("beasts", 0)) / n, 100.0 * int(wins.get("candlewake", 0)) / n, median,
		by_land, out_n, unfinished, errors, 100.0 * quiet / maxf(1.0, float(third)), float(quiet) / n],
		"Decided (the turn from which the winner led in provinces to the end): median turn %s, in %d games with a winner and the column." % [
			str(decided[decided.size() / 2]) if not decided.is_empty() else "not recorded", decided.size()], "",
		"| a game, per faction | battles | attacks | ...lost | ...made with the smaller force | levy alone: battles (held) | beside an army (held) | levy fighters lost | taken through a levy | taken with nobody there | contested (owner kept it) | raises | gold on levies (of income) |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var fids: Array = total.keys()
	fids.sort()
	for fid in fids:
		var t: Dictionary = total[fid]
		lines.append("| %s | %.1f | %.1f | %.0f%% | %.0f%% | %.1f (%.1f) | %.1f (%.1f) | %.1f | %.1f | %.1f | %.1f (%.1f) | %.1f | %.0f (%.1f%%) |" % [fid, float(t.battles) / n,
			float(t.attacks) / n, 100.0 * float(t.attacks_lost) / maxf(1.0, float(t.attacks)), 100.0 * float(t.attacks_weaker) / maxf(1.0, float(t.attacks)),
			float(t.alone) / n, float(t.alone_held) / n, float(t.beside) / n, float(t.beside_held) / n, float(t.levies_lost) / n, float(t.took_levied) / n,
			float(t.took_open) / n, float(t.contested) / n, float(t.answered) / n, float(t.raises) / n, float(t.gold) / n,
			100.0 * float(t.gold) / maxf(1.0, float(t.income))])
	return "\n".join(lines)
