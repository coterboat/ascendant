extends SceneTree
## Shots of the land win (LandWin, docs/cloud-run-1222-landwin.md) on the real game screen, from a real game: the computers play a game of
## three on Noonfork, and the board is then opened as a person in one of the losing seats would have seen it: the turn a rival came close,
## the turn it held the share (the last turn to stop it), the Standings and the Chronicle that turn, and the results. Also the new game
## screen's line and the codex page. Dev tool only.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 -s res://tools/shots/land_shots.gd -- --out=/abs/dir [--seed=N]
##       [--shots=close,last,own,results,new]   only these, each its own board (default all)
##       [--without-rule]                       the same boards as a game without the land win shows them

const GAME_SCENE := "res://ui/game_screen.tscn"
const THREE := ["kingdom", "beasts", "candlewake"]

var out := "user://shots"
var game_seed := 4
var without_rule := false  ## --without-rule: the same boards in a game that never had the land win, for a side by side (names end in _without)
var shots := ["close", "last", "own", "results", "new"]


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--seed="):
			game_seed = int(arg.trim_prefix("--seed="))
		elif arg == "--without-rule":
			without_rule = true
		elif arg.begins_with("--shots="):
			shots = Array(arg.trim_prefix("--shots=").split(",", false))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ("_without" if without_rule else "") + ".png"))
	print("shot ", name)


## The computers' game: its record, and each turn's race for land ({"near", "holding": turn -> faction}, the first of each).
func _play() -> Dictionary:
	var config := {"players": THREE, "seed": game_seed, "map": "noonfork", "ai": {}, "builds": {}, "land_win": true}
	config.merge(NewGameScreen.default_systems())
	for i in 3:
		config.ai[THREE[i]] = "normal"
		config.builds[THREE[i]] = BuildScreen.computer_build(THREE[i], game_seed, i)
	var session := GameSession.new(GameScreen.starting_state(config), THREE, game_seed, AutoBattleResolver.new(), config.ai)
	var computer := AISeat.new(session, game_seed)
	var near := []
	var was_close := {}
	var holding := []
	while not session.is_over() and session.turns_played() < 60:
		computer.play(session)
		for e in session.turn_report().events:
			if String(e.type) == LandWin.LEAD:
				holding.append([session.turns_played(), String(e.factions[0])])
		var st := session.state()
		for f in st.factions:
			var close: bool = f.out_turn == 0 and LandWin.land(st, f.id) >= LandWin.need(st) - LandWin.NEAR and LandWin.leader(st).is_empty()
			if close and not was_close.has(f.id):
				near.append([session.turns_played(), f.id])
			if close:
				was_close[f.id] = true
			else:
				was_close.erase(f.id)
	print("game: winner %s on turn %d; close %s; holding %s" % [session.winner(), session.turns_played(), near, holding])
	return {"record": session.record(), "near": near, "holding": holding, "winner": session.winner(), "turns": session.turns_played(),
		"out": session.fallen_order()}


## The game screen on the record's first `turns` turns, with `viewer`'s seat a person's.
func _open(record: Dictionary, turns: int, viewer: String) -> GameScreen:
	var r := record.duplicate(true)
	r.history = r.history.slice(0, turns)
	r.ai.erase(viewer)
	if without_rule:
		r.start_state.erase("land_win")
		r.start_state.erase("land_held")  # the same orders and seeds, the same board: only the race for land is gone
	var loaded := GameSession.from_record(r)
	assert(loaded.session != null, str(loaded.errors))
	var session: GameSession = loaded.session
	var computer := AISeat.new(session, game_seed)
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	root.add_child(game)
	await _frames(5)
	print("load: '%s'" % game.load_game(SaveGame.make(session, SaveGame.computer_snapshot(computer, session), SaveGame.MANUAL, "Shots", 0)))
	for i in 2000:
		if game.map.board == null or game.map.board.land_shown():
			break
		await process_frame
	await _frames(40)
	if game.first_game_guide != null:
		game.first_game_guide.visible = false
	return game


func _notices(game: GameScreen) -> void:
	game._on_notice_ok()
	game._land_noticed.clear()
	game._land_close.clear()
	game._dangers_noticed.clear()
	game._losses_noticed.clear()
	game.announce_turn_start()


func _run() -> void:
	GameSettings.default_path = out.path_join("settings.cfg")
	root.gui_disable_input = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if shots.has("new"):
		var ng := load("res://ui/new_game_screen.tscn").instantiate() as Control
		root.add_child(ng)
		await _frames(10)
		ng.set_map("noonfork")
		await _shot("8_new_game")
		ng.free()
		if shots.size() == 1:
			quit(0)
			return
	var g := _play()
	if g.holding.is_empty():
		print("nobody held the share in this game: try another --seed")
		quit(1)
		return
	var last: Array = g.holding[-1]
	var gone: Array = g.out.filter(func(o): return int(o.turn) <= int(last[0])).map(func(o): return o.faction)
	var viewer: String = THREE.filter(func(f): return f != last[1] and not gone.has(f))[0]
	var rival_near: Array = g.near.filter(func(n): return n[1] != viewer)
	if shots.has("close") and not rival_near.is_empty():
		var a: GameScreen = await _open(g.record, int(rival_near[-1][0]), viewer)
		_notices(a)
		await _shot("1_close")
		a.free()
	if shots.has("last"):
		var b: GameScreen = await _open(g.record, int(last[0]), viewer)
		_notices(b)
		await _shot("2_last_turn")
		b._on_notice_ok()
		b.toggle_standings()
		await _shot("3_standings")
		b.toggle_standings()
		b.chronicle_hud.open()
		await _shot("4_chronicle")
		b.chronicle_hud.close()
		b.open_codex(LandWin.CODEX)
		await _shot("5_codex")
		b.free()
	if shots.has("own"):
		var own: GameScreen = await _open(g.record, int(last[0]), String(last[1]))
		_notices(own)
		await _shot("6_your_own")
		own.free()
	if shots.has("results"):
		var c: GameScreen = await _open(g.record, int(g.turns), viewer)
		for i in 600:
			if not c.ending_held():
				break
			await process_frame
		await _frames(120)
		await _shot("7_results")
		c.free()
	quit(0)
