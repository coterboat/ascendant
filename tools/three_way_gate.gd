extends SceneTree
## Three seats' own recorded games (card ASC-3WAY-1209): computer-only three-way games on Noonfork with every system on, recorded
## from the day three seats arrived, so any later change that moves them shows the turn it happens. Two-seat games keep their own
## gates (tests/test_cw0_byte_gate.gd, main_records, m5_base_records), untouched.
##   godot --headless --path . -s tools/three_way_gate.gd -- --record [--turns N]   write tests/fixtures/three_way_records.json
##   godot --headless --path . -s tools/three_way_gate.gd                           compare the engine with the fixture
## A change meant to move these games re-records the file in a commit of its own, saying why with `--note TEXT`; the run prints which
## games moved, for the PR to list.
##
## The first three games were recorded before the land win (LandWin, 12-22) and stay as they were, played without it: they are the proof
## that an older game of three still replays byte for byte. LAND_GAMES are played with it.
##   ... -- --record --only NAME[,NAME] --note TEXT   records only those games and keeps the rest of the file as it is
##
## One entry per config (configs(): each seat rotation of the three factions once, every system on, the computer at Normal in every
## seat with the builds the new game screen gives it): "start" (md5 of the starting state's JSON, GameScreen.starting_state), then the
## computer plays every seat (AISeat, as watch mode does) until the game ends or N turns: "record" and "final" (md5s), "dice" and,
## per turn, the state's, the events' and the dice's md5s (tools/cw0_gate.gd's digests), "history" (the record's turns: seeds and
## orders, so the test replays the whole game without the computer), "fallen_order", "winner", "draw", "refused" and "refusals" (the
## orders the session refused the computer, in words).

const Gate := preload("res://tools/cw0_gate.gd")
const OUT := "res://tests/fixtures/three_way_records.json"
const MAP := "noonfork"
const TURNS := 40
const ROTATIONS := [["kingdom", "beasts", "candlewake"], ["beasts", "candlewake", "kingdom"], ["candlewake", "kingdom", "beasts"]]
const SEEDS := [9101, 9202, 9303]
## Seat rotations played with the land win (index in ROTATIONS, its own seed): "<first seat>_land".
const LAND_GAMES := [[0, 9404], [1, 9505]]
const FIRST_NOTE := "Recorded by tools/three_way_gate.gd on the commit that brought three seats (%s). Do not edit by hand."


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var turns := TURNS
	var i := args.find("--turns")
	if i >= 0 and i + 1 < args.size():
		turns = int(args[i + 1])
	if args.has("--record"):
		var note := ""
		var at := args.find("--note")
		if at >= 0 and at + 1 < args.size():
			note = args[at + 1]
		var old := _recorded()
		var games := {}
		var only := []
		var only_at := args.find("--only")
		if only_at >= 0 and only_at + 1 < args.size():
			only = Array(args[only_at + 1].split(",", false))
		var t0 := Time.get_ticks_msec()
		for c in configs():
			if not only.is_empty() and not only.has(String(c.name)):
				if old.has(c.name):
					games[String(c.name)] = old[c.name]
				continue
			games[String(c.name)] = entry(c, turns)
			var g: Dictionary = games[c.name]
			print("%s: %d turns, winner '%s', draw %s, fell %s" % [c.name, g.turns.size(), g.winner, g.draw,
				", ".join(g.fallen_order.map(func(o): return "%s t%d" % [o.faction, o.turn]))])
		var commit := OS.get_environment("FIXTURE_COMMIT")
		var first := FIRST_NOTE % (commit if not commit.is_empty() else "commit not given")
		var out := {"note": first if note.is_empty() else "%s Re-recorded: %s" % [first, note], "turns": turns, "games": games}
		if not only.is_empty():
			var kept = JSON.parse_string(FileAccess.get_file_as_string(OUT))
			out.note = "%s Recorded alone (%s): %s" % [String(kept.note), ", ".join(only), note]
		var f := FileAccess.open(OUT, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "\t") + "\n")
		f.close()
		print("three_way_gate: wrote %d games in %.1f s" % [games.size(), (Time.get_ticks_msec() - t0) / 1000.0])
		if not old.is_empty():
			var moved := []
			for name in games:
				if not old.has(name) or String(old[name].get("record", "")) != String(games[name].record):
					moved.append(name)
			print("three_way_gate: %d of %d games moved: %s" % [moved.size(), games.size(), ", ".join(moved) if not moved.is_empty() else "none"])
		quit(0)
		return
	var problems := check()
	for p in problems:
		printerr(p)
	print("three_way_gate: %s" % ("every game matches the fixture" if problems.is_empty() else "%d mismatches" % problems.size()))
	quit(0 if problems.is_empty() else 1)


