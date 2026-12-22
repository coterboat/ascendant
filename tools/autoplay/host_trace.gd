extends SceneTree
## Where the Candlewake's host comes from, turn by turn, and where the dead lie (12-22, docs/cloud-run-1222-harvest.md). Plays the
## bench's own games (three_way.gd's games of three on Noonfork, or a two-seat cell of pairs.gd) and writes one JSON line a game: for
## every turn, the regulars its Wick faction recruited, harvested and saw rise, its gold and land; and for every battle, who fought,
## who won, whether its ruler stood in it, and how many regulars fell on each side. The game is the one the bench plays on that
## seed: only the simulator's hooks are read.
##   godot --headless --path . -s tools/autoplay/host_trace.gd -- --three-way --games 60 --seed 1 [--from K --to M] --jsonl OUT.jsonl
##   godot --headless --path . -s tools/autoplay/host_trace.gd -- --seats kingdom,candlewake --games 30 --seed 1 --jsonl OUT.jsonl
## --build ID forces the Candlewake seat's build (a preset id), so one build can be read against another on the same seeds.
## Read back by tools/autoplay/host_trace.py.

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")
const WAKE := "candlewake"

var _turns := []
var _battles := []
var _recruited := 0
var _others := {}  # faction id -> {"recruits", "with_ruler" (Warband Muster), "income", "court" (Royal Court), "mended" (hp)}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(ThreeWay._arg(args, "--games", "60"))
	var first := int(ThreeWay._arg(args, "--seed", "1"))
	var from := int(ThreeWay._arg(args, "--from", "0"))
	var to := int(ThreeWay._arg(args, "--to", str(games)))
	var path := ThreeWay._arg(args, "--jsonl", "")
	var three := args.has("--three-way")
	var f: FileAccess = null
	if not path.is_empty():
		f = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
		f.seek_end()
	for g in range(from, mini(to, games)):
		_turns = []
		_battles = []
		_others = {}
		var seats: Array = Array(ThreeWay._arg(args, "--seats", "kingdom,candlewake").split(","))
		var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
			"fog_probe": false, "on_turn": _on_turn, "on_plan": _on_plan}
		if three:
			seats = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
			options["map"] = ThreeWay.MAP
			options["land_win"] = OS.get_environment("ASCENDANT_LAND") == "1"  # as three_way.gd
		var build := ThreeWay._arg(args, "--build", "")
		if not build.is_empty():
			options["builds"] = seats.map(func(fid): return build if fid == WAKE else "")
		var r := Simulator.play_game(first + g, seats, seats.map(func(_s): return "ai"), Simulator.TURN_CAP, Callable(), options)
		var row := {"seed": first + g, "seats": seats, "winner": r.winner, "draw": r.draw, "finished": r.finished, "length": r.turns,
			"build": str(r.builds.get(WAKE, "")), "start": int(Dictionary(r.wick.get(WAKE, {})).get("start_regulars", 0)),
			"turns": _turns, "battles": _battles, "others": _others,
			"falls": r.get("fallen_order", []), "branch": str(Dictionary(r.paths.get(WAKE, {})).get("branch", "")),
			"ruler_deaths": Array(r.ruler_log.deaths).filter(func(d): return d.faction == WAKE).map(func(d): return int(d.turn))}
		var line := JSON.stringify(row)
		if f != null:
			f.store_line(line)
			f.flush()
		else:
			print(line)
	quit(0)


## Regular recruits our Wick faction ordered this turn (the simulator's W3 counting: no commander, engine or mage).
func _on_plan(_turn: int, fid: String, view: GameState, _truth: GameState, orders: Array, _policy) -> void:
	if fid != WAKE:
		return
	_recruited = 0
	var me := view.find_faction(fid)
	for o in orders:
		if o is RecruitOrder and me.unit_types.any(func(ut): return ut.id == o.unit_type_id and _regular(ut)):
			_recruited += 1


static func _regular(ut: UnitType) -> bool:
	return not ut.summoned and not ut.is_commander and ut.trait_id != AutoBattleResolver.MAGE


