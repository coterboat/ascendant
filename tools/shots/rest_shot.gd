extends SceneTree
## 12-23 (docs/cloud-run-1222-harvest.md, Rest): the army card of a wounded army resting in a fort, resting on open land, and ordered to march.
## Staged, not a game as played. Dev tool only.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/shots/rest_shot.gd -- --out=DIR
const CROWN := "kingdom"
const CLANS := "beasts"


func _initialize() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	for h in [GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	root.gui_disable_input = true
	_run(out)


func _run(out: String) -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	var game: GameScreen = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": [CROWN, CLANS], "seed": 7, "ai": {CLANS: "normal"}, "rulers": true, "sieges": true, "healing": MendData.default_rules(),
		"builds": {CROWN: "warrior_king", CLANS: "clan_moot"}})
	while not BattleStage3D.land_ready():
		await process_frame
	var s: GameState = game.session._state
	s.armies.assign(s.armies.filter(func(a): return a.owner != CROWN or a.ruler != null))
	var open: String = s.find_province("highcrag").id
	s.find_province(open).owner = CROWN
	var ids := {}
	for at in [s.find_faction(CROWN).capital, open]:
		var a := Army.new()
		a.id = s.new_army_id(CROWN)
		a.owner = CROWN
		a.location = at
		for t in ["knights", "knights", "spearmen", "spearmen", "crossbowmen", "spearmen"]:
			var u := Unit.new(TurnResolver.recruitable_type(s.find_faction(CROWN), t), CROWN)
			u.current_hp = maxi(1, u.type.hp / 4)
			a.units.append(u)
		s.armies.append(a)
		ids[at] = a.id
	game._show_current_player()
	await create_timer(1.0).timeout
	for shot in [["fort", ids[s.find_faction(CROWN).capital]], ["open", ids[open]], ["march", ids[open]]]:
		if shot[0] == "march":
			print("march: ", game.map.orders.queue_move(shot[1], s.find_province(open).neighbors[0]))
		game.map.select_army(shot[1])
		await create_timer(2.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("rest_%s.png" % shot[0]))
		var f := MendRules.forecast_army(s, CROWN, shot[1], game.map.orders.orders())
		print(shot[0], " | ", f.total, " | ", f.why)
	quit()
