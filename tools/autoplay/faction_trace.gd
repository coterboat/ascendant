extends SceneTree
## Where a faction falls behind in games of three (docs/cloud-run-1222-landwin.md, the Clans): plays three_way.gd's games as the game
## ships (with the land win) and writes one JSON line a game: each seat's build, and per turn and faction its land, income, the recruit
## price of every regular unit it fields ("army"), its fighters, and what the turn cost it: the fighters lost to the Free Holds
## and to rivals, rulers lost, provinces taken and lost.
##   godot --headless --path . -s tools/autoplay/faction_trace.gd -- --games 60 --seed 1 [--from K --to M] --jsonl OUT.jsonl

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _rows := []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(ThreeWay._arg(args, "--seed", "1"))
	var out := FileAccess.open(ThreeWay._arg(args, "--jsonl", "user://trace.jsonl"), FileAccess.WRITE)
	for g in range(int(ThreeWay._arg(args, "--from", "0")), mini(int(ThreeWay._arg(args, "--to", "60")), int(ThreeWay._arg(args, "--games", "60")))):
		_rows = []
		var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		var r := Simulator.play_game(first + g, seats, ["ai", "ai", "ai"], Simulator.TURN_CAP, Callable(), {"rulers": true, "paths": true,
			"magic": true, "sieges": true, "independents": true, "fog": true, "map": ThreeWay.MAP, "fog_probe": false, "land_win": true, "on_turn": _on_turn})
		out.store_line(JSON.stringify({"seed": first + g, "seats": seats, "winner": r.winner, "turns": r.turns, "by_land": r.get("by_land", false),
			"builds": r.builds, "rows": _rows}))
		out.flush()
	quit(0)


static func _army_value(s: GameState, fid: String) -> Array:
	var value := 0
	var n := 0
	for a in s.armies:
		if a.owner == fid:
			for u in a.units:
				value += u.type.cost
				n += 1
	return [value, n]


func _on_turn(_turn: int, start: GameState, state: GameState, events: Array) -> void:
	var row := {}
	for fid in ThreeWay.FACTIONS:
		var v := _army_value(state, fid)
		var land := 0
		var took := 0
		var lost := 0
		for p in state.provinces:
			var was := start.find_province(p.id).owner
			land += int(p.owner == fid)
			took += int(p.owner == fid and was != fid)
			lost += int(p.owner != fid and was == fid)
		row[fid] = {"land": land, "took": took, "lost": lost, "army": v[0], "n": v[1], "income": int(TurnResolver.income_of(state, fid).total),
			"gold": state.find_faction(fid).gold, "hold_loss": 0, "rival_loss": 0, "ruler": 0}
	for e in events:
		if String(e.type) == "ruler_died" and row.has(String(e.factions[0])):
			row[String(e.factions[0])].ruler += 1
		if not ["battle", "border_battle"].has(String(e.type)):
			continue
		var hold: bool = Array(e.factions).has(IndependentData.FACTION_ID)
		for side in e.numbers.get("report", {}).get("sides", []):
			var fid := String(side.get("faction", ""))
			if row.has(fid):
				row[fid]["hold_loss" if hold else "rival_loss"] += int(side.get("fighters_lost", 0))
	_rows.append(row)