## {faction id: regulars} standing in `ids`' armies in `state`.
static func _count(state: GameState, ids: Array) -> Dictionary:
	var out := {}
	for a in state.armies:
		if ids.has(a.id):
			out[a.owner] = int(out.get(a.owner, 0)) + a.units.filter(func(u): return _regular(u.type)).size()
	return out


func _on_turn(turn: int, start: GameState, state: GameState, events: Array) -> void:
	var harvested := 0
	var risen := 0
	for e in events:
		_signature(e)
		match String(e.type):
			"harvest", "risen":
				if Array(e.factions).has(WAKE):
					if String(e.type) == "harvest":
						harvested += int(e.numbers.count)
					else:
						risen += int(e.numbers.count)
			"battle", "border_battle":
				var fell := {}
				for sr in Dictionary(e.numbers.get("report", {})).get("sides", []):
					# a loser's fighters all go with their armies; a winner loses those that fell
					fell[String(sr.faction)] = int(sr.fighters_start) if String(sr.faction) != String(e.numbers.winner) else int(sr.fighters_lost)
				var led := false
				for aid in e.armies:
					var a := start.find_army(String(aid))
					if a != null and a.owner == WAKE and a.ruler != null:
						led = true
				_battles.append({"turn": turn, "kind": String(e.type), "at": String(e.provinces[0]), "sides": e.factions,
					"winner": String(e.numbers.winner), "fell": fell, "led": led,
					"owner": state.find_province(String(e.provinces[0])).owner})
	var me := state.find_faction(WAKE)
	var land := 0
	for p in state.provinces:
		land += 1 if p.owner == WAKE else 0
	_turns.append({"recruited": _recruited, "harvested": harvested, "risen": risen, "gold": me.gold, "land": land,
		"income": int(TurnResolver.income_of(state, WAKE).total), "armies": state.armies.filter(func(a): return a.owner == WAKE and a.ruler == null).size(),
		"ruler": _ruler_place(state, me), "home": _count(state, state.armies.filter(func(a): return a.location == me.capital).map(func(a): return a.id)).get(WAKE, 0),
		"spent": _spent(events), "mix": _mix(state),
		"host": int(_count(state, state.armies.map(func(a): return a.id)).get(WAKE, 0)),
		"rivals": state.factions.filter(func(f): return f.id != WAKE).map(func(f): return int(_count(state, state.armies.map(func(a): return a.id)).get(f.id, 0)))})
	_recruited = 0


## How much each faction leans on its ruler's ability: the yardstick for "integral" (the diagnosis page).
func _signature(e: Dictionary) -> void:
	if Array(e.get("factions", [])).is_empty():
		return
	var fid := String(e.factions[0])
	if not _others.has(fid):
		_others[fid] = {"recruits": 0, "with_ruler": 0, "income": 0, "court": 0, "mended": 0}
	var o: Dictionary = _others[fid]
	match String(e.type):
		"recruited":
			o.recruits += 1
			o.with_ruler += 1 if String(e.cause) == "with_ruler" else 0
		"income":
			o.income += int(e.numbers.get("income", 0))
			o.court += int(Dictionary(e.numbers.get("modifiers", {})).get("royal_court", 0))
		"mending":
			o.mended += int(e.numbers.get("total", 0))


## Where the Candlewake's ruler stands: "home" (the capital), "army" (with a regular army away from it), "alone", or "dead".
static func _ruler_place(state: GameState, me: Faction) -> String:
	var a := RulerRules.ruler_army(state, me.id)
	if a == null:
		return "dead"
	if a.location == me.capital:
		return "home"
	return "army" if state.armies.any(func(b): return b.owner == me.id and b != a and b.location == a.location) else "alone"


static func _spent(events: Array) -> int:
	return events.filter(func(e): return String(e.type) == "recruited" and Array(e.factions).has(WAKE)).reduce(func(n, e): return n + int(e.numbers.cost), 0)


## {unit id: how many} in the Candlewake's armies.
static func _mix(state: GameState) -> Dictionary:
	var out := {}
	for a in state.armies:
		if a.owner == WAKE:
			for u in a.units:
				out[u.type.id] = int(out.get(u.type.id, 0)) + 1
	return out
