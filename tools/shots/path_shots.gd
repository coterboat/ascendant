extends SceneTree
## 12-22 (docs/cloud-run-1222-announce.md): the research screen of one faction, for the before-and-after pictures of the path art and
## the text cut. A fresh game, the first tier I node being researched and the second queued, so the cards show their states. It uses
## only what the screen had before the change too, so the same script takes the "before" on an older checkout. Dev tool only.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/shots/path_shots.gd -- --out=DIR --faction=kingdom --tag=after
var out := ""
var faction := "kingdom"
var tag := "after"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--faction="):
			faction = a.trim_prefix("--faction=")
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog", GameScreen.FIRST_WATCH_HINT]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run()


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	var game: GameScreen = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	var other := "beasts" if faction != "beasts" else "kingdom"
	game.start_game({"players": [faction, other], "seed": 7, "ai": {other: "easy"}, "rulers": true, "paths": true, "sieges": true})
	while not BattleStage3D.land_ready():
		await process_frame
	await create_timer(1.0).timeout
	game.dismiss_turn_start()
	var hud := game.research_hud
	hud.open_panel()
	var first := []
	for nid in AscensionRules.node_ids(faction):
		if AscensionRules.is_ordinary(nid) and (AscensionRules.node_data(nid).requires as Array).is_empty():
			first.append(nid)
	hud.panel.buttons[first[0]].pressed.emit()
	if hud.has_method("queue_plan"):
		hud.queue_plan([first[0], first[1]])
	await create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [faction, tag]))
	print("shot %s_%s" % [faction, tag])
	quit()