## The recorded games: each seat rotation once, every system on, Noonfork, the computer at Normal in every seat.
static func configs() -> Array:
	var out := []
	for k in ROTATIONS.size():
		out.append(_config(ROTATIONS[k], SEEDS[k], false, "%s_first" % ROTATIONS[k][0]))
	for g in LAND_GAMES:
		out.append(_config(ROTATIONS[g[0]], int(g[1]), true, "%s_land" % ROTATIONS[g[0]][0]))
	return out


static func _config(seats: Array, game_seed: int, land_win: bool, name: String) -> Dictionary:
	var c := {"players": seats.duplicate(), "seed": game_seed, "ai": {}, "map": MAP, "land_win": land_win}
	for fid in seats:
		c.ai[fid] = "normal"
	c.merge(NewGameScreen.default_systems())
	c["builds"] = {}
	for s in seats.size():
		c.builds[seats[s]] = BuildScreen.computer_build(String(seats[s]), int(c.seed), s)
	c["temperaments"] = AISeat.temperaments_for(seats, c.ai, int(c.seed))
	c["name"] = name
	return c


## One game: its starting state, then the computer playing every seat for up to `turns` turns.
static func entry(config: Dictionary, turns: int) -> Dictionary:
	var start := GameScreen.starting_state(config)
	var out := {"start": Gate.state_digest(start)}
	if start == null:
		return out
	var game_seed := int(config.seed)
	var session := GameSession.new(start, config.players, game_seed, AutoBattleResolver.new(), config.ai, config.get("temperaments", {}))
	var computer := AISeat.new(session, game_seed)
	out["dice"] = JSON.stringify(computer.rng_state()).md5_text()
	var per_turn := []
	while not session.is_over() and session.turns_played() < turns:
		var before := session.turns_played()
		computer.play(session)
		if session.turns_played() == before:
			break
		var d := Gate.turn_digest(session.state(), session.turn_report().get("events", []))
		d["dice"] = JSON.stringify(computer.rng_state()).md5_text()
		per_turn.append(d)
	var record := session.record()
	out["record"] = JSON.stringify(record).md5_text()
	out["final"] = Gate.state_digest(session.state())
	out["turns"] = per_turn
	out["history"] = JSON.parse_string(JSON.stringify(record.history))
	out["fallen_order"] = session.fallen_order()
	out["winner"] = session.winner()
	out["draw"] = bool(session.victory().get("draw", false))
	out["refused"] = computer.rejections().size()
	out["refusals"] = computer.rejections().map(func(r): return "turn %d, %s: %s" % [int(r.turn), String(r.faction), String(r.why)])
	return out


static func _recorded() -> Dictionary:
	if not FileAccess.file_exists(OUT):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(OUT))
	return data.get("games", {}) if data is Dictionary else {}


## Plays every config again with the computer and compares it with the fixture; one plain line per mismatch.
static func check() -> Array:
	var problems := []
	var games := _recorded()
	if games.is_empty():
		return ["There is no fixture at %s: record it first." % OUT]
	var data = JSON.parse_string(FileAccess.get_file_as_string(OUT))
	var turns := int(data.get("turns", TURNS))
	for c in configs():
		var want: Dictionary = games.get(String(c.name), {})
		var got := entry(c, turns)
		for key in ["start", "dice", "record", "final"]:
			if String(got.get(key, "")) != String(want.get(key, "")):
				problems.append("%s: %s differs from the fixture." % [c.name, key])
		var a: Array = got.get("turns", [])
		var b: Array = want.get("turns", [])
		for t in mini(a.size(), b.size()):
			if JSON.stringify(a[t]) != JSON.stringify(b[t]):
				problems.append("%s: turn %d first differs from the fixture." % [c.name, t + 1])
				break
	return problems
