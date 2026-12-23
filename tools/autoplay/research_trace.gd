extends SceneTree
## What research a game buys (docs/design-notes/tech-trees-1222.md, docs/cloud-run-1222-techtree.md): plays three_way.gd's games as the
## game ships (Noonfork, every system on, the land win, the computer at Normal) and writes one JSON line a game: who won, and per
## faction every node it researched with the turn it landed ("nodes"), the research it gained in all ("gained"), what its
## researched nodes cost ("spent"), what everything it could ever research costs ("tree"), its research a turn by turn ("rate"),
## its land by turn ("land") and the battles it fought against rivals and the Free Holds.
## tools/autoplay/research_report.py turns the lines into the tables of the log.
##   godot --headless --path . -s tools/autoplay/research_trace.gd -- --games 60 --seed 1 [--from K --to M] --jsonl OUT.jsonl
##     [--pace ID]      the pace preset the games play (PaceData); default ASCENDANT_PACE, else standard
##     [--deep]         the games play "Research: Deep" (GameState.deep_research), or ASCENDANT_RESEARCH=deep
##     [--only F,G]     with --deep: only these factions play the deep tree (the rest play today's), for a faction at a time

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _factions := []
var _per := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(ThreeWay._arg(args, "--seed", "1"))
	var pace := ThreeWay._arg(args, "--pace", OS.get_environment("ASCENDANT_PACE"))
	if pace.is_empty():
		pace = PaceData.STANDARD
	var deep := args.has("--deep") or OS.get_environment("ASCENDANT_RESEARCH") == "deep"
	var only := ThreeWay._arg(args, "--only", "")
	if not only.is_empty():
		DeepResearch.only_factions = Array(only.split(","))
	var out := FileAccess.open(ThreeWay._arg(args, "--jsonl", "user://research.jsonl"), FileAccess.WRITE)
	for g in range(int(ThreeWay._arg(args, "--from", "0")), mini(int(ThreeWay._arg(args, "--to", "60")), int(ThreeWay._arg(args, "--games", "60")))):
		var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
			"map": ThreeWay.MAP, "fog_probe": false, "land_win": true, "on_turn": _on_turn, "pace": pace}
		if deep:
			options["deep_research"] = true
		_factions = seats
		_per = {}
		for fid in seats:
			_per[fid] = {"rate": [], "land": [], "rival": 0, "hold": 0, "gained": 0, "nodes": [], "spent": 0, "tree": 0, "path": ""}
		var t0 := Time.get_ticks_msec()
		var r := Simulator.play_game(first + g, seats, ["ai", "ai", "ai"], Simulator.TURN_CAP, Callable(), options)
		out.store_line(JSON.stringify({"seed": first + g, "seats": seats, "pace": pace, "deep": deep, "winner": r.winner, "draw": r.draw,
			"finished": r.finished, "turns": r.turns, "by_land": r.get("by_land", false),
			"violations": r.violations.size(), "errors": r.errors.size() + r.script_errors.size(),
			"first_problem": (r.violations + r.errors + r.script_errors).slice(0, 1),
			"builds": r.builds, "ms": Time.get_ticks_msec() - t0, "factions": _per}))
		out.flush()
	quit(0)


func _on_turn(_turn: int, _start: GameState, state: GameState, events: Array) -> void:
	for fid in _factions:
		var f := state.find_faction(fid)
		var row: Dictionary = _per[fid]
		var rate := int(AscensionRules.research_rate(state, fid).rate)
		var land := 0
		for p in state.provinces:
			land += int(p.owner == fid)
		row.rate.append(rate)
		row.land.append(land)
		if land > 0:
			row.gained += rate
		row.nodes = f.researched.map(func(e): return [String(e.node), int(e.get("turn", 0))])
		row["deep"] = DeepResearch.is_deep(state, fid)
		row["renown"] = f.renown
		row["quiet"] = int(row.get("quiet", 0)) + int(not events.any(func(e): return String(e.get("type", "")).contains("battle") and Array(e.get("factions", [])).has(fid)))
		row["own_nodes"] = f.researched.filter(func(e): return not DeepResearch.is_deep(state, fid) or DeepResearch.is_node(String(e.node))).size()
		var spent := 0
		for e in f.researched:
			spent += _cost_paid(state, fid, e)
		row.spent = spent
		row.tree = _tree_total(state, fid)
		row.path = _identity(state, fid)
	for e in events:
		var type := String(e.get("type", ""))
		if type != "battle" and type != "border_battle":
			continue
		var hold: bool = Array(e.factions).has(IndependentData.FACTION_ID)
		for fid in e.factions:
			if _per.has(String(fid)):
				_per[String(fid)]["hold" if hold else "rival"] += 1


## What the faction paid for a researched entry, at list price (Breadth is not recorded with the entry). A node of today's tree
## that came with a deep node cost nothing.
static func _cost_paid(state: GameState, fid: String, entry: Dictionary) -> int:
	if DeepResearch.is_deep(state, fid) and not DeepResearch.is_node(String(entry.node)):
		return 0
	if DeepResearch.paid_by_deeds(state, fid, String(entry.node)):
		return 0  # two tracks: an Oath-track step is paid in the deed currency, not research
	return AscensionRules.node_cost(String(entry.node), state.pace)


## Everything the faction could ever research in this game, at list price: its deep tree where it researches one, else
## PaceData.tree_total.
static func _tree_total(state: GameState, fid: String) -> int:
	return DeepResearch.tree_total(state, fid) if DeepResearch.is_deep(state, fid) else PaceData.tree_total(state.pace)


## The identity path the faction is on: its sworn road on a deep tree, else the side of today's fork ("" before its Oath).
static func _identity(state: GameState, fid: String) -> String:
	return DeepResearch.sworn_road(state, fid) if DeepResearch.is_deep(state, fid) else AscensionRules.branch(state, fid)
