extends SceneTree
## Shots of the Ascension (RiteRules, docs/cloud-run-1223-ending.md) on the real game screen, from a real game: the computers play a game of
## three to its end, and the board is then opened as a person in one seat would have seen it. Dev tool only.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 -s res://tools/shots/ending_shots.gd -- --out=/abs/dir
##       [--seed=N] [--map=ID] [--ending=ascension|land] [--shots=new,earned,began,middle,last,broken,own,flat,finish,results]  [--winner=FACTION]
## "flat": the 2D map with a rite running. "finish": the last turn ended on the real screen, as it plays out, the closing panel, the results.
## Names end in the ending. "land" plays the same seed as the game ships, for a side by side of the results and the turn before them.

const GAME_SCENE := "res://ui/game_screen.tscn"
const THREE := ["kingdom", "beasts", "candlewake"]

var out := "user://shots"
var game_seed := 1
var map_id := "highnoon"
var ending := "ascension"
var wanted := ""  ## --winner=FACTION: tries seeds from --seed on until that faction wins by the Ascension
var shots := ["new", "earned", "began", "middle", "last", "broken", "own", "flat", "finish", "results"]


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--seed="):
			game_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--map="):
			map_id = arg.trim_prefix("--map=")
		elif arg.begins_with("--ending="):
			ending = arg.trim_prefix("--ending=")
		elif arg.begins_with("--winner="):
			wanted = arg.trim_prefix("--winner=")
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
	root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [name, ending]))
	print("shot ", name)


## The computers' game: its record and every rite event {"turn", "type", "faction", "left"}.
func _play() -> Dictionary:
	var config := {"players": THREE, "seed": game_seed, "map": map_id, "ai": {}, "builds": {}, "officers": true}
	config.merge(NewGameScreen.default_systems())
	config["neutrals"] = NeutralData.VARIED
	config["pace"] = PaceData.DEFAULT
	config["healing"] = MendData.default_rules()
	config["ending" if ending == "ascension" else "land_win"] = "ascension" if ending == "ascension" else true
	for i in 3:
		config.ai[THREE[i]] = "normal"
		config.builds[THREE[i]] = BuildScreen.computer_build(THREE[i], game_seed, i)
	var session := GameSession.new(GameScreen.starting_state(config), THREE, game_seed, AutoBattleResolver.new(), config.ai)
	var computer := AISeat.new(session, game_seed)
	var told := []
	while not session.is_over() and session.turns_played() < 60:
		computer.play(session)
		for e in session.turn_report().events:
			if String(e.type) in [RiteRules.EARNED, RiteRules.BEGAN, RiteRules.COUNT, RiteRules.BROKEN, RiteRules.DONE]:
				told.append({"turn": session.turns_played(), "type": String(e.type), "faction": String(e.factions[0]), "left": int(e.numbers.get("left", 0)),
					"place": String(e.provinces[0]) if not e.provinces.is_empty() else "", "slowed": bool(e.numbers.get("slowed", false))})
	print("game: winner %s on turn %d" % [session.winner(), session.turns_played()])
	for t in told:
		if t.type != RiteRules.COUNT:
			print("  ", t)
	return {"record": session.record(), "told": told, "winner": session.winner(), "turns": session.turns_played()}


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


## The turn-start's panels again: a loaded game does not tell its last turn twice.
func _panels(game: GameScreen) -> void:
	game._on_notice_ok()
	game.loaded_header = {}
	game._rite_noticed.clear()
	game.herald_hud._told.clear()
	game.herald_hud._session_id = 0
	game.herald_hud._loaded_turn = 0
	game.announce_turn_start()


func _no_panels(game: GameScreen) -> void:
	game._on_notice_ok()
	if game.herald_hud.panel != null:
		game.herald_hud.panel.present([])


func _other(fid: String) -> String:
	return THREE.filter(func(f): return f != fid)[0]


func _first(told: Array, test: Callable) -> Dictionary:
	for t in told:
		if test.call(t):
			return t
	return {}


## One board, told: the panel, then the board without it, the camera on `place`.
func _board(name: String, record: Dictionary, turns: int, viewer: String, place: String) -> void:
	var game := await _open(record, turns, viewer)
	if not place.is_empty():
		game.map.focus_province(place)
		await _frames(40)
	_panels(game)
	await _shot(name + "_panel")
	_no_panels(game)
	if not place.is_empty():
		game.map.select_province(place)
	await _shot(name + "_board")
	game.queue_free()
	await _frames(5)


