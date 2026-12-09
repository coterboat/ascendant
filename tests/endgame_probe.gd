extends SceneTree
## The live half of tests/test_endgame_ui.gd (newcomer round 2). Not a test file (no "test_" prefix): the test runs it in a child
## Godot process, because the runner's tests run before the scene tree is live (no layout pass, no event routed). A real (headless)
## main loop with a whole hotseat game screen on the 3D board, driven with real clicks and keys pushed through the viewport:
##   * Merge all, clicked: the card stays open, on the merged army, and a click where March was lands on the card, not the board;
##   * the card's close button, clicked, then at once a click where the card stood: the board does nothing (no province selected,
##     the camera stays); a moment later a click there reaches the board again;
##   * a province focused from a list (the Chronicle's focus) is framed in the middle of the uncovered map at FRAME_ZOOM, and C
##     brings the camera back to the capital, framed the same way;
##   * the game is played to its end (the Crown takes Fangridge): while the last turn plays the HUD doesn't say Game over and the
##     plate of Fangridge is still the Clans'; Space skips it and shows the results; Space, Enter and a click on New game straight
##     after do nothing (no rematch, the results stay, no button focused); after the settle Tab lights Final turn report and Enter
##     opens it; a click on View the map then closes the results.
## It prints one PASS or FAIL line a check and a last line, "ENDGAME_PROBE OK" or "ENDGAME_PROBE FAILED n". Never touches the
## player's settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/endgame_probe.gd

