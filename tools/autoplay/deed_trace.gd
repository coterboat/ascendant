extends SceneTree
## The deeds a game holds (docs/design-notes/tech-trees-1222.md "Two tracks?"): plays three_way.gd's games as the game ships
## (Noonfork, every system on, the land win, the computer at Normal, today's research) and writes one JSON line a game with,
## for each faction and turn, the raw counts the proposed deed currencies are made of. tools/autoplay/deed_report.py prices them
## (Fealty, Glory, Remembrance) and says on which turn each faction would reach its Oath, Becoming and Height.
##   godot --headless --path . -s tools/autoplay/deed_trace.gd -- --games 120 --seed 1 [--from K --to M] --jsonl OUT.jsonl [--pace ID]
## Per faction and turn: "land", "cap" (holds its capital), "took" (provinces its armies captured), "tempo" (of those, taken
## within two turns of its last capture), "held3" (captures it still holds three turns on), "pal" and "keep" (forts it finished),
## "home" (battles won on land it owned when the turn began), "rival" and "hold" (battles won against a rival, against a Free
## Hold), "sack" (a rival's fort taken), "fought" (it fought any battle), "wl" and "dw" (its provinces on the Wake-Line, in Deep
## Wake), "hot" (battles won by an army at its flame's cap) and "risen" (the dead raised).

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _factions := []
var _per := {}
var _taken := {}  # faction -> {province: turn captured}
var _last_take := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(ThreeWay._arg(args, "--seed", "1"))
	var pace := ThreeWay._arg(args, "--pace", OS.get_environment("ASCENDANT_PACE"))
	if pace.is_empty():
		pace = PaceData.STANDARD
	var out := FileAccess.open(ThreeWay._arg(args, "--jsonl", "user://deeds.jsonl"), FileAccess.WRITE)
	for g in range(int(ThreeWay._arg(args, "--from", "0")), mini(int(ThreeWay._arg(args, "--to", "60")), int(ThreeWay._arg(args, "--games", "60")))):
		var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
			"map": ThreeWay.MAP, "fog_probe": false, "land_win": true, "on_turn": _on_turn, "pace": pace}
		_factions = seats
		_per = {}
		_taken = {}
		_last_take = {}
		for fid in seats:
			_per[fid] = []
			_taken[fid] = {}
			_last_take[fid] = -99
		var r := Simulator.play_game(first + g, seats, ["ai", "ai", "ai"], Simulator.TURN_CAP, Callable(), options)
		out.store_line(JSON.stringify({"seed": first + g, "seats": seats, "pace": pace, "winner": r.winner, "turns": r.turns,
			"finished": r.finished, "violations": r.violations.size(), "factions": _per}))
		out.flush()
	quit(0)


func _on_turn(turn: int, start: GameState, state: GameState, events: Array) -> void:
	for fid in _factions:
		var row := {"land": 0, "cap": 0, "took": 0, "tempo": 0, "held3": 0, "pal": 0, "keep": 0, "home": 0, "rival": 0, "hold": 0,
			"sack": 0, "fought": 0, "wl": 0, "dw": 0, "hot": 0, "risen": 0, "oath": 0, "trans": 0}
		var f := state.find_faction(fid)
		for p in state.provinces:
			if p.owner != fid:
				continue
			row.land += 1
			if p.id == f.capital:
				row.cap = 1
			if MarkRules.has_marks(fid):
				var mark: Dictionary = Dictionary(state.marks.get(p.id, {})).get("mark", {})
				if String(mark.get("faction", "")) == fid:
					var stage := MarkRules.stage_now(state, p.id)
					row.wl += int(stage == 2)
					row.dw += int(stage >= 3)
		for e in f.researched:
			row.oath += int(AscensionRules.is_oath(String(e.node)))
			row.trans += int(AscensionRules.node_kind(String(e.node)) == PathData.TRANSFORMATION)
		var cap := WickRules.cap(start, fid) if WickRules.has_wick(fid) else -1
		for e in events:
			var type := String(e.get("type", ""))
			var fids: Array = e.get("factions", [])
			var n: Dictionary = e.get("numbers", {})
			if type == "battle" or type == "border_battle":
				if not fids.has(fid):
					continue
				row.fought = 1
				if String(n.get("winner", "")) != fid or e.get("armies", []).any(func(aid): return DefenseData.is_levy(String(aid))):
					continue
				if fids.has(IndependentData.FACTION_ID):
					row.hold += 1
				else:
					row.rival += 1
				var where := start.find_province(String(e.get("provinces", [""])[0]))
				if where != null and where.owner == fid:
					row.home += 1
				if cap > 0:
					for aid in e.get("armies", []):
						var a := start.find_army(String(aid))
						if a != null and a.owner == fid and a.flame >= cap:
							row.hot += 1
							break
			elif type == "captured" and not fids.is_empty() and String(fids[0]) == fid:
				row.took += 1
				if turn - int(_last_take[fid]) <= 2 and turn != int(_last_take[fid]):
					row.tempo += 1
				_taken[fid][String(e.provinces[0])] = turn
				if fids.size() > 1 and int(n.get("fort_level", 0)) > 0 and not IndependentData.is_independent(String(fids[1])):
					row.sack += 1
			elif type == "fort_built" and not fids.is_empty() and String(fids[0]) == fid:
				if int(n.get("level", 0)) >= 2:
					row.keep += 1
				else:
					row.pal += 1
			elif (type == "risen" or type == "harvest") and not fids.is_empty() and String(fids[0]) == fid:
				row.risen += int(n.get("count", 1))
		if int(row.took) > 0:
			_last_take[fid] = turn
		for pid in _taken[fid].keys():
			var p := state.find_province(String(pid))
			if p == null or p.owner != fid:
				_taken[fid].erase(pid)
			elif turn - int(_taken[fid][pid]) >= 3:
				row.held3 += 1
				_taken[fid].erase(pid)
		_per[fid].append(row)