func _run() -> void:
	GameSettings.default_path = out.path_join("settings.cfg")
	root.gui_disable_input = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if shots.has("new"):
		var ng := load("res://ui/new_game_screen.tscn").instantiate() as Control
		root.add_child(ng)
		await _frames(10)
		ng.set_map(map_id)
		ng.set_ending(ending if ending == "ascension" else "")
		await _shot("new_game")
		ng.queue_free()
		await _frames(5)
	if shots == ["new"]:
		quit(0)
		return
	var g := _play()
	while not wanted.is_empty() and (g.winner != wanted or _first(g.told, func(t): return t.type == RiteRules.DONE).is_empty()):
		game_seed += 1
		g = _play()
	print("seed ", game_seed)
	var told: Array = g.told
	if shots.has("earned"):
		var e := _first(told, func(t): return t.type == RiteRules.EARNED)
		if not e.is_empty():
			await _board("earned", g.record, int(e.turn), _other(e.faction), "")
	if shots.has("began"):
		var e := _first(told, func(t): return t.type == RiteRules.BEGAN)
		if not e.is_empty():
			await _board("began", g.record, int(e.turn), _other(e.faction), e.place)
	if shots.has("own"):
		var e := _first(told, func(t): return t.type == RiteRules.BEGAN)
		if not e.is_empty():
			await _board("own_before", g.record, int(e.turn) - 1, e.faction, e.place)
			await _board("own_began", g.record, int(e.turn), e.faction, e.place)
	if shots.has("middle"):
		var e := _first(told, func(t): return t.type == RiteRules.COUNT and t.left == 3)
		if not e.is_empty():
			await _board("middle", g.record, int(e.turn), _other(e.faction), e.place)
	if shots.has("last"):
		var e := _first(told, func(t): return t.type == RiteRules.COUNT and t.left == 1)
		if not e.is_empty():
			await _board("last", g.record, int(e.turn), _other(e.faction), e.place)
		elif ending == "land":
			await _board("last", g.record, int(g.turns) - 1, _other(g.winner), "")
	if shots.has("broken"):
		var e := _first(told, func(t): return t.type == RiteRules.BROKEN)
		if not e.is_empty():
			await _board("broken", g.record, int(e.turn), _other(e.faction), e.place)
	if shots.has("flat"):
		var e := _first(told, func(t): return t.type == RiteRules.COUNT and t.left == 3)
		if not e.is_empty():
			var game := await _open(g.record, int(e.turn), _other(e.faction))
			game.use_board("2d")
			_no_panels(game)
			await _shot("flat")
			game.queue_free()
			await _frames(5)
	if shots.has("finish"):
		await _finish(g)
	if shots.has("results"):
		var game := await _open(g.record, int(g.turns), _other(g.winner))
		game.victory_screen.show_for(game.session)
		game.victory_screen.visible = true
		await _shot("results")
		game.queue_free()
		await _frames(5)
	quit(0)


## The game's last turn, ended by the winner's seat with the orders it gave in the record: eight moments of it playing out, then the panel
## that closes an Ascension, then the results.
func _finish(g: Dictionary) -> void:
	var record: Dictionary = g.record
	var game := await _open(record, int(g.turns) - 1, g.winner)
	game.first_game_guide.visible = false
	_no_panels(game)
	var given := OrderBook.orders_from_dict(record.history[int(g.turns) - 1].orders)
	for o in given.get(g.winner, []):
		var why := game.session.queue_order(o)
		if not why.is_empty():
			print("order: ", why)
	await _shot("finish_0_before")
	game.end_turn()
	print("over ", game.session.is_over(), ", held ", game.ending_held())
	for i in 8:
		await _frames(25)
		await _shot("finish_1_playing_%d" % i)
		if not game.ending_held():
			break
	print("held ", game.ending_held())
	if game.ending_held():
		game.map.board.skip_playback()
	for i in 400:  # the camera goes to the Noonmark first (GameScreen.FINALE_LOOK)
		if game.herald_hud.is_up():
			break
		if i == 20:
			await _shot("finish_2_zero")
		await process_frame
	await _shot("finish_2_panel")
	if game.herald_hud.is_up():
		game.herald_hud.panel.advance()
	await _frames(60)
	await _shot("finish_3_results")
	game.queue_free()
	await _frames(5)