const Kit := preload("res://tests/muster_test_kit.gd")
const SCRATCH := "user://endgame_probe"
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
	game.start_game({"players": ["kingdom", "beasts"], "seed": 4242})
	root.size = Vector2i(1600, 900)
	root.add_child(game)
	await process_frame
	var b: Board3D = game.map.board
	var t0 := Time.get_ticks_msec()
	while not b.prepared and Time.get_ticks_msec() - t0 < 120000:
		await create_timer(0.1).timeout
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	await _frames(10)
	_check(b.prepared, "the 3D board is built")
	await _merge_keeps_the_card()
	await _closed_card_swallows_the_next_click()
	await _focus_frames_the_target()
	await _the_end_is_seen()
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("ENDGAME_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()


func _muster_board() -> MusterBoard:
	var found := game.map.details.find_children("ArmiesHere", "", true, false)
	return found[0] as MusterBoard if not found.is_empty() else null


func _into_view(c: Control) -> void:
	var sc := game.map.cards.scroll
	if sc.is_ancestor_of(c):
		sc.scroll_vertical += int(c.global_position.y - sc.global_position.y) - 40
	await _frames(3)


## Turn 19: Merge all closed the card, and the next click, where March had been, hit the board.
func _merge_keeps_the_card() -> void:
	var map := game.map
	var capital := String(map.state.find_faction("kingdom").capital)
	var extra := Kit.army(game.session._state, "kingdom", capital, ["spearmen", "spearmen"])
	game.session._fog_cache.clear()
	game._set_map_for("kingdom")
	map.select_army("kingdom-1")
	await _frames(6)
	var mb := _muster_board()
	_check(mb != null and mb.rows.has(extra.id), "the army card has Armies here, with %s" % extra.id)
	if mb == null:
		return
	mb.set_partner(extra.id)
	await _frames(2)
	await _into_view(mb.merge_button)
	var at := _centre(mb.merge_button)
	var march: Control = map.cards.find_child("MarchButton", true, false)
	var march_at := _centre(march) if march != null else at
	var province := map.selected_province_id
	var goal: Dictionary = game.map.board.goal.duplicate()
	await _click(at, 6)
	_check(map.orders.orders().any(func(o): return o is MusterOrder), "a click on Merge all orders the merge")
	_check(map.cards.visible and map.cards.mode == "army", "the card stays open")
	_check(map.selected_army_id == extra.id, "on the army the fighters went to (%s)" % map.selected_army_id)
	await _click(march_at, 6)
	_check(map.selected_province_id == province, "a click where March was selects nothing else on the board (%s)" % map.selected_province_id)
	_check(map.cards.visible, "and the card is still there")
	_check(str(game.map.board.goal.get("target", "")) == str(goal.get("target", "")) or map.cards.marching,
		"the camera didn't jump away")
	while not map.orders.orders().is_empty():
		map.cancel_order(0)
	await _frames(4)


## The class: a card that closes under the pointer. The close button, then a click where the card stood.
func _closed_card_swallows_the_next_click() -> void:
	var map := game.map
	map.selected_army_id = ""
	map.select_province(String(map.state.find_faction("kingdom").capital))
	await _frames(6)
	var card := map.cards.get_global_rect()
	_check(map.cards.visible and card.has_area(), "the capital's card is open: %s" % card)
	var spot := Vector2(card.get_center().x, card.position.y + card.size.y * 0.6)
	var province := map.selected_province_id
	var goal: Dictionary = game.map.board.goal.duplicate()
	await _click(_centre(map.cards.close_button), 1)
	_check(not map.cards.visible, "the close button closes the card")
	await _click(spot, 4)
	_check(map.selected_province_id == province and not map.cards.visible, "a click straight after, where the card stood, does nothing on the board (%s)" % map.selected_province_id)
	_check(str(game.map.board.goal.get("target", "")) == str(goal.get("target", "")), "the camera stays")
	await create_timer(SelectionCards.VACATED_MS / 1000.0 + 0.2).timeout
	_check(not map.cards.swallows_click(spot), "a moment later the board takes clicks there again")


## Turn 11: focusing from a list left the target zoomed in and off to the side.
func _focus_frames_the_target() -> void:
	var map := game.map
	var b: Board3D = map.board
	var area := b.framing_area()
	_check(area.has_area(), "the board knows the uncovered map's area: %s" % area)
	for pid in ["ironspike", "westwatch"]:
		map.selected_army_id = ""
		map.focus_province(pid)
		b.wv.rig = b.goal.duplicate()
		b.wv.apply_rig()
		await _frames(2)
		var seen := b.project(b.wv.terrain.centre_of(pid) + Vector2(0, 6))
		_check(seen.distance_to(area.get_center()) < 40.0, "%s is framed in the middle of the uncovered map: at %s, the middle %s" % [pid, seen, area.get_center()])
		_check(is_equal_approx(b.zoom, Board3D.FRAME_ZOOM), "at the framing zoom (%.2f)" % b.zoom)
	b.zoom = 0.9
	map.cards.dismiss()
	await _frames(2)
	await _key(KEY_C, 3)
	b.wv.rig = b.goal.duplicate()
	b.wv.apply_rig()
	await _frames(2)
	var cap := String(map.state.find_faction("kingdom").capital)
	var seen_cap := b.project(b.wv.terrain.centre_of(cap) + Vector2(0, 6))
	_check(seen_cap.distance_to(area.get_center()) < 40.0 and is_equal_approx(b.zoom, Board3D.FRAME_ZOOM),
		"C brings the camera back to the capital, framed the same way: at %s, zoom %.2f" % [seen_cap, b.zoom])


func _order(army: String, to: String) -> void:
	game.map.select_army(army)
	game.map.select_province(to)


func _skip() -> void:
	if game.map.board.is_playing():
		game.map.board.skip_playback()


func _ready_up() -> void:
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	_skip()
	game.close_turn_report()


## The whole game to its end, then the end through real keys and clicks.
func _the_end_is_seen() -> void:
	var b: Board3D = game.map.board
	for step in [["westwatch", "bloodfen"], ["stonegate", "deepwood"], ["blackwood", "greenglade"], ["ebonpeak", "rivermarch"]]:
		_order("kingdom-1", step[0])
		game.end_turn()  # the seal itself opens the Plan first in a first game
		_ready_up()
		_order("beasts-1", step[1])
		game.end_turn()  # the seal itself opens the Plan first in a first game
		_ready_up()
		await _frames(2)
	_order("kingdom-1", "fangridge")
	game.end_turn()  # the seal itself opens the Plan first in a first game
	_ready_up()
	game.end_turn()  # the seal itself opens the Plan first in a first game
	await _frames(4)
	_check(game.session.phase() == GameSession.Phase.GAME_OVER, "the Crown takes Fangridge: the game is over")
	_check(b.is_playing(), "the last turn plays out on the board")
	_check(game.map.faction_label.text != "Game over" and not game.results_button.visible and not game.victory_screen.visible,
		"while it plays, no Game over, no Results, no results page (%s)" % game.map.faction_label.text)
	_check(b.overlay.plate_owner_seat("fangridge") == game.map.seat_order().find("beasts"), "Fangridge's plate is still the Clans'")
	var victory := game.victory_screen
	await _key(KEY_SPACE, 1)  # the first Space skips the replay
	_check(victory.visible, "Space skips the replay and the results show")
	await _key(KEY_SPACE, 2)  # the second, held over: it must not start a rematch
	await _key(KEY_ENTER, 2)
	_check(victory.visible and game.next_scene == null, "Space and Enter straight after start no rematch and leave nothing")
	var f := root.gui_get_focus_owner()
	_check(f == null or not victory.is_ancestor_of(f), "no button of the results has the focus (%s)" % f)
	await _click(_centre(victory.new_game_button), 2)
	_check(victory.visible and game.next_scene == null, "a click on New game in the first moment does nothing either")
	await create_timer(VictoryScreen.KEY_SETTLE + 0.2).timeout
	await _key(KEY_SPACE, 2)
	_check(victory.visible and game.next_scene == null, "later, Space with no button lit still leaves the results alone")
	await _key(KEY_TAB, 2)
	f = root.gui_get_focus_owner()
	_check(f != null and f.name == "FinalReportButton", "Tab lights Final turn report (%s)" % (f.name if f else "nothing"))
	await _key(KEY_ENTER, 3)
	_check(game.report_overlay.visible, "and Enter opens the final turn report")
	game.close_turn_report()
	await _frames(2)
	var view: Button = victory.find_child("ViewMapButton", true, false)
	await _click(_centre(view), 3)
	_check(not victory.visible and game.results_button.visible, "a click on View the map leaves the results for the map, Results beside it")
	_check(b.overlay.plate_owner_seat("fangridge") == game.map.seat_order().find("kingdom"), "and Fangridge's plate is the Crown's now")
