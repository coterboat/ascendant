extends SceneTree
## 12-23 (docs/cloud-run-1222-commanders.md): who has a leader when it matters, in duels. Plays check.py's duel games (the Twin Isle,
## seats swapped on odd games, every system, Standard pace when ASCENDANT_PACE says so) and writes one JSON line a game: per faction
## its battles against the rival ("rival"), those it fought with a commander or its ruler on its side ("led"), those it won of each
## ("won_led", "won_unled"), the commanders it hired ("hired") and the gold they cost ("leader_gold") beside all its recruit gold
## ("gold"), and by turn 10 and 20 its armies with units, how many had a commander, and the provinces they stood in.
##   godot --headless --path . -s tools/autoplay/leader_trace.gd -- --duel kingdom,candlewake --from 0 --to 30 --jsonl OUT.jsonl
##   godot --headless --path . -s tools/autoplay/leader_trace.gd -- --report A.jsonl B.jsonl
const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _t := {}
var _pair := []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--report"):
		_report(args.slice(args.find("--report") + 1))
		quit(0)
		return
	_pair = Array(ThreeWay._arg(args, "--duel", "kingdom,candlewake").split(","))
	var out := FileAccess.open(ThreeWay._arg(args, "--jsonl", "user://leaders.jsonl"), FileAccess.WRITE)
	for g in range(int(ThreeWay._arg(args, "--from", "0")), int(ThreeWay._arg(args, "--to", "30"))):
		var seats: Array = _pair.duplicate()
		if g % 2 == 1:
			seats.reverse()
		_t = {}
		for fid in seats:
			_t[fid] = {"rival": 0, "led": 0, "won_led": 0, "won_unled": 0, "hired": 0, "leader_gold": 0, "gold": 0, "at": {}}
		var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true, "fog_probe": false,
			"on_turn": _on_turn}
		if not OS.get_environment("ASCENDANT_PACE").is_empty():
			options["pace"] = OS.get_environment("ASCENDANT_PACE")
		var r := Simulator.play_game(1 + g, seats, ["ai", "ai"], Simulator.TURN_CAP, Callable(), options)
		out.store_line(JSON.stringify({"seed": 1 + g, "seats": seats, "winner": r.winner, "turns": r.turns, "tally": _t,
			"problems": r.errors.size() + r.script_errors.size() + r.violations.size()}))
		out.flush()
	quit(0)


func _on_turn(turn: int, _start: GameState, state: GameState, events: Array) -> void:
	for e in events:
		var type := String(e.type)
		if type == "recruited":
			var fid := String(Array(e.factions).front())
			if _t.has(fid):
				_t[fid].gold += int(e.numbers.get("cost", 0))
				for k in OfficerRules.kinds(state.find_faction(fid)):
					if String(e.text).contains(" recruited %s " % k.name):
						_t[fid].hired += 1
						_t[fid].leader_gold += int(e.numbers.get("cost", 0))
		if type != "battle" and type != "border_battle":
			continue
		var battle_log: Dictionary = e.numbers.get("log", {})
		var sides: Array = battle_log.get("sides", [])
		var here := sides.map(func(s): return String(s.faction))
		if not (here.has(_pair[0]) and here.has(_pair[1])):
			continue
		var led := {}
		for f in battle_log.get("fighters", []):
			if ["commander", "ruler"].has(String(f.get("role", ""))):
				led[String(sides[int(f.side)].faction)] = true
		for fid in _pair:
			_t[fid].rival += 1
			var won: bool = String(e.numbers.get("winner", "")) == fid
			if led.has(fid):
				_t[fid].led += 1
				_t[fid].won_led += int(won)
			else:
				_t[fid].won_unled += int(won)
	if turn == 10 or turn == 20:
		for fid in _pair:
			var places := {}
			var n := 0
			var with := 0
			for a in state.armies:
				if a.owner == fid and a.ruler == null and not a.units.is_empty():
					n += 1
					with += int(a.commander != null)
					places[a.location] = true
			_t[fid].at[str(turn)] = {"armies": n, "led": with, "places": places.size()}


func _report(files: Array) -> void:
	var sum := {}
	var games := 0
	for path in files:
		for line in FileAccess.get_file_as_string(String(path)).split("\n", false):
			var row: Dictionary = JSON.parse_string(line)
			games += 1
			for fid in row.tally:
				if not sum.has(fid):
					sum[fid] = {"won": 0, "rival": 0, "led": 0, "won_led": 0, "won_unled": 0, "hired": 0, "leader_gold": 0, "gold": 0, "t20": [0, 0, 0, 0]}
				var t: Dictionary = row.tally[fid]
				for key in ["rival", "led", "won_led", "won_unled", "hired", "leader_gold", "gold"]:
					sum[fid][key] += int(t[key])
				sum[fid].won += int(String(row.winner) == fid)
				if t.at.has("20"):
					sum[fid].t20[0] += 1
					sum[fid].t20[1] += int(t.at["20"].armies)
					sum[fid].t20[2] += int(t.at["20"].led)
					sum[fid].t20[3] += int(t.at["20"].places)
	print("%d duels" % games)
	print("| faction | won | commanders hired a game | gold on them, of all recruit gold | battles against the rival a game | fought with a leader | won with / without one | at turn 20: armies, with a commander, places |")
	print("|---|---|---|---|---|---|---|---|")
	for fid in sum:
		var s: Dictionary = sum[fid]
		var n20 := maxi(1, int(s.t20[0]))
		print("| %s | %d | %.1f | %d%% | %.1f | %d%% | %d of %d / %d of %d | %.1f, %.1f, %.1f |" % [fid, s.won, float(s.hired) / games,
			roundi(100.0 * s.leader_gold / maxi(1, s.gold)), float(s.rival) / games, roundi(100.0 * s.led / maxi(1, s.rival)),
			s.won_led, s.led, s.won_unled, s.rival - s.led, float(s.t20[1]) / n20, float(s.t20[2]) / n20, float(s.t20[3]) / n20])
