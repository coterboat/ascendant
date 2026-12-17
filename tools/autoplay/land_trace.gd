extends SceneTree
## Ticket 11 (game length), for the owner's land-share question: plays three_way.gd's games (same seeds, seat orders and systems)
## and writes, one JSON line a game, every faction's province count at the end of each turn, with the winner and length, so any
## "hold N of the land for T turns" win can be read against the games as played (offline: the computer does not play for it).
##   godot --headless --path . -s tools/autoplay/land_trace.gd -- --games 60 --seed 1 [--from K --to M] --jsonl OUT.jsonl

const Simulator := preload("res://tools/autoplay/simulator.gd")
const ThreeWay := preload("res://tools/autoplay/three_way.gd")

var _land := []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(ThreeWay._arg(args, "--games", "60"))
	var first := int(ThreeWay._arg(args, "--seed", "1"))
	var from := int(ThreeWay._arg(args, "--from", "0"))
	var to := int(ThreeWay._arg(args, "--to", str(games)))
	var path := ThreeWay._arg(args, "--jsonl", "")
	var f: FileAccess = null
	if not path.is_empty():
		f = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
		f.seek_end()
	for g in range(from, mini(to, games)):
		_land = []
		var seats: Array = ThreeWay.ORDERS[g % ThreeWay.ORDERS.size()].map(func(k): return ThreeWay.FACTIONS[k])
		var options := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true,
			"map": ThreeWay.MAP, "fog_probe": false, "on_turn": _on_turn}
		var r := Simulator.play_game(first + g, seats, ["ai", "ai", "ai"], Simulator.TURN_CAP, Callable(), options)
		var row := {"seed": first + g, "seats": seats, "winner": r.winner, "draw": r.draw, "finished": r.finished, "turns": r.turns,
			"land": _land}
		var line := JSON.stringify(row)
		print(line)
		if f != null:
			f.store_line(line)
			f.flush()
	quit(0)


func _on_turn(_turn: int, _start: GameState, state: GameState, _events: Array) -> void:
	var counts := {}
	for fid in ThreeWay.FACTIONS:
		counts[fid] = 0
	for p in state.provinces:
		if counts.has(p.owner):
			counts[p.owner] = int(counts[p.owner]) + 1
	_land.append(counts)
