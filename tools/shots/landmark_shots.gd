extends SceneTree
## 12-30: the landmarks as a new game has them, on the real game screen: the whole land with their pictures on the plates, the Counting Stones close to
## with their card, a Barrowfield's card, and the seven hired commanders with figures of their own, a people at a time. Staged. Windowed only.
##   $GODOT --path . --resolution 1600x900 -s res://tools/shots/landmark_shots.gd -- --out=DIR [--only=land,stones,barrow,hires]
const THREE := ["kingdom", "beasts", "candlewake"]
const HIRES := {"kingdom": ["banneret", "lord_marshal", "sunstone_magister"], "beasts": ["packmother", "briar_seer"], "candlewake": ["pallbearer", "vigil_keeper"]}

var out := ""
var only := ["land", "stones", "barrow", "hires"]
var game: GameScreen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings_%s.cfg" % only[0])
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run()


func _shot(name: String) -> void:
	RenderingServer.render_loop_enabled = false  # nothing is drawn while the camera settles: a software renderer is slow
	await create_timer(2.5).timeout
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": THREE, "seed": 7, "map": "highnoon", "ai": {"beasts": "normal", "candlewake": "normal"}, "rulers": true, "paths": true,
		"magic": true, "sieges": true, "independents": true, "neutrals": NewGameScreen.NEUTRALS_DEFAULT, "fog": false, "land_win": true, "officers": true,
		"led_march": true, "livelihoods": "on", "builds": {}})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	var s: GameState = game.session._state
	var board = game.map.board
	if only.has("land"):
		await _shot("land")
	for pair in [["stones", "counting_stones"], ["barrow", "barrowfield"]]:
		if only.has(pair[0]):
			var p: Province = s.provinces.filter(func(q): return q.landmark == pair[1])[0]
			game.map.select_province(p.id)
			board.zoom = 0.75
			board.focus_on(p.id, true)
			await _shot(pair[0])
	if only.has("hires"):
		for fid in THREE:
			var types := OfficerRules.make_types(fid, true)
			var army: Army = s.armies.filter(func(a): return a.owner == fid)[0]
			var lands := s.provinces.filter(func(q): return q.terrain == "plains" and not q.is_capital)
			var n := 0
			for id in HIRES[fid]:
				var type = types.filter(func(t): return String(t.id) == id)[0]
				var a := Army.new()
				a.id = "%s-shot-%d" % [fid, n]
				a.owner = fid
				a.location = lands[n].id if n < lands.size() else army.location
				a.commander = Unit.new(type, fid)
				for k in 3:
					a.units.append(Unit.new(army.units[0].type, fid))
				s.armies = s.armies.filter(func(b): return b.location != a.location)
				s.armies.append(a)
				lands[n].owner = fid
				game.session._fog_cache.clear()
				game.map.set_state(game.session.state_for("kingdom"), "kingdom")
				board.zoom = 0.9
				board.focus_on(a.location, true)
				await _shot("hire_%s" % id)
				n += 1
	quit()
