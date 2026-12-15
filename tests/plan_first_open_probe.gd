extends SceneTree
## The live half of tests/test_plan_first_open.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process,
## because the runner's tests run before the scene tree is live (no layout pass). A whole game screen, a game of three on Noonfork, with
## review before sealing on: End turn opens the Chronicle's Plan, and on that first open its gold and its seal are on screen, on turn 1
## and again on turn 2. Newcomer round 10 (T2): the Plan opened half drawn, with no gold summary and no Seal button.
## It prints one PASS or FAIL line a check and a last line, "PLAN_PROBE OK" or "PLAN_PROBE FAILED n". Never touches the player's
## settings or saves (they go to a scratch folder under user://).

const SCRATCH := "user://plan_first_open_probe"
var game: GameScreen
var results := []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	GameSettings.default_path = SCRATCH.path_join("settings.cfg")
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(ok: bool, what: String) -> void:
	results.append("%s %s" % ["PASS" if ok else "FAIL", what])
	print(results.back())


func _on_screen(c: Control) -> bool:
	return c != null and c.is_visible_in_tree() and root.get_visible_rect().encloses(c.get_global_rect()) and c.size.y > 0.0


func _open_plan_and_look(turn: String) -> void:
	var page: PlanPage = game.plan_hud.page
	_check(page.get_combined_minimum_size().y < 900.0, "%s: the Plan, hidden, asks for no more than the window (%s)" % [turn, page.get_combined_minimum_size()])
	game.map.queue_recruit_at("spearmen", "")
	await _frames(2)
	game.end_turn_button.pressed.emit()
	for n in [1, 3, 10]:
		await _frames(n)
		_check(game.plan_hud.is_showing(), "%s: End turn opened the Plan" % turn)
		_check(_on_screen(page.seal_button), "%s, %d frames on: the seal is on screen: %s" % [turn, n, page.seal_button.get_global_rect()])
		_check(_on_screen(page.gold_label), "%s, %d frames on: the gold is on screen: %s" % [turn, n, page.gold_label.get_global_rect()])
		var col := game.chronicle_hud.column
		_check(col.size.y <= root.get_visible_rect().size.y + 0.5, "%s, %d frames on: the column is the window's height: %s" % [turn, n, col.size])


func _run() -> void:
	await process_frame
	var gs := GameSettings.new(SCRATCH.path_join("settings.cfg"))
	gs.set_board("2d")
	gs.save()
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	game.start_game({"players": ["kingdom", "beasts", "candlewake"], "map": "noonfork", "seed": 777, "rulers": true, "paths": true,
		"sieges": true, "fog": true, "magic": true, "independents": true, "ai": {"beasts": "normal", "candlewake": "normal"},
		"builds": {"kingdom": RulerRules.preset_build(RulerRules.balanced_preset("kingdom"))}})
	root.size = Vector2i(1600, 900)
	root.add_child(game)
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	await _frames(8)
	game.plan_hud.set_review("always")
	await _open_plan_and_look("turn 1")
	game.plan_hud.seal_from_plan()
	for i in 900:
		await process_frame
		if game.session.phase() == GameSession.Phase.ORDERS and game.session.turn_number() >= 2 and not game.handoff.visible:
			break
	await _frames(20)
	if game.plan_hud.is_showing():
		game.chronicle_hud.close()
		await _frames(2)
	await _open_plan_and_look("turn 2")
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("PLAN_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()
