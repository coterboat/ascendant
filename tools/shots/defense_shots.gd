extends SceneTree
## Shots of province defense (DefenseRules, docs/cloud-run-1222-provdef.md) on the real game screen, from a real game: the computers play
## the first turns of a game of three on Noonfork, and the board is then opened as a person in the Crown's seat: the shields on the land,
## the province card's line and Raise defense, the same card once it is ordered, a march into a rival's levy with its forecast, and the
## Codex page. Dev tool only.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 -s res://tools/shots/defense_shots.gd -- --out=/abs/dir [--seed=N] [--turns=N]

const GAME_SCENE := "res://ui/game_screen.tscn"
const THREE := ["kingdom", "beasts", "candlewake"]
const VIEWER := "kingdom"

var out := "user://shots"
var game_seed := 4
var turns := 9


var strong := false
var delay := false
var full := false
var owner_side := false
var newgame := false
var tag := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--seed="):
			game_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--turns="):
			turns = int(arg.trim_prefix("--turns="))
		elif arg == "--strong":
			strong = true  # stronger levies (DefenseRules.strong)
		elif arg == "--delay":
			delay = true  # the delay design: stop on the turn the viewer's army contests a province
		elif arg == "--owner":
			owner_side = true  # with --delay: stop on the turn a province of the viewer's is contested
		elif arg == "--newgame":
			newgame = true  # the new game screen and its province defence picker, nothing else
		elif arg == "--full":
			full = true  # the march picture is into a levy set to the cap for the picture (not something the game did)
		elif arg.begins_with("--name="):
			tag = arg.trim_prefix("--name=")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _run() -> void:
	GameSettings.default_path = out.path_join("settings.cfg")
	if newgame:
		var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
		root.add_child(screen)
		await _frames(20)
		await _shot("12_new_game_picker")
		screen.defense_picker.show_popup()
		await _frames(10)
		await _shot("13_new_game_picker_open")
		quit(0)
		return
	root.gui_disable_input = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var config := {"players": THREE, "seed": game_seed, "map": "noonfork", "ai": {}, "builds": {}, "land_win": true, "defense": true}
	config.merge(NewGameScreen.default_systems())
	config["defense_strong"] = strong
	config["defense_delay"] = delay
	for i in 3:
		config.ai[THREE[i]] = "normal"
		config.builds[THREE[i]] = BuildScreen.computer_build(THREE[i], game_seed, i)
	var session := GameSession.new(GameScreen.starting_state(config), THREE, game_seed, AutoBattleResolver.new(), config.ai)
	var computer := AISeat.new(session, game_seed)
	var levy_battles := []
	var contested_at := ""
	while not session.is_over() and session.turns_played() < turns:
		computer.play(session)
		for e in session.turn_report().events:
			if String(e.type) == "battle" and e.numbers.has("levy"):
				levy_battles.append("t%d %s" % [session.turns_played(), String(e.text).right(120)])
			if String(e.type) == "defense_raised":
				print("t%d %s" % [session.turns_played(), e.text])
			if delay and String(e.type) == "province_contested" and String(e.factions[1 if owner_side else 0]) == VIEWER:
				contested_at = String(e.provinces[0])
		if not contested_at.is_empty():
			break
	print("levy battles: ", levy_battles)
	var record := session.record()
	record.ai.erase(VIEWER)
	var loaded := GameSession.from_record(record)
	assert(loaded.session != null, str(loaded.errors))
	var s2: GameSession = loaded.session
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	root.add_child(game)
	await _frames(5)
	print("load: '%s'" % game.load_game(SaveGame.make(s2, SaveGame.computer_snapshot(AISeat.new(s2, game_seed), s2), SaveGame.MANUAL, "Shots", 0)))
	for i in 2000:
		if game.map.board == null or game.map.board.land_shown():
			break
		await process_frame
	await _frames(40)
	if game.first_game_guide != null:
		game.first_game_guide.visible = false
	game._on_notice_ok()
	if delay:
		if contested_at.is_empty():
			print("the viewer contested nothing in %d turns: try another --seed or --turns" % turns)
			quit(1)
			return
		game.map.select_province(contested_at)
		await _shot("10_delay_owner_province" if owner_side else "6_delay_contested_province")
		game.chronicle_hud.open()
		await _shot("11_delay_owner_chronicle" if owner_side else "7_delay_turn_report")
		quit(0)
		return
	if tag.is_empty():
		await _shot("1_board_shields")
	var st: GameState = game.map.state
	var mine := st.provinces.filter(func(p): return p.owner == VIEWER)
	mine.sort_custom(func(a, b): return a.defense < b.defense if a.defense != b.defense else a.id < b.id)
	var pick: Province = mine[0]
	for p in mine:
		if not p.is_capital and DefenseRules.level(st, p) < DefenseData.CAP:
			pick = p
			break
	if tag.is_empty():
		game.map.select_province(pick.id)
		await _shot("2_card_line_and_button")
		print("raise at %s: '%s'" % [pick.name, game.map.queue_defend(pick.id)])
		game.map.select_province(pick.id)
		await _shot("3_card_ordered")
	# a march into a rival's levy: the first of our armies next to a rival province that no army holds
	for a in st.armies:
		if a.owner != VIEWER or a.ruler != null:
			continue
		for n in st.find_province(a.location).neighbors:
			var np := st.find_province(n)
			if np.owner.is_empty() or np.owner == VIEWER or DefenseRules.levy_against(st, n, VIEWER) == null:
				continue
			if st.armies.any(func(x): return x.location == n):
				continue
			if full:  # for the picture only: the levy there at the cap, as if its owner had paid for it
				game.session._state.find_province(n).defense = DefenseData.CAP
				game.session._fog_cache.clear()
				game._set_map_for(VIEWER)
				await _frames(10)
			game.map.select_army(a.id)
			print("march %s -> %s: '%s'" % [a.id, np.name, game.map.queue_move(a.id, n)])
			var texts: Array = Array(game.map.orders.order_texts())
			print(texts.back())
			game.chronicle_hud.open()
			await _shot("4_march_into_levy" if tag.is_empty() else tag)
			game.chronicle_hud.close()
			if tag.is_empty():
				game.open_codex("province_defense")
				await _shot("5_codex")
			quit(0)
			return
	print("no rival levy next to an army of ours: try another --seed or --turns")
	game.open_codex("province_defense")
	await _shot("5_codex")
	quit(0)
