extends SceneTree
## 12-30 (docs/cloud-run-1230-ledmarch.md): how lively the computer is with and without the led march. Plays three-way games as three_way.gd
## does (every system, the win by land) and prints one JSON line a game: battles between peoples ("rival") and against Free Holds ("free"),
## provinces held by all three at turn 10 and 20, the marches ordered, the share of units under a leader over the game (percent, a ruler
## standing with an unled army counts for that one), commanders hired, the turns a
## ruler marched at the head of an army without a commander ("ruler_led"), turns, whether it finished, refused orders and errors.
##   ASCENDANT_OFFICERS=1 ASCENDANT_LEDMARCH=1 godot --headless --path . -s tools/autoplay/led_trace.gd -- --from 0 --to 6 [--cap 40]
const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _t := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for g in range(int(ThreeWay._arg(args, "--from", "0")), int(ThreeWay._arg(args, "--to", "6"))):
		_t = {"rival": 0, "free": 0, "land10": 0, "land20": 0, "marches": 0, "units": 0, "led": 0, "hired": 0, "ruler_led": 0}
		var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true, "fog_probe": false,
			"map": ThreeWay.MAP, "land_win": true, "on_turn": _on_turn, "on_plan": _on_plan}
		var r := Simulator.play_game(1 + g, seats, ["ai", "ai", "ai"], int(ThreeWay._arg(args, "--cap", str(Simulator.TURN_CAP))), Callable(), options)
		_t.led = snappedf(100.0 * _t.led / maxi(1, _t.units), 0.1)
		print("ROW " + JSON.stringify({"seed": 1 + g, "winner": r.winner, "finished": r.finished, "turns": r.turns, "tally": _t, "refused": r.rejections,
			"refused_late": r.resolution_rejections, "errors": r.errors.size() + r.script_errors.size() + r.violations.size(), "first_error": (r.errors + r.script_errors + r.violations).slice(0, 2)}))
	quit(0)


func _on_plan(_turn: int, fid: String, view: GameState, _truth: GameState, orders: Array, _policy) -> void:
	var marches := orders.filter(func(o): return o is MoveOrder)
	_t.marches += marches.size()
	var ruler := RulerRules.ruler_army(view, fid)
	var rides: Array = marches.filter(func(o): return ruler != null and o.army_id == ruler.id)
	if not rides.is_empty():
		var board := RulerRules.state_after_orders(view, fid, orders)
		_t.ruler_led += int(marches.any(func(o):
			var a := board.find_army(o.army_id)
			return a != null and a.ruler == null and a.location == ruler.location and a.commander == null and not a.units.is_empty() and o.to == rides[0].to))


func _on_turn(turn: int, _start: GameState, state: GameState, events: Array) -> void:
	for e in events:
		var type := String(e.type)
		if type == "recruited":
			var f := state.find_faction(String(Array(e.factions).front()))
			_t.hired += int(OfficerRules.kinds(f).any(func(k): return String(e.text).contains(" recruited %s " % k.name)))
		elif type == "battle" or type == "border_battle":
			var sides: Array = Dictionary(e.numbers.get("log", {})).get("sides", []).map(func(s): return String(s.faction))
			_t["free" if sides.has(IndependentData.FACTION_ID) else "rival"] += 1
	for f in state.factions:
		var lord := OfficerRules.ruler_led(state, f.id)
		for a in state.armies:
			if a.owner == f.id and a.ruler == null:
				_t.units += a.units.size()
				_t.led += a.units.size() if a.commander != null or a == lord else 0
	if turn == 10 or turn == 20:
		_t["land%d" % turn] = state.provinces.filter(func(p): return state.find_faction(p.owner) != null).size()
