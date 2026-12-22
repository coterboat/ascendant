extends SceneTree
## 12-22 (docs/cloud-run-1222-harvest.md): the Plan page on a staged turn 12 (20 fighters standing among 12 dead, 14 more at home, two
## Hundred-Wicks ordered), under the plain Procession and under the one whose price grows. Staged, not a game as played. Dev tool only.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/shots/harvest_dear_shot.gd -- --out=DIR
const WAKE := "candlewake"
const CROWN := "kingdom"
const FIELD := "deepwood"
const GOLD := 75


func _initialize() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	root.gui_disable_input = true
	_run(out)


func _put(s: GameState, at: String, n: int) -> void:
	var a := Army.new()
	a.id = s.new_army_id(WAKE)
	a.owner = WAKE
	a.location = at
	a.flame = 3
	for i in n:
		a.units.append(Unit.new(TurnResolver.recruitable_type(s.find_faction(WAKE), ["hundred_wick", "wickwardens", "gleaners"][i % 3]), WAKE))
	s.armies.append(a)


func _run(out: String) -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	for rule in ["procession", "procession_dear"]:
		var game: GameScreen = load("res://ui/game_screen.tscn").instantiate()
		root.add_child(game)
		game.start_game({"players": [WAKE, CROWN], "seed": 7, "ai": {CROWN: "normal"}, "rulers": true, "sieges": true, "harvest": rule,
			"builds": {WAKE: "the_long_procession", CROWN: "warrior_king"}})
		while not BattleStage3D.land_ready():
			await process_frame
		var s: GameState = game.session._state
		s.current_turn = 11
		s.armies.assign(s.armies.filter(func(a): return a.owner != WAKE or a.ruler != null))
		for a in s.armies:
			if a.owner == WAKE:
				a.location = FIELD
		s.find_province(FIELD).owner = WAKE
		_put(s, FIELD, 10)
		_put(s, FIELD, 9)
		_put(s, s.find_faction(WAKE).capital, 14)
		s.dead[FIELD] = {"count": 12, "until": MarkRules.end_clock(s) + 2}
		s.find_faction(WAKE).gold = GOLD
		game._show_current_player()
		await create_timer(1.0).timeout
		for i in 2:
			print("recruit: ", game.map.orders.queue_recruit("hundred_wick"))
		game.plan_hud.open_plan()
		await create_timer(3.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("plan_%s.png" % rule))
		var plan := PlanModel.build(game.map.orders, s, WAKE, 11)
		print(rule, " | ", String(plan.gold).replace("\n", " "))
		var r := TurnResolver.resolve(s, {WAKE: game.map.orders.orders()}, 5)
		print(rule, " | ", r.events.filter(func(e): return String(e.type) == "harvest").map(func(e): return e.text))
		game.queue_free()
		await process_frame
	quit()
