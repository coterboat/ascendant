extends SceneTree
## The pace of a game, measured (docs/cloud-run-1222-pace.md): plays three_way.gd's games as the game ships (Noonfork, every system on,
## the land win, the computer at Normal) and writes one JSON line a game: who won and how, and per turn and faction its land, income,
## gold, its income by part ("inc"), the recruit price of its army ("army"), its research a turn ("rate"), and how many path nodes ("path"), Oaths ("oath"),
## transformations ("trans") and arcana nodes ("arcana") it has researched, with the turn's battles against rivals and the Free Holds.
## tools/autoplay/pace_report.py turns the lines into the tables of the log.
##   godot --headless --path . -s tools/autoplay/pace_trace.gd -- --games 60 --seed 1 [--from K --to M] --jsonl OUT.jsonl
##     [--strong FACTION]   that faction's seat plays "ai_aggressive" (the stand-in for a competent person), the others "ai"
##     [--pace ID]          the pace preset the games play (PaceData); default ASCENDANT_PACE, else the game's default
##     [--map ID]           the games of three on another map for three (MapRegistry id; default ASCENDANT_MAP3, else Noonfork)
##     [--duel A,B]         a game of two on the Twin Isle between those factions instead (seats swap on odd games)

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _rows := []
var _factions := []
var _rites := []  # 12-23: every Ascension of the game: {"turn", "faction", "event", "by", "why", "left", "land", "lead"} (began, march, broken, done)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(ThreeWay._arg(args, "--seed", "1"))
	var strong := ThreeWay._arg(args, "--strong", "")
	var pace := ThreeWay._arg(args, "--pace", OS.get_environment("ASCENDANT_PACE"))
	var duel := ThreeWay._arg(args, "--duel", "")
	var map_id := ThreeWay._arg(args, "--map", OS.get_environment("ASCENDANT_MAP3"))
	var out := FileAccess.open(ThreeWay._arg(args, "--jsonl", "user://pace.jsonl"), FileAccess.WRITE)
	for g in range(int(ThreeWay._arg(args, "--from", "0")), mini(int(ThreeWay._arg(args, "--to", "60")), int(ThreeWay._arg(args, "--games", "60")))):
		_rows = []
		_rites = []
		var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
			"map": map_id if not map_id.is_empty() else ThreeWay.MAP,
			"fog_probe": false, "land_win": true, "on_turn": _on_turn}
		if map_id in ["wilds3", "wilds3m", "wilds3l"]:  # 12-23: another generated land each game
			options.map = MapGen.id_for(3, 1000 + first + g, map_id.trim_prefix("wilds3"))
		if not duel.is_empty():
			seats = Array(duel.split(","))
			if g % 2 == 1:
				seats.reverse()
			options.erase("map")
			options.land_win = false
		if not pace.is_empty():
			options["pace"] = pace
		_factions = seats
		var policies := seats.map(func(fid): return "ai_aggressive" if fid == strong else "ai")
		var t0 := Time.get_ticks_msec()
		var r := Simulator.play_game(first + g, seats, policies, Simulator.TURN_CAP, Callable(), options)
		out.store_line(JSON.stringify({"seed": first + g, "land_id": String(options.get("map", "")), "map": "isle" if not duel.is_empty() else (map_id if not map_id.is_empty() else ThreeWay.MAP), "seats": seats, "strong": strong, "pace": pace, "winner": r.winner, "draw": r.draw,
			"finished": r.finished, "turns": r.turns, "by_land": r.get("by_land", false),
			"by_rite": r.get("by_rite", false), "rites": _rites, "fallen": r.get("fallen_order", []).map(func(o): return {"faction": o.faction, "turn": o.turn, "by": o.by}),
			"violations": r.violations.size(), "errors": r.errors.size() + r.script_errors.size(),
			"first_problem": (r.violations + r.errors + r.script_errors).slice(0, 1),
			"conditions": _conditions(r.get("final_state", {})),  # for the balance ledger: the game's own flags
			"prizes": r.get("prizes", []), "mended": r.get("mended", []),  # the neutrals lane's prize timing, where the tree has it
			"path_total": RulesCodex.pace_numbers(pace).path_total, "tree_total": PaceData.tree_total(pace),
			"rejections": r.get("rejections", {}), "resolution_rejections": r.get("resolution_rejections", {}),
			"builds": r.builds, "ms": Time.get_ticks_msec() - t0, "rows": _rows}))
		out.flush()
	quit(0)


