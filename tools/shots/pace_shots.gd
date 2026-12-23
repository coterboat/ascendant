extends SceneTree
## 12-22 (docs/cloud-run-1222-pace.md): the pace of play on screen. Dev tool only.
##   xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/shots/pace_shots.gd -- --out=DIR
## Writes DIR/1_new_game.png (the pace picker on the new game screen), DIR/2_research_<pace>.png (the research panel on turn 1 of a
## Crown game at each pace) and DIR/3_codex_<pace>.png (the Codex's fort page).
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _run() -> void:
	GameSettings.default_path = out.path_join("settings.cfg")
	root.gui_disable_input = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var ng := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	root.add_child(ng)
	await _frames(10)
	ng.set_map("noonfork")
	await _shot("1_new_game")
	ng.pace_picker.show_popup()
	await _shot("1_new_game_open")
	ng.free()
	for pace in PaceData.ORDER:
		var config := {"players": ["kingdom", "beasts"], "seed": 7, "ai": {"beasts": "normal"}, "pace": pace,
			"builds": {"kingdom": RulerRules.preset_build(RulerRules.balanced_preset("kingdom")),
				"beasts": RulerRules.preset_build(RulerRules.balanced_preset("beasts"))}}
		config.merge(NewGameScreen.default_systems())
		var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
		root.add_child(game)
		game.start_game(config)
		await _frames(30)
		_open_research(game)
		await _shot("2_research_%s" % pace)
		if game.research_hud != null and game.research_hud.panel != null:
			game.research_hud.panel.close()
		game.open_codex("recruit_at_forts")
		await _shot("3_codex_%s" % pace)
		game.free()
		await _frames(3)
	quit(0)


func _open_research(game: GameScreen) -> void:
	if game.research_hud != null:
		game.research_hud.open_panel()
