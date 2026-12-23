extends SceneTree
## 12-22 (docs/cloud-run-1222-commanders.md): what the computer does with hired commanders in games of three. Plays three_way.gd's
## games with hired commanders on (the win by land on, as the bench) and writes one JSON line a game: per faction the commanders it
## hired by kind, the gold they cost, how many fell, the hit points their march traits healed, and how many of its armies had a
## leader at the end of each turn ("led") out of those with units ("armies").
##   godot --headless --path . -s tools/autoplay/commander_trace.gd -- --games 20 --seed 1 [--from K --to M] --jsonl OUT.jsonl
##   godot --headless --path . -s tools/autoplay/commander_trace.gd -- --report A.jsonl B.jsonl

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _tally := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--report"):
		_report(args.slice(args.find("--report") + 1))
		quit(0)
		return
	var first := int(ThreeWay._arg(args, "--seed", "1"))
	var out := FileAccess.open(ThreeWay._arg(args, "--jsonl", "user://commanders.jsonl"), FileAccess.WRITE)
	for g in range(int(ThreeWay._arg(args, "--from", "0")), mini(int(ThreeWay._arg(args, "--to", "20")), int(ThreeWay._arg(args, "--games", "20")))):
		_tally = {}
		for fid in ThreeWay.FACTIONS:
			_tally[fid] = {"hired": {}, "gold": 0, "fell": 0, "healed": 0, "led": 0, "armies": 0, "largest": 0, "over": 0}
		var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		var r := Simulator.play_game(first + g, seats, ["ai", "ai", "ai"], Simulator.TURN_CAP, Callable(), {"rulers": true, "paths": true,
			"magic": true, "sieges": true, "independents": true, "fog": true, "map": ThreeWay.MAP, "fog_probe": false, "land_win": true,
			"officers": true, "on_turn": _on_turn})
		out.store_line(JSON.stringify({"seed": first + g, "seats": seats, "winner": r.winner, "turns": r.turns, "tally": _tally,
			"errors": r.errors.size() + r.script_errors.size(), "violations": r.violations.size(),
			"first_problem": (r.violations + r.errors + r.script_errors).slice(0, 1)}))
		out.flush()
	quit(0)


func _on_turn(_turn: int, _start: GameState, state: GameState, events: Array) -> void:
	for e in events:
		var fid := String(Array(e.get("factions", [""])).front())
		if not _tally.has(fid):
			continue
		match String(e.type):
			"recruited":
				var f := state.find_faction(fid)
				for k in OfficerRules.kinds(f):
					if String(e.text).contains(" recruited %s " % k.name):
						_tally[fid].hired[k.id] = int(_tally[fid].hired.get(k.id, 0)) + 1
						_tally[fid].gold += int(e.numbers.get("cost", 0))
			"commander_fell":
				_tally[fid].fell += 1
			"commander_tended":
				_tally[fid].healed += int(e.numbers.get("hp", 0))
	for a in state.armies:
		if _tally.has(a.owner) and a.ruler == null and not a.units.is_empty():
			_tally[a.owner].armies += 1
			_tally[a.owner].led += int(a.commander != null)
			_tally[a.owner].largest = maxi(int(_tally[a.owner].largest), a.units.size())
			_tally[a.owner].over += int(int(OfficerRules.armies_command(state, [a]).get("morale", 0)) < 0)


func _report(files: Array) -> void:
	var sum := {}
	var games := 0
	var problems := 0
	for path in files:
		for line in FileAccess.get_file_as_string(String(path)).split("\n", false):
			var row: Dictionary = JSON.parse_string(line)
			games += 1
			problems += int(row.errors) + int(row.violations)
			for fid in row.tally:
				if not sum.has(fid):
					sum[fid] = {"hired": {}, "gold": 0, "fell": 0, "healed": 0, "led": 0, "armies": 0, "won": 0, "largest": [], "over": 0}
				var t: Dictionary = row.tally[fid]
				for k in t.hired:
					sum[fid].hired[k] = int(sum[fid].hired.get(k, 0)) + int(t.hired[k])
				for key in ["gold", "fell", "healed", "led", "armies", "over"]:
					sum[fid][key] += int(t.get(key, 0))
				sum[fid].largest.append(int(t.get("largest", 0)))
				sum[fid].won += int(String(row.winner) == fid)
	print("%d games, %d problems" % [games, problems])
	print("| faction | won | hired a game, by kind | gold on them a game | fell a game | healed by march traits a game | armies with a leader |")
	print("|---|---|---|---|---|---|---|")
	for fid in sum:
		var s: Dictionary = sum[fid]
		var kinds := []
		for k in s.hired:
			kinds.append("%s %.1f" % [k, float(s.hired[k]) / games])
		print("| %s | %d | %s | %.0f | %.1f | %.0f hp | %d%% |" % [fid, s.won, ", ".join(kinds) if not kinds.is_empty() else "none", float(s.gold) / games,
			float(s.fell) / games, float(s.healed) / games, roundi(100.0 * s.led / maxi(1, s.led + 0 * s.armies) * s.led / maxi(1, s.armies)) if false else roundi(100.0 * s.led / maxi(1, s.armies))])
	print("")
	print("| faction | largest army in a game: median, most | army-turns over its own leader's command |")
	print("|---|---|---|")
	for fid in sum:
		var big: Array = sum[fid].largest
		big.sort()
		print("| %s | %d, %d units | %d%% |" % [fid, big[big.size() / 2], big.back(), roundi(100.0 * sum[fid].over / maxi(1, sum[fid].armies))])
