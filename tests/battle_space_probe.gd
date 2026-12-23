extends SceneTree
## The live half of tests/test_battle_space.gd (newcomer round 4). Not a test file (no "test_" prefix): the test runs it in a
## child Godot process, because the runner's tests run before the scene tree is live (no layout pass, no event routed). A real
## (headless) main loop with a whole game screen on the 3D board, loaded from the round's turn-12 save
## (tests/fixtures/newcomer4_turn12_save.json); the Clans storm Crownkeep and win, and then, through real clicks and keys:
##   * the results show; a click on Final turn report opens it; a click on "Watch ... battles" opens the storm, playing (playtest note 6, 12-22: Watch plays by itself);
##   * Space pauses the playback (in round 4 it did nothing: the click had left the keyboard focus on the report's Watch button, under
##     the battle, and Space pressed that button again, which only opened the same battle again, paused);
##   * Space again plays it.
## It prints one PASS or FAIL line a check and a last line, "SPACE_PROBE OK" or "SPACE_PROBE FAILED n". Never touches the
## player's settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/battle_space_probe.gd

const SAVE := "res://tests/fixtures/newcomer4_turn12_save.json"
const SCRATCH := "user://battle_space_probe"
var game: GameScreen
var results := []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	GameSettings.default_path = SCRATCH.path_join("settings.cfg")
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _motion(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m, true)


func _click(p: Vector2, wait: int = 4) -> void:
	_motion(p)
	await _frames(1)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = p
	press.global_position = p
	root.push_input(press, true)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)
	await _frames(wait)


func _key(code: Key, wait: int = 2) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = true
	Input.parse_input_event(k)
	await _frames(1)
	var up := k.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(wait)


func _centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _check(ok: bool, what: String) -> void:
	results.append("%s %s" % ["PASS" if ok else "FAIL", what])
	print(results.back())


func _run() -> void:
	await process_frame
	while Board3D._task >= 0 and not WorkerThreadPool.is_task_completed(Board3D._task):
		await process_frame
	Board3D.terrain_now()
	var gs := GameSettings.new(SCRATCH.path_join("settings.cfg"))
	gs.set_board("3d")
	gs.save()
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	root.size = Vector2i(1600, 900)
	root.add_child(game)
	await process_frame
	var save = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(save is Dictionary and game.load_game(save) == "", "the turn-12 save loads")
	var b: Board3D = game.map.board
	var t0 := Time.get_ticks_msec()
	while not b.prepared and Time.get_ticks_msec() - t0 < 120000:
		await create_timer(0.1).timeout
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	game.close_turn_report()
	await _frames(6)
	for army in ["beasts-5", "beasts-2"]:
		game.session.queue_move(army, "crownkeep")
	game.session.queue_storm("crownkeep")
	game.end_turn()
	await _frames(4)
	_check(game.session.phase() == GameSession.Phase.GAME_OVER, "the storm takes Crownkeep: the game is over")
	if game.map.board.is_playing():
		game.map.board.skip_playback()
	await _frames(4)
	var victory := game.victory_screen
	t0 = Time.get_ticks_msec()
	while not victory.visible and Time.get_ticks_msec() - t0 < 20000:
		await create_timer(0.1).timeout
	_check(victory.visible, "the results show")
	await create_timer(VictoryScreen.KEY_SETTLE + 0.3).timeout
	var final_report: Button = victory.find_child("FinalReportButton", true, false)
	await _click(_centre(final_report), 4)
	_check(game.report_overlay.visible, "a click on Final turn report opens it")
	var watch := game.report_panel.watch_battles_button
	_check(watch.visible and not watch.disabled, "it has %s" % watch.text)
	await _click(_centre(watch), 8)
	var host := game.battle_host
	_check(host.visible and host.view != null, "a click on it opens the battle (%s)" % host.view_kind)
	if host.view == null:
		return _finish()
	var view: BattleSimpleView = host.view
	await _frames(10)
	var player := view.player
	_check(player != null and player.is_playing(), "playing from the start")
	var focus := root.gui_get_focus_owner()
	_check(focus == null or host.is_ancestor_of(focus), "nothing under the battle has the keyboard (%s)" % focus)
	await _key(KEY_SPACE, 4)
	_check(view.player == player, "Space didn't open the battle again")
	_check(view.player != null and not view.player.is_playing(), "Space pauses the playback")
	await _key(KEY_SPACE, 4)
	_check(view.player != null and view.player.is_playing(), "Space again plays it")
	_finish()


func _finish() -> void:
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("SPACE_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()
