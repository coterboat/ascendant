extends SceneTree
## 12-23 (docs/cloud-run-1222-play.md): one whole game of three on the real game screen, headless, with a scripted hand in one seat
## and the computer in the other two. The hand gives every order through the screen's own paths (the map's queue_recruit and
## queue_move, the research panel's buttons, the announcement panel's OK, the seal's end_turn), so a script error anywhere a
## player's turn goes shows in the output. It is no player: it hires a commander when it can, recruits what the gold allows,
## marches every army of four or more on a neighbour that is not its own, and researches whatever is offered first.
##   godot --headless --path . -s tools/qa/full_game.gd -- --faction=kingdom|beasts|candlewake [--seed=7] [--turns=60]
## Prints a line a turn and "RESULT ..." at the end; exit 0 when the game ran to its end or the turn cap without a refusal to end a turn.
const THREE := ["kingdom", "beasts", "candlewake"]

var me := "kingdom"
var game_seed := 7
var cap := 60
var game: GameScreen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--faction="):
			me = a.trim_prefix("--faction=")
		elif a.begins_with("--seed="):
			game_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--turns="):
			cap = int(a.trim_prefix("--turns="))
	var dir := OS.get_cache_dir().path_join("ascendant-full-game-%s-%d" % [me, game_seed])
	DirAccess.make_dir_recursive_absolute(dir)
	GameSettings.default_path = dir.path_join("settings.cfg")
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog", GameScreen.FIRST_WATCH_HINT]:
		GameSettings.mark_hint_seen(h)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _research() -> int:
	var hud := game.research_hud
	if hud == null or not hud.asks_for_pick():
		return 0
	hud.open_panel()
	await _frames(2)
	var done := 0
	if hud.panel != null:
		for nid in hud.panel.buttons.keys():
			var b = hud.panel.buttons.get(nid)
			if is_instance_valid(b) and (b as Button).is_visible_in_tree() and not (b as Button).disabled:
				(b as Button).pressed.emit()
				done += 1
				break
		await _frames(2)
		if hud.preview != null and hud.preview.visible and hud.preview.confirm_button != null and not hud.preview.confirm_button.disabled:
			hud.preview.confirm_button.pressed.emit()  # an Oath: sworn
			await _frames(2)
		if hud.panel != null:
			for nid in hud.panel.queue_buttons.keys():
				var qb = hud.panel.queue_buttons.get(nid)  # the panel rebuilds its buttons when one is pressed
				if done < 3 and is_instance_valid(qb) and (qb as Button).is_visible_in_tree() and not (qb as Button).disabled:
					(qb as Button).pressed.emit()
					done += 1
					break
	hud.close_all()
	return done


func _orders() -> Dictionary:
	var s: GameState = game.map.state
	var f: Faction = s.find_faction(me)
	var out := {"hired": 0, "recruited": 0, "marched": 0, "researched": 0}
	if f == null:
		return out
	out.researched = await _research()
	var capital: Province = s.find_province(f.capital)
	if capital != null and String(capital.owner) == me:
		game.map.select_province(f.capital)
		await _frames(1)
		if OfficerRules.in_play(s) and game.session.turn_number() % 3 == 1:
			for kind in OfficerRules.kinds(f):
				if game.map.queue_recruit(String(kind.id)).is_empty():
					out.hired += 1
					break
		for ut in f.unit_types:
			if ut.is_commander:
				continue
			for i in 2:
				if game.map.queue_recruit(String(ut.id)).is_empty():
					out.recruited += 1
	for a in s.armies:
		if String(a.owner) != me or a.ruler != null or a.units.size() < 4:
			continue
		var here: Province = s.find_province(a.location)
		if here == null:
			continue
		game.map.select_army(a.id)
		game.map.army_view.open()
		await _frames(1)
		for pid in here.neighbors:
			var p: Province = s.find_province(String(pid))
			if p != null and String(p.owner) != me and game.map.queue_move(a.id, String(pid)).is_empty():
				out.marched += 1
				break
		game.map.army_view.close()
	return out


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	HeraldSettings.default_mode = "all"
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	root.add_child(game)
	var ai := {}
	for fid in THREE:
		if fid != me:
			ai[fid] = "normal"
	var config := {"players": THREE, "seed": game_seed, "map": "noonfork", "ai": ai, "land_win": true, "officers": NewGameScreen.OFFICERS_DEFAULT,
		"healing": MendData.default_rules(), "pace": PaceData.DEFAULT, "builds": {}}
	config.merge(NewGameScreen.default_systems())
	if DefenseRules.DEFAULT:
		config["defense"] = true
	game.start_game(config)
	await _frames(5)
	var refused := 0
	var panels := 0
	var last_turn := 0
	while not game.session.is_over() and game.session.turn_number() <= cap:
		var turn: int = game.session.turn_number()
		if game.herald_hud != null and game.herald_hud.is_up():
			panels += 1
			game.herald_hud.panel.skip_rest()
		if game.is_report_open():
			game.close_report()
		game.dismiss_turn_start()
		var did := {}
		if game.is_watching() or game.session.is_out(me):
			did = {"out": true}
		else:
			did = await _orders()
		var why: String = game.end_turn()
		if not why.is_empty():
			refused += 1
			print("turn %d: End turn refused: %s" % [turn, why])
			if refused > 5:
				break
		await _frames(3)
		var waited := 0
		while game.map.board != null and game.map.board.has_method("is_playing") and game.map.board.is_playing() and waited < 600:
			if game.map.board.has_method("skip_playback"):
				game.map.board.skip_playback()
			await process_frame
			waited += 1
		print("turn %d: %s" % [turn, did])
		last_turn = turn
	var winner := ""
	if game.session.is_over():
		winner = game.session.winner()
	print("RESULT faction=%s seed=%d over=%s winner=%s last_turn=%d out=%s announcements=%d refused=%d" % [me, game_seed, game.session.is_over(), winner,
		last_turn, game.session.is_out(me), panels, refused])
	game.queue_free()
	await _frames(3)
	quit(0 if refused == 0 else 1)
