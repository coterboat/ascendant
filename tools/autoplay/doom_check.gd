extends SceneTree
## Newcomer round 4: how long a first-time player's single big army (the "doomstack" policy) takes to beat the computer.
## Plays seeds S..S+N-1 with the person in seat 1 as each faction in turn, against the computer in seat 2, in the game the new
## game screen makes (independents, rulers, paths, sieges, magic, fog), and prints one line per game and a summary: the
## person's wins and the turn of each (median), the computer's wins and draws.
##
##   godot --headless --path . -s tools/autoplay/doom_check.gd -- [--games 30] [--seed 1] [--ai ai|ai_easy] [--human doomstack]
##        [--factions beasts,kingdom] [--save-dir DIR (each game's record, for tools/autoplay/replay_save.gd)]
const Simulator := preload("res://tools/autoplay/simulator.gd")


func _init() -> void:
	var games := 30
	var first := 1
	var ai := "ai"
	var human := "doomstack"
	var factions := ["beasts", "kingdom"]
	var save_dir := ""  # with it, every game is written there as <faction>_<seed>.json, a record replay_save.gd reads
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var v: String = args[i + 1] if i + 1 < args.size() else ""
		match args[i]:
			"--games": games = int(v)
			"--seed": first = int(v)
			"--ai": ai = v
			"--human": human = v
			"--factions": factions = Array(v.split(","))
			"--save-dir": save_dir = v
	var opts := {"independents": true, "rulers": true, "paths": true, "sieges": true, "magic": true, "fog": true, "fog_probe": false,
		"keep_record": not save_dir.is_empty()}
	for fid in factions:
		var other := "kingdom" if fid == "beasts" else "beasts"
		var won := []
		var lost := []
		var draws := 0
		var open := 0
		for g in games:
			var seed := first + g
			var r: Dictionary = Simulator.play_game(seed, [fid, other], [human, ai], 60, Callable(), opts)
			var res := "unfinished"
			if r.get("draw", false):
				draws += 1
				res = "draw"
			elif int(r.get("winner_seat", 0)) == 1:
				won.append(int(r.turns))
				res = "person"
			elif int(r.get("winner_seat", 0)) == 2:
				lost.append(int(r.turns))
				res = "computer"
			else:
				open += 1
			print("%s seed %d: %s on turn %d" % [fid, seed, res, int(r.turns)])
			if r.has("record"):
				var f := FileAccess.open("%s/%s_%d.json" % [save_dir, fid, seed], FileAccess.WRITE)
				f.store_string(JSON.stringify({"record": r.record}))
		print("SUMMARY %s as %s vs %s: person won %d (median turn %s, turns %s), computer won %d (median %s), draws %d, unfinished %d" % [
			human, fid, ai, won.size(), _median(won), str(_sorted(won)), lost.size(), _median(lost), draws, open])
	quit()


func _sorted(a: Array) -> Array:
	var c := a.duplicate()
	c.sort()
	return c


func _median(a: Array) -> String:
	if a.is_empty():
		return "-"
	var c := _sorted(a)
	var n := c.size()
	return str(c[n / 2]) if n % 2 == 1 else str((c[n / 2 - 1] + c[n / 2]) / 2.0)
