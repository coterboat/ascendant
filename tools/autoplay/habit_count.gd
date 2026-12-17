extends SceneTree
## Counts the computer's habits the 12-17 habit hunt named (docs/cloud-run-1217-ai.md), over the bench's own games, so a fix is
## judged on the habit it was aimed at and not only on who wins. One JSON line a game; --report adds them up.
##   godot --headless --path . -s tools/autoplay/habit_count.gd -- --three-way --seed 1 --games 60 [--from K --to M] --jsonl OUT
##   godot --headless --path . -s tools/autoplay/habit_count.gd -- --pair kingdom,candlewake --seed 1 --games 30 --jsonl OUT
##   godot --headless --path . -s tools/autoplay/habit_count.gd -- --report OUT [MORE ...]
## Per game: "gates" (battles outside a capital's standing walls because an army of its owner arrived as the enemy did and the
## garrison came out beside it: ticket 15's rule), "gates_lost" (those its owner lost) and "gates_fell" (those after which the
## capital changed hands that turn); "falls" (capitals taken); "sieges" (sieges of a rival's capital begun), "left" (such sieges
## ended by the besieger walking away) and "left_at_breach" (walked away from with the walls at 0 or falling that turn);
## "sit" (seat-turns from turn 6 with four fifths or more of a seat's fighters in its own capital while it had at least as many
## fighters as every rival) and "seat_turns" (seat-turns from turn 6); "turns", "winner", "finished".

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _seats := []
var _row := {}
var _siege_walls := {}  # capital id -> its walls at the start of the turn, while a siege stands there


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var report_at := args.find("--report")
	if report_at >= 0:
		print(report(ThreeWay.read_lines(args.slice(report_at + 1))))
		quit(0)
		return
	var first_seed := int(ThreeWay._arg(args, "--seed", "1"))
	var games := int(ThreeWay._arg(args, "--games", "60"))
	var from := int(ThreeWay._arg(args, "--from", "0"))
	var to := int(ThreeWay._arg(args, "--to", str(games)))
	var cap := int(ThreeWay._arg(args, "--turn-cap", str(Simulator.TURN_CAP)))
	var path := ThreeWay._arg(args, "--jsonl", "")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE) if not path.is_empty() else null
	for g in range(from, mini(to, games)):
		var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
			"fog_probe": false, "on_turn": _on_turn}
		if args.has("--three-way"):
			_seats = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
			options["map"] = ThreeWay.MAP
		else:
			_seats = Array(ThreeWay._arg(args, "--pair", "kingdom,beasts").split(","))
		_row = {"seed": first_seed + g, "seats": _seats, "gates": 0, "gates_lost": 0, "gates_fell": 0, "falls": 0, "sieges": 0, "left": 0,
			"left_at_breach": 0, "sit": 0, "seat_turns": 0}
		_siege_walls = {}
		var r := Simulator.play_game(first_seed + g, _seats, _seats.map(func(_s): return "ai"), cap, Callable(), options)
		_row["turns"] = r.turns
		_row["winner"] = r.winner
		_row["finished"] = r.finished
		var line := JSON.stringify(_row)
		print(line)
		if f != null:
			f.store_line(line)
			f.flush()
	quit(0)


static func _size(a: Army) -> int:
	return a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)


func _on_turn(turn: int, before: GameState, state: GameState, events: Array) -> void:
	var capitals := {}  # capital id -> its owner's faction id, as the turn began
	var totals := {}
	var home := {}
	for fid in _seats:
		var f := before.find_faction(fid)
		if f == null or EliminationRules.is_out(before, fid):
			continue
		var cap := before.find_province(f.capital)
		if cap != null and cap.owner == fid:
			capitals[f.capital] = fid
		totals[fid] = 0
		home[fid] = 0
	for a in before.armies:
		if totals.has(a.owner):
			totals[a.owner] += _size(a)
			if a.location == before.find_faction(a.owner).capital:
				home[a.owner] += _size(a)
	if turn >= 6:
		for fid in totals:
			_row.seat_turns += 1
			var most := true
			for other in totals:
				if other != fid and int(totals[other]) > int(totals[fid]):
					most = false
			if most and int(totals[fid]) >= 10 and float(home[fid]) >= 0.8 * float(totals[fid]):
				_row.sit += 1
	var fell := {}
	for e in events:
		if String(e.get("type", "")) == "captured":
			for pid in e.get("provinces", []):
				if capitals.has(pid) and state.find_province(pid).owner != capitals[pid]:
					fell[pid] = true
					_row.falls += 1
	for e in events:
		var type := String(e.get("type", ""))
		var pid := String(Array(e.get("provinces", [""]))[0]) if not Array(e.get("provinces", [])).is_empty() else ""
		if not capitals.has(pid):
			continue
		if type == "battle":
			var siege: Dictionary = e.get("numbers", {}).get("siege", {})
			if String(siege.get("why", "")) == "relief_sally" and int(siege.get("walls", before.find_province(pid).walls)) > 0:
				_row.gates += 1
				if String(e.numbers.get("winner", "")) != String(capitals[pid]):
					_row.gates_lost += 1
				if fell.has(pid):
					_row.gates_fell += 1
		elif type == "siege_started":
			_row.sieges += 1
		elif type == "siege_lifted" and String(e.get("cause", "")) == "left":
			_row.left += 1
			var p := before.find_province(pid)
			var dmg := int(SiegeRules.siege_damage_at(before, pid).total)
			if p.walls <= dmg:
				_row.left_at_breach += 1


static func report(rows: Array) -> String:
	var keys := ["gates", "gates_lost", "gates_fell", "falls", "sieges", "left", "left_at_breach", "sit", "seat_turns"]
	var sums := {}
	for k in keys:
		sums[k] = 0
	var turns := 0
	var unfinished := 0
	for r in rows:
		for k in keys:
			sums[k] += int(r.get(k, 0))
		turns += int(r.turns)
		unfinished += 0 if bool(r.finished) else 1
	var lines := ["%d games, %d turns, %d unfinished" % [rows.size(), turns, unfinished]]
	lines.append("capitals taken: %d; in a battle outside standing walls that an arriving army brought on: %d (such battles: %d, lost by the owner: %d)" % [
		sums.falls, sums.gates_fell, sums.gates, sums.gates_lost])
	lines.append("sieges of a rival capital begun: %d; left by the besieger: %d (%d of them with the walls falling that turn or down)" % [
		sums.sieges, sums.left, sums.left_at_breach])
	lines.append("seat-turns sitting at home with the most fighters: %d of %d (%.1f%%)" % [sums.sit, sums.seat_turns,
		100.0 * sums.sit / maxf(1.0, float(sums.seat_turns))])
	return "\n".join(lines)
