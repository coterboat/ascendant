extends SceneTree
## Shots of the kinds of neutral holder and the Noonmarks (NeutralRules, docs/cloud-run-1222-neutrals.md) on the real game screen.
## The board at the start of a game, a province card of each kind, the turn after the first Noonmark fell in a game the computers
## played, and the new game screen's picker. Dev tool only.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . --resolution 1600x900 -s res://tools/shots/neutral_shots.gd -- \
##       --out=/abs/dir [--map=ID] [--neutrals=varied] [--seed=N] [--shots=start,cards,taken,new] [--tag=NAME]

const GAME_SCENE := "res://ui/game_screen.tscn"

var out := "user://shots"
var game_seed := 4
var map_id := ""
var neutrals := "varied"
var tag := ""
var shots := ["start", "cards", "taken", "new"]
var players := []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--seed="):
			game_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--map="):
			map_id = arg.trim_prefix("--map=")
		elif arg.begins_with("--neutrals="):
			neutrals = arg.trim_prefix("--neutrals=")
		elif arg.begins_with("--tag="):
			tag = arg.trim_prefix("--tag=")
		elif arg.begins_with("--shots="):
			shots = Array(arg.trim_prefix("--shots=").split(",", false))
	players = ["kingdom", "beasts"] if MapRegistry.seats(map_id) < 3 else ["kingdom", "beasts", "candlewake"]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%s%s.png" % [name, tag]))
	print("shot ", name)


func _config() -> Dictionary:
	var config := {"players": players, "seed": game_seed, "ai": {}, "builds": {}, "land_win": players.size() > 2}
	if not map_id.is_empty():
		config["map"] = map_id
	if not neutrals.is_empty():
		config["neutrals"] = neutrals
	config.merge(NewGameScreen.default_systems())
	for i in players.size():
		config.ai[players[i]] = "normal"
		config.builds[players[i]] = BuildScreen.computer_build(players[i], game_seed, i)
	return config


## The computers' game up to `cap` turns: its record and the turn the first Noonmark fell (0 for never).
func _play(cap: int, want: String = NeutralRules.PRIZE_TAKEN) -> Dictionary:
	var config := _config()
	var session := GameSession.new(GameScreen.starting_state(config), players, game_seed, AutoBattleResolver.new(), config.ai)
	var computer := AISeat.new(session, game_seed)
	var first := 0
	var by := ""
	while not session.is_over() and session.turns_played() < cap and first == 0:
		computer.play(session)
		for e in session.turn_report().events:
			if String(e.type) == want and first == 0:
				first = session.turns_played()
				by = String(e.factions[0])
	print("game: first Noonmark on turn %d by %s" % [first, by])
	return {"record": session.record(), "first": first, "by": by}


## The game screen on the record's first `turns` turns, with `viewer`'s seat a person's.
func _open(record: Dictionary, turns: int, viewer: String) -> GameScreen:
	var r := record.duplicate(true)
	r.history = r.history.slice(0, turns)
	r.ai.erase(viewer)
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


func _run() -> void:
	GameSettings.default_path = out.path_join("settings.cfg")
	root.gui_disable_input = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if shots.has("new"):
		var ng := load("res://ui/new_game_screen.tscn").instantiate() as Control
		root.add_child(ng)
		await _frames(10)
		if not map_id.is_empty():
			ng.set_map(map_id)
		ng.set_neutrals(neutrals)
		await _frames(5)
		ng.body_scroll.ensure_control_visible(ng.neutrals_picker)
		await _shot("new_game")
		ng.free()
	if shots.has("start") or shots.has("cards"):
		var g := _play(0)
		var a: GameScreen = await _open(g.record, 0, players[0])
		a._on_notice_ok()
		if shots.has("start"):
			await _shot("start")
		if shots.has("cards"):
			var seen := {}
			for p in a.map.state.provinces:
				var key: String = p.hold if not p.hold.is_empty() else ("hold" if a.map.state.garrison_at(p.id) != null else "")
				if not p.landmark.is_empty():
					key = "landmark_" + p.landmark
				if key.is_empty() or seen.has(key):
					continue
				seen[key] = true
				a.map.select_province(p.id)
				await _shot("card_%s" % key)
		a.free()
	if shots.has("taken"):
		var g := _play(40)
		if int(g.first) > 0:
			var viewer: String = players.filter(func(f): return f != g.by)[0]
			var b: GameScreen = await _open(g.record, int(g.first), viewer)
			await _shot("taken_rival")
			b.free()
			var c: GameScreen = await _open(g.record, int(g.first), String(g.by))
			await _shot("taken_mine")
			c.free()
	if shots.has("found"):  # 12-23: the turn after the first hidden landmark was found, as its finder saw it
		var g := _play(40, NeutralRules.LANDMARK_FOUND)
		if int(g.first) > 0:
			var d: GameScreen = await _open(g.record, int(g.first), String(g.by))
			d._on_notice_ok()
			d.herald_hud._loaded_turn = 0  # a loaded game does not repeat its turn's panels; the picture wants the one the finder saw
			d.herald_hud.announce()
			await _frames(30)
			await _shot("found")
			d.free()
	quit(0)