## The conditions a game was played under, read from the game itself (its saved state): every flag and named mode a game
## carries at its top level ("pace", "land_win", "officers", "neutrals", "defense", "upkeep"...). A game saves a flag only when it
## is set, so one that is absent here was off. Whatever a lane adds to GameState.to_dict as a bool or a word shows up by itself.
const NOT_CONDITIONS := ["winner", "view_of", "is_view", "draw", "seed_value"]


static func _conditions(final_state: Dictionary) -> Dictionary:
	var out := {}
	for key in final_state:
		var v = final_state[key]
		if (v is bool or v is String) and not NOT_CONDITIONS.has(String(key)):
			out[String(key)] = v
	return out


func _on_turn(_turn: int, _start: GameState, state: GameState, events: Array) -> void:
	var row := {}
	for fid in _factions:
		var f := state.find_faction(fid)
		var army := 0
		var n := 0
		for a in state.armies:
			if a.owner == fid:
				for u in a.units:
					army += u.type.cost
					n += 1
		var land := 0
		for p in state.provinces:
			land += int(p.owner == fid)
		var path := 0
		var oath := 0
		var trans := 0
		var arcana := 0
		for e in f.researched:
			var nid := String(e.node)
			if AscensionRules.is_arcana(nid):
				arcana += 1
			else:
				path += 1
				oath += int(AscensionRules.is_oath(nid))
				trans += int(AscensionRules.node_kind(nid) == PathData.TRANSFORMATION)
		# 12-23: the income by part ("inc"): the capital's base and the other provinces' base, then every modifier the income phase
		# pays under its own key (heavy_tithes, royal_court, forge_tithe, a path node's id, "wake", "cut_off", ...), and "besieged"
		# (base income taken from forts this seat cuts off). The parts add up to "income".
		var earned := TurnResolver.income_of(state, fid)
		var cap := state.find_province(f.capital)
		var cap_base := cap.income if cap != null and cap.owner == fid else 0
		var inc := {"capital": cap_base, "provinces": int(earned.base) - cap_base}
		for key in earned.modifiers:
			var part := "besieged" if String(key).begins_with(TurnResolver.BESIEGED_PREFIX) else String(key)
			inc[part] = int(inc.get(part, 0)) + int(earned.modifiers[key])
		row[fid] = {"land": land, "army": army, "n": n, "income": int(earned.total), "inc": inc, "gold": f.gold,
			"rate": int(AscensionRules.research_rate(state, fid).rate), "pool": f.research_points, "path": path, "oath": oath,
			"trans": trans, "arcana": arcana, "all": int(AscensionRules.all_complete(state, fid)), "rival": 0, "hold": 0, "recruited": 0}
	for e in events:
		var type := String(e.get("type", ""))
		if type == "battle":  # a rival's battle for the place an Ascension runs at
			var n: Dictionary = e.numbers
			for fid in RiteRules.running(_start):
				var rivals: Array = Array(e.factions).filter(func(k): return String(k) != fid and not IndependentData.is_independent(String(k)))
				if Array(e.provinces).has(RiteRules.running(_start)[fid].province) and Array(e.factions).has(fid) and not rivals.is_empty():
					_rites.append({"turn": state.current_turn, "faction": fid, "event": "assault", "by": ",".join(rivals), "why": "", "size": 0,
						"left": RiteRules.turns_left(_start, fid), "held": String(n.get("winner", "")) == fid, "land": 0, "lead": 0})
		if type in [RiteRules.BEGAN, RiteRules.MARCH, RiteRules.BROKEN, RiteRules.DONE]:
			var lands := _factions.map(func(k): return LandWin.land(state, String(k)))
			_rites.append({"turn": state.current_turn, "faction": String(e.factions[0]), "event": type.trim_prefix("rite_"), "by": String(e.numbers.get("by", "")),
				"why": String(e.numbers.get("why", "")), "left": int(e.numbers.get("left", 0)), "size": int(e.numbers.get("fighters", 0)),
				"held": bool(e.numbers.get("held", false)), "land": LandWin.land(state, String(e.factions[0])), "lead": lands.max()})
		if type == "recruited" and row.has(String(e.factions[0])):
			row[String(e.factions[0])].recruited += int(e.get("numbers", {}).get("count", 1))
		if type != "battle" and type != "border_battle":
			continue
		var hold: bool = Array(e.factions).has(IndependentData.FACTION_ID)
		for fid in e.factions:
			if row.has(String(fid)):
				row[String(fid)]["hold" if hold else "rival"] += 1
	_rows.append(row)
