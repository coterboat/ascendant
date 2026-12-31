extends SceneTree
## 12-31: the open plains as they stand on the board, the whole land and one of them close to. Windowed only.
##   $GODOT --path . --resolution 1600x900 -s res://tools/shots/plains_shots.gd -- --out=DIR [--map=highnoon] [--fog] [--wake: only the Candlewake's land]
var out := ""
var map_id := "highnoon"
var game: GameScreen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--map="):
			map_id = a.trim_prefix("--map=")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run()


func _shot(name: String) -> void:
	RenderingServer.render_loop_enabled = false
	await create_timer(2.0).timeout
	for i in 40:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": ["kingdom", "beasts", "candlewake"], "seed": 7, "map": map_id, "ai": {"beasts": "normal", "candlewake": "normal"}, "rulers": true,
		"paths": true, "magic": true, "sieges": true, "independents": true, "fog": OS.get_cmdline_user_args().has("--fog"), "builds": {}})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	if not OS.get_cmdline_user_args().has("--wake"):
		await _shot("land")
	var s: GameState = game.session._state
	var p: Province = s.provinces.filter(func(q): return q.terrain == "plains" and not q.is_capital)[0]
	game.map.board.zoom = 0.75
	game.map.board.focus_on(p.id, true)
	if not OS.get_cmdline_user_args().has("--wake"):
		await _shot("near")
	game.map.board.focus_on(s.find_faction("candlewake").capital, true)
	await _shot("wake")
	quit()
