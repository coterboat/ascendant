extends SceneTree
## Ticket 14's diagnosis: replays three_way.gd games up to a capital fall and prints, for the turn before and the turn of the fall,
## who was where (the loser's armies, its garrison, every rival army within 6 moves of its capital, with sizes and distances), what
## the loser's computer ordered and wrote in its notes, and what the Danger forecast said about its capital.
##   godot --headless --path . -s tools/autoplay/fall_diag.gd -- --case SEED:LOSER:TURN [--case ...]
## (LOSER: kingdom, beasts or candlewake; the seat order is three_way.gd's for that seed.)

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _loser := ""
var _turn := 0
var _seats := []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--case" and i + 1 < args.size():
			var parts := args[i + 1].split(":")
			_case(int(parts[0]), parts[1], int(parts[2]))
	quit(0)


func _case(game_seed: int, loser: String, turn: int) -> void:
	_loser = loser
	_turn = turn
	var g := game_seed - 1
	_seats = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
	print("\n==== seed %d: %s's capital, turn %d; seats %s ====" % [game_seed, loser, turn, _seats])
	var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
		"map": ThreeWay.MAP, "fog_probe": false, "on_plan": _on_plan}
	var r := Simulator.play_game(game_seed, _seats, ["ai", "ai", "ai"], turn, Callable(), options)
	for c in r.get("capital_falls", []):
		print("  FALL %s" % [c])


func _size(a: Army) -> int:
	return a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)


func _on_plan(turn: int, fid: String, view: GameState, truth: GameState, orders: Array, policy) -> void:
	if turn < _turn - 2 or turn > _turn:
		return
	var f := truth.find_faction(_loser)
	if f == null:
		return
	var cap := f.capital
	var dist := FogRules.distances(truth, cap, 12)
	if fid != _loser:
		if turn == _turn:
			var notes: Array = policy.ai.last_plan_notes()
			var mv := []
			var fighters := 0
			for o in orders:
				if o.get("army_id") != null and o.get("to") != null and String(o.to) == cap:
					mv.append(o.army_id)
					var a := truth.find_army(String(o.army_id))
					fighters += _size(a) if a != null else 0
			print("  [t%d %s, the taker side] %d fighters ordered into %s: %s" % [turn, fid, fighters, cap, mv])
			for n in notes:
				if String(n).contains(truth.find_province(cap).name):
					print("      note: %s" % n)
		return
	print("  -- t%d, %s plans (capital %s, owner %s) --" % [turn, fid, cap, truth.find_province(cap).owner])
	var moves := {}
	for o in orders:
		if o.get("army_id") != null and o.get("to") != null:
			moves[String(o.army_id)] = String(o.to)
	var rows := []
	for a in truth.armies:
		var d := int(dist.get(a.location, 99))
		if a.owner == _loser:
			var to := String(moves.get(a.id, a.location))
			rows.append([d, "  ours  %s at %s (d%d) %d fighters%s -> %s (d%d)" % [a.id, a.location, d, _size(a), " +ruler" if a.ruler != null else "",
				to, int(dist.get(to, 99))]])
		elif d <= 6 and not IndependentData.is_independent(a.owner):
			var seen := view.armies.any(func(b): return b.owner == a.owner and b.location == a.location)
			rows.append([d, "  rival %s at %s (d%d) %d fighters %s" % [a.id, a.location, d, _size(a), "seen" if seen else "UNSEEN"]])
	rows.sort_custom(func(x, y): return x[0] < y[0])
	for r in rows:
		print(r[1])
	for n in policy.ai.last_plan_notes():
		print("    note: %s" % n)
	for dg in Forecast.dangers(view, fid, cap):
		print("    danger: %s" % dg.get("text", ""))
