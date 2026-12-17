extends SceneTree
## A computer game as a story, for reading by eye (lane ai 12-17: "list decisions a person would never make"). Plays one game with
## every system on, as three_way.gd (a game of three on Noonfork) or pairs.gd (two seats on Twin Isle) play it, and prints each
## turn: per seat its gold, land and armies (where, how many fighters, where they were ordered), its other orders in short, and its
## computer's notes; then the turn's events in the report's own words. Nothing in the game changes: it reads the simulator's
## on_plan and on_turn hooks only, so the game is the one three_way.gd / pairs.gd play on that seed.
##
##   godot --headless --path . -s tools/autoplay/game_story.gd -- --three-way --seed 7 [--turn-cap 60] [--out story.txt]
##   godot --headless --path . -s tools/autoplay/game_story.gd -- --seats kingdom,candlewake --seed 3 [--out story.txt]

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")
const QUIET_EVENTS := ["income", "upkeep", "recruit", "research", "research_progress", "wick_flame", "heal"]

var _lines: PackedStringArray = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var game_seed := int(_arg(args, "--seed", "1"))
	var cap := int(_arg(args, "--turn-cap", str(Simulator.TURN_CAP)))
	var seats: Array = []
	var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
		"fog_probe": false, "on_plan": _on_plan, "on_turn": _on_turn}
	if args.has("--three-way"):
		seats = ThreeWay.ORDERS[(game_seed - 1) % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		options["map"] = ThreeWay.MAP
	else:
		seats = Array(_arg(args, "--seats", "kingdom,beasts").split(","))
	_say("==== seed %d, seats %s, turn cap %d ====" % [game_seed, seats, cap])
	var r := Simulator.play_game(game_seed, seats, seats.map(func(_s): return "ai"), cap, Callable(), options)
	_say("==== end: winner %s (seat %s), turns %d, draw %s, finished %s ====" % [r.get("winner", ""), r.get("winner_seat", ""),
		int(r.get("turns", 0)), r.get("draw", false), r.get("finished", false)])
	for c in r.get("capital_falls", []):
		_say("  capital fall: %s" % [c])
	var out := _arg(args, "--out", "")
	if not out.is_empty():
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string("\n".join(_lines) + "\n")
		f.close()
	else:
		print("\n".join(_lines))
	quit(0)


static func _arg(args: PackedStringArray, key: String, fallback: String) -> String:
	var i := args.find(key)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else fallback


func _say(text: String) -> void:
	_lines.append(text)


static func _size(a: Army) -> int:
	return a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)


func _on_plan(turn: int, fid: String, _view: GameState, truth: GameState, orders: Array, policy) -> void:
	var f := truth.find_faction(fid)
	var land := truth.provinces.filter(func(p): return p.owner == fid).size()
	_say("-- t%d %s: gold %d, land %d, capital %s (%s) --" % [turn, fid, f.gold if f != null else 0, land,
		f.capital if f != null else "?", truth.find_province(f.capital).owner if f != null else "?"])
	var moves := {}
	var other := {}
	for o in orders:
		if o is MoveOrder:
			moves[String(o.army_id)] = String(o.to)
		else:
			var k := String(o.describe()).split(" ")[0]
			other[k] = int(other.get(k, 0)) + 1
	var rows := []
	for a in truth.armies:
		if a.owner != fid:
			continue
		var to := String(moves.get(a.id, ""))
		rows.append("%s@%s(%d%s)%s" % [a.id, a.location, _size(a), "+R" if a.ruler != null else "", "" if to.is_empty() else "->" + to])
	_say("  armies: %s" % ", ".join(rows))
	if not other.is_empty():
		_say("  other orders: %s" % other)
	if policy != null and policy.get("ai") != null:
		for n in policy.ai.last_plan_notes():
			_say("  note: %s" % n)


func _on_turn(turn: int, _turn_start: GameState, state: GameState, events: Array) -> void:
	for e in events:
		if QUIET_EVENTS.has(String(e.get("type", ""))):
			continue
		var text := TurnReportText.line(e, events, state)
		if not text.is_empty():
			_say("  [t%d %s] %s" % [turn, e.get("type", ""), text])
