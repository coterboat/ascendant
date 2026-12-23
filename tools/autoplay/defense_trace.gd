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
	var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true, "map": ThreeWay.MAP,
		"fog_probe": false, "land_win": OS.get_environment("ASCENDANT_LAND") == "1", "defense": true}
	var by := {}
	for fid in seats:
		by[fid] = {"raises": 0, "gold": 0, "income": 0, "alone": 0, "alone_held": 0, "beside": 0, "beside_held": 0, "levies_lost": 0,
			"took_levied": 0, "took_open": 0, "attacks_on_levy": 0, "lost_to_levy": 0}
	options["on_turn"] = func(_turn: int, _start: GameState, _state: GameState, events: Array):
		for e in events:
			var type := String(e.get("type", ""))
			var numbers: Dictionary = e.get("numbers", {})
			if type == "defense_raised":
				by[e.factions[0]].raises += 1
				by[e.factions[0]].gold += int(numbers.get("cost", 0))
			elif type == "income":
				by[e.factions[0]].income += int(numbers.get("income", 0))
			elif type == "battle" and numbers.has("levy"):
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
			elif type == "captured" and String(e.get("cause", "")) == "undefended_enemy" and by.has(e.factions[0]):
				by[e.factions[0]].took_open += 1
	var r := Simulator.play_game(first_seed + g, seats, ["ai", "ai", "ai"], Simulator.TURN_CAP, Callable(), options)
	return {"seed": first_seed + g, "seats": seats, "winner": r.winner, "turns": r.turns, "by": by,
		"errors": r.errors.size() + r.script_errors.size() + r.violations.size()}


static func report(rows: Array) -> String:
	var total := {}
	var turns := 0
	for row in rows:
		turns += int(row.turns)
		for fid in row.by:
			if not total.has(fid):
				total[fid] = {}
			for key in row.by[fid]:
				total[fid][key] = int(total[fid].get(key, 0)) + int(row.by[fid][key])
	var n := maxi(1, rows.size())
	var lines := ["%d games, %.1f turns a game. A game, per faction:" % [rows.size(), float(turns) / n], "",
		"| faction | raises | gold on levies | share of income | levy alone: battles (held) | beside an army (held) | levy fighters lost | provinces taken through a levy | taken with nobody there | armies lost to a lone levy |",
		"|---|---|---|---|---|---|---|---|---|---|"]
	var fids: Array = total.keys()
	fids.sort()
	for fid in fids:
		var t: Dictionary = total[fid]
		lines.append("| %s | %.1f | %.0f | %.1f%% | %.1f (%.1f) | %.1f (%.1f) | %.1f | %.1f | %.1f | %.1f |" % [fid, float(t.raises) / n, float(t.gold) / n,
			100.0 * float(t.gold) / maxf(1.0, float(t.income)), float(t.alone) / n, float(t.alone_held) / n, float(t.beside) / n, float(t.beside_held) / n,
			float(t.levies_lost) / n, float(t.took_levied) / n, float(t.took_open) / n, float(t.lost_to_levy) / n])
	return "\n".join(lines)
