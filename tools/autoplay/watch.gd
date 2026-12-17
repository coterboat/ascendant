extends SceneTree
## Watches one computer-against-computer game and writes it down turn by turn, the way a person looking over every seat's
## shoulder would see it: the board at the start of each turn (each faction's land, gold, capital garrison and walls, and every
## army with its size and its distance from its own capital and from the nearest rival capital), what each computer seat ordered
## and wrote in its notes, and what the turn's report said happened. For reading a game back and listing the decisions a person
## would never make (docs/cloud-run-1217-ai.md, "the habit hunt"). It only reads the game through the simulator's hooks.
##   godot --headless --path . -s tools/autoplay/watch.gd -- --three-way --seed 7 [--turn-cap 60] [--out FILE] [--full]
##   godot --headless --path . -s tools/autoplay/watch.gd -- --pair kingdom,candlewake --seed 7 [--out FILE]
## --three-way plays three_way.gd's game for that seed (Noonfork, its seat rotation); --pair plays pairs.gd's cell (seat 1 first).

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")
const PairMatrix := preload("res://tools/autoplay/pair_matrix.gd")

const LINE := 230  # a report line's length in the short form (--full writes every line whole)
const NOTE := 330

var _full := false
var _lines: PackedStringArray = []
var _seats := []
var _shown := -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_full = args.has("--full")
	var game_seed := int(ThreeWay._arg(args, "--seed", "1"))
	var cap := int(ThreeWay._arg(args, "--turn-cap", str(Simulator.TURN_CAP)))
	var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
		"fog_probe": false, "on_plan": _on_plan, "on_turn": _on_turn}
	if args.has("--three-way"):
		_seats = ThreeWay.ORDERS[(game_seed - 1) % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		options["map"] = ThreeWay.MAP
	else:
		_seats = Array(ThreeWay._arg(args, "--pair", "kingdom,beasts").split(","))
	var policies := _seats.map(func(_s): return "ai")
	_say("# Game: seed %d, seats %s" % [game_seed, ", ".join(_seats)])
	var r := Simulator.play_game(game_seed, _seats, policies, cap, Callable(), options)
	_say("\n# Result: %s after %d turns (finished %s, draw %s). Out, in order: %s" % [
		r.winner if not String(r.winner).is_empty() else "no winner", r.turns, r.finished, r.draw, r.get("fallen_order", [])])
	var out := ThreeWay._arg(args, "--out", "")
	if out.is_empty():
		print("\n".join(_lines))
	else:
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string("\n".join(_lines) + "\n")
		f.close()
	quit(0)


func _say(text: String) -> void:
	_lines.append(text)


static func _size(a: Army) -> int:
	return a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)


func _board(turn: int, truth: GameState) -> void:
	_say("\n## Turn %d" % turn)
	var caps := {}
	for fid in _seats:
		var f := truth.find_faction(fid)
		if f != null and not EliminationRules.is_out(truth, fid):
			caps[fid] = f.capital
	for fid in _seats:
		var f := truth.find_faction(fid)
		if f == null or not caps.has(fid):
			_say("- %s: out" % fid)
			continue
		var land := truth.provinces.filter(func(p): return p.owner == fid)
		var cap := truth.find_province(f.capital)
		var income := 0
		for p in land:
			income += p.income
		var home := FogRules.distances(truth, f.capital, 12)
		var fighters := 0
		var rows := []
		for a in truth.armies:
			if a.owner != fid:
				continue
			fighters += _size(a)
			var best := 99
			var at := ""
			for other in caps:
				if other == fid:
					continue
				var d := int(FogRules.distances(truth, String(caps[other]), 12).get(a.location, 99))
				if d < best:
					best = d
					at = other
			var here := truth.find_province(a.location)
			var foes := truth.armies.filter(func(b): return b.location == a.location and b.owner != fid)
			rows.append("%s %d at %s (home %d, %s capital %d)%s%s%s" % [a.id, _size(a), here.name, int(home.get(a.location, 99)), at, best,
				" +ruler" if a.ruler != null else "", " engines %d" % a.engines if a.engines > 0 else "",
				" [with enemy: %s]" % ", ".join(foes.map(func(b): return "%s %d" % [b.id, _size(b)])) if not foes.is_empty() else ""])
		_say("- %s: %d provinces (income about %d), gold %d, %d fighters; capital %s owner %s walls %d (level %d)" % [fid, land.size(),
			income, f.gold, fighters, cap.name, cap.owner, cap.walls, cap.fort_level])
		for row in rows:
			_say("    - %s" % row)


func _on_plan(turn: int, fid: String, _view: GameState, truth: GameState, orders: Array, policy) -> void:
	if turn != _shown:
		_shown = turn
		_board(turn, truth)
	_say("### %s orders (turn %d)" % [fid, turn])
	var recruits := {}
	for o in orders:
		if o is RecruitOrder:
			var key := "%s at %s" % [o.unit_type_id, o.at]
			recruits[key] = int(recruits.get(key, 0)) + 1
		elif o is MoveOrder:
			var a := truth.find_army(o.army_id)
			var to := truth.find_province(o.to)
			_say("  - move %s (%d) %s -> %s%s" % [o.army_id, _size(a) if a != null else 0,
				truth.find_province(a.location).name if a != null else "?", to.name if to != null else o.to,
				" via %s" % o.via if not String(o.via).is_empty() else ""])
		elif o.has_method("describe"):
			_say("  - %s" % o.describe())
	for key in recruits:
		_say("  - recruit %d x %s" % [recruits[key], key])
	if policy != null and policy.get("ai") != null:
		for n in policy.ai.last_plan_notes():
			if not _full and (turn > 1 and String(n).contains(" plays ")) or String(n).begins_with("Choosing our next research"):
				continue
			_say("  note: %s" % (String(n) if _full else String(n).left(NOTE)))


func _on_turn(turn: int, before: GameState, state: GameState, events: Array) -> void:
	_say("### What happened (turn %d)" % turn)
	for row in TurnReportText.rows(events, state, "", before):
		var e: Dictionary = row.event
		var type := String(e.get("type", ""))
		if type == "moved" or type == "recruited" or type == "income":
			continue  # the orders above already say it
		var text := String(row.text).replace("\n", " ")
		if not _full and (text.contains(" research") or text.contains(" healed ") or text.contains("Mending Light")):
			continue  # upkeep lines: nothing a seat decided this turn
		_say("  * %s" % (text if _full else text.left(LINE)))
