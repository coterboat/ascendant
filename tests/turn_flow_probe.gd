extends SceneTree
## The live half of tests/test_turn_flow.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process, because the
## runner's tests run before the scene tree is live (no layout pass, no event routed). A real (headless) main loop with a whole game screen
## on the 3D board at 1600x900, loaded from newcomer round 5's autosaves (tests/fixtures/saves/newcomer5_turn22.json: the Crown's
## capital besieged, with the Clans' host at its walls), pressed with real keys and clicks.
## Newcomer round 5:
##   * turn 22 ends: the "Danger at Crownkeep" notice (newer than anything else open) closes on one Esc, with a Chronicle that opened by
##     itself;
##   * Esc walks a stack of open things, one a press, newest and topmost first: the codex over the research panel, the research panel, the
##     notice, the card, the lens, then (nothing left) the menu, and Esc closes the menu;
## It prints one PASS or FAIL line a check and a last line, "TURN_FLOW_PROBE OK" or "TURN_FLOW_PROBE FAILED n". Never touches the
## player's settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/turn_flow_probe.gd

const SCRATCH := "user://turn_flow_probe"
const SAVE22 := "res://tests/fixtures/saves/newcomer5_turn22.json"
var game: GameScreen
var results := []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	GameSettings.default_path = SCRATCH.path_join("settings.cfg")
	GameSettings.mark_hint_seen(GameSettings.HINT_FIRST_GAME)
	GameSettings.mark_hint_seen("fog")
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(code: Key) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = true
	Input.parse_input_event(k)
	await _frames(3)
	var up := k.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(6)


func _motion(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m, true)


func _click(p: Vector2) -> void:
	_motion(p)
	await _frames(2)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = p
	press.global_position = p
	root.push_input(press, true)
	await _frames(2)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)
	await _frames(4)


func _check(ok: bool, what: String) -> void:
	results.append("%s %s" % ["PASS" if ok else "FAIL", what])
	print(results.back())


func _load(path: String) -> Board3D:
	if game != null:
		game.queue_free()
		await _frames(4)
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	root.add_child(game)
	await _frames(2)
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(game.load_game(save).is_empty(), "%s loads" % path.get_file())
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	var b: Board3D = game.map.board
	var t0 := Time.get_ticks_msec()
	while not b.prepared and Time.get_ticks_msec() - t0 < 120000:
		await create_timer(0.1).timeout
	await _frames(20)
	await _wait_playback(b)  # a loaded game plays its last turn first
	game._on_notice_ok()  # "Game loaded"
	if game.chronicle_hud.is_open():
		game.chronicle_hud.close()
	await _frames(10)  # the Table lays out again without the column
	return b


func _wait_playback(b: Board3D) -> void:
	var t0 := Time.get_ticks_msec()
	while b.is_playing() and Time.get_ticks_msec() - t0 < 240000:
		await create_timer(0.2).timeout
	await _frames(60)


func _run() -> void:
	var gs := GameSettings.new(SCRATCH.path_join("settings.cfg"))
	gs.set_board("3d")
	gs.save()
	root.size = Vector2i(1600, 900)
	await _turn_22()
	await _esc_stack()
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("TURN_FLOW_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	if game != null:
		game.queue_free()
	await _frames(4)
	quit()


## Turn 22 ends; the turn start's news, after the playback; one Esc clears it.
func _turn_22() -> void:
	var b := await _load(SAVE22)
	var g := game
	g.end_turn()
	await _frames(20)
	_check(g.session.turn_number() == 23, "turn 22 ends: turn %d" % g.session.turn_number())
	await _wait_playback(b)
	_check(g.turn_notice_up() and g.notice_title.text.contains("Danger"), "after it, the turn's notice: %s" % g.notice_title.text)
	if g.chronicle_hud.is_open():
		_check(g.chronicle_opened_by_itself(), "a Chronicle open now opened by itself")
	await _key(KEY_ESCAPE)
	_check(not g.notice_panel.visible and not g.chronicle_hud.is_open(), "one Esc clears the notice (and a Chronicle the turn opened)")
	_check(g.map.cards.visible, "the capital's card stays for the next Esc")


## Esc down a stack of open things: the notice again, a lens, Research, the codex over it; then the menu.
func _esc_stack() -> void:
	var g := game
	g._add_notice("Danger at Crownkeep", "An army of the Clans could take Crownkeep.")
	await _frames(4)
	await _key(KEY_1)
	var lens: String = g.map.lens_host.active_id()
	_check(not lens.is_empty(), "key 1 turns a lens on: %s" % lens)
	await _click(g.research_hud.chip.get_global_rect().get_center())
	_check(g.research_hud.panel != null and g.research_hud.panel.visible, "a click on Research opens its panel")
	g.open_codex("ritual")
	await _frames(6)
	_check(g.codex.visible, "the codex opens over it")
	var closed := []
	var note := func(layer): closed.append(layer)
	g.map.ui_cancel.cancelled.connect(note)
	await _key(KEY_ESCAPE)
	_check(not g.codex.visible and g.research_hud.panel.visible, "Esc 1 closes the codex only")
	await _key(KEY_ESCAPE)
	_check(not g.research_hud.panel.visible and g.notice_panel.visible, "Esc 2 closes Research; the notice stays")
	await _key(KEY_ESCAPE)
	_check(not g.notice_panel.visible and g.map.cards.visible, "Esc 3 closes the notice; the card stays")
	await _key(KEY_ESCAPE)
	_check(not g.map.cards.visible and not g.map.lens_host.active_id().is_empty(), "Esc 4 closes the card; the lens stays")
	await _key(KEY_ESCAPE)
	_check(g.map.lens_host.active_id().is_empty() and not g.menu_overlay.visible, "Esc 5 turns the lens off; no menu yet")
	await _key(KEY_ESCAPE)
	_check(g.menu_overlay.visible, "Esc 6, with nothing open, opens the menu")
	await _key(KEY_ESCAPE)
	_check(not g.menu_overlay.visible, "and Esc closes it")
	g.map.ui_cancel.cancelled.disconnect(note)
	var after_modals := closed.filter(func(l): return l != "modal")
	_check(after_modals.slice(0, 4) == ["chronicle", "card", "lens", "menu"], "one layer a press, topmost first: %s" % [closed])
