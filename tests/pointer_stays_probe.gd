extends SceneTree
## The live half of tests/test_pointer_stays.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process,
## because the runner's tests run before the scene tree is live (no layout pass, no event routed). A real (headless) main loop
## with a whole game screen in the game a new player gets (paths, magic, rulers, fog), driven with real clicks pushed through the
## viewport. Newcomer playtest (12-09): buttons a player clicks moved under the pointer between two clicks.
##   * the research panel's Close stays put after a pick on the path and on the Magic tab, and across the tabs (turns 13, 16);
## It prints one PASS or FAIL line a check and a last line, "POINTER_PROBE OK" or "POINTER_PROBE FAILED n". Never touches the
## player's settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/pointer_stays_probe.gd

const SCRATCH := "user://pointer_stays_probe"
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


func _click(p: Vector2) -> void:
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
	await _frames(4)


func _centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _check(ok: bool, what: String) -> void:
	results.append("%s %s" % ["PASS" if ok else "FAIL", what])
	print(results.back())


func _same(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) < 1.0 and a.size.distance_to(b.size) < 1.0


func _run() -> void:
	await process_frame
	var gs := GameSettings.new(SCRATCH.path_join("settings.cfg"))
	gs.set_board("2d")
	gs.save()
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	game.start_game({"players": ["kingdom", "beasts"], "seed": 777, "rulers": true, "paths": true, "sieges": true, "fog": true, "magic": true,
		"independents": true, "ai": {"beasts": "normal"},
		"builds": {"kingdom": RulerRules.preset_build(RulerRules.balanced_preset("kingdom")), "beasts": BuildScreen.computer_build("beasts", 777, 1)}})
	root.size = Vector2i(1600, 900)
	root.add_child(game)
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	await _frames(8)
	await _research_close_stays()
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("POINTER_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()


## Turns 13 and 16: a pick made the panel taller than the window, PanelFit shrank it and Close moved.
func _research_close_stays() -> void:
	var hud := game.research_hud
	await _click(_centre(hud.chip))
	await _frames(4)
	var panel := hud.panel
	_check(panel != null and panel.visible, "the research chip opens the panel")
	var close := panel.close_button.get_global_rect()
	for step in [["path", panel.own_tab], ["magic", panel.magic_tab]]:
		await _click(_centre(step[1]))
		await _frames(4)
		_check(_same(panel.close_button.get_global_rect(), close), "Close stays put on the %s tab: %s, was %s" % [step[0], panel.close_button.get_global_rect(), close])
		var pick: Button = null
		for nid in panel.buttons:
			var b := panel.buttons[nid] as Button
			if b.is_visible_in_tree() and not b.disabled:
				pick = b
				break
		_check(pick != null, "a Research this button on the %s tab" % step[0])
		if pick == null:
			continue
		await _click(_centre(pick))
		await _frames(4)
		_check(not panel.status_label.text.is_empty(), "the pick's order line shows: %s" % panel.status_label.text.left(60))
		_check(_same(panel.close_button.get_global_rect(), close), "Close stays put after a pick on the %s tab: %s, was %s" % [step[0], panel.close_button.get_global_rect(), close])
	await _click(_centre(panel.close_button))
	_check(not panel.visible, "a click where Close was closes the panel")

