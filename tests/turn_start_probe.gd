extends SceneTree
## The live half of tests/test_turn_start.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process, because
## the runner's tests run before the scene tree is live (no layout pass, no event routed). A real (headless) main loop with a whole
## game screen on the 3D board at 1280x720, pressed with real keys. Newcomer round 3: after every turn the player dismissed the
## "Province lost" notice, closed the Chronicle, zoomed back out and found their armies again (4-5 clicks before they could play).
##   * a turn that takes a province of the player's: the notice and the Chronicle (opened by itself) are up; one Esc closes both, and
##     the camera is back where the player had it before the turn (not left on the action);
##   * the notice's OK says its key and stays in one place, whatever the notice says (one line or a stack of them);
##   * Space closes a turn-start notice and a Chronicle that opened by itself, too;
##   * a Chronicle the player opened stays for its own Esc; the notice then goes on the next, before the card.
## It prints one PASS or FAIL line a check and a last line, "TURN_START_PROBE OK" or "TURN_START_PROBE FAILED n". Never touches the
## player's settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/turn_start_probe.gd

const CROWN := "kingdom"
const CLANS := "beasts"
const SCRATCH := "user://turn_start_probe"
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


func _check(ok: bool, what: String) -> void:
	results.append("%s %s" % ["PASS" if ok else "FAIL", what])
	print(results.back())


func _same(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) < 1.0 and a.size.distance_to(b.size) < 1.0


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var c := GameState.with_sieges(21, {}, {"rulers": true})
	var clan: Army = null
	var target := ""
	for army in c.armies:
		if army.owner != CLANS or not target.is_empty():
			continue
		for nid in c.find_province(army.location).neighbors:
			var p := c.find_province(String(nid))
			var empty := c.armies.all(func(x): return x.location != p.id)
			var cap := c.factions.any(func(f): return f.capital == p.id)
			if empty and not cap and target.is_empty() and not p.has_fort:
				p.owner = CROWN
				clan = army
				target = p.id
	var g: GameScreen = load("res://ui/game_screen.tscn").instantiate()
	g.autosave_enabled = false
	g.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	root.add_child(g)
	await _frames(2)
	g.load_game(SaveGame.make(GameSession.new(c, [CROWN, CLANS], 21, null, {}), {}, SaveGame.MANUAL, "Probe", 0))
	if g.handoff.visible:
		g.handoff.ready_button.pressed.emit()
	var b = g.map.board
	var t0 := Time.get_ticks_msec()
	while not b.prepared and Time.get_ticks_msec() - t0 < 120000:
		await create_timer(0.1).timeout
	await _frames(20)
	g.dismiss_turn_start()
	g._on_notice_ok()  # "Game loaded"
	# the player's own framing: zoomed in a little on their capital
	b.focus_capital()
	await _frames(60)
	var framing: Dictionary = b.goal.duplicate()
	var zoom: float = b.zoom
	g.end_turn()
	await _frames(4)
	if g.handoff.visible:
		g.handoff.ready_button.pressed.emit()
	await _frames(10)
	g.session.queue_move(clan.id, target)
	g.end_turn()
	await _frames(4)
	if g.handoff.visible:
		g.handoff.ready_button.pressed.emit()
	t0 = Time.get_ticks_msec()
	await _frames(20)
	_check(b.is_playing(), "the turn plays out on the board")
	_check(not g.notice_panel.visible, "newcomer round 5: no notice while it plays (it would give the ending away): %s" % g.notice_title.text)
	while b.is_playing() and Time.get_ticks_msec() - t0 < 240000:
		await create_timer(0.2).timeout
	await _frames(60)
	_check(g.turn_notice_up() and g.notice_title.text.contains("lost"), "the turn's notice says the province was lost: %s" % g.notice_title.text)
	_check(g.chronicle_opened_by_itself(), "the Chronicle opened by itself")
	_check(g.notice_ok.text.contains("Esc"), "the notice's OK says its key: %s" % g.notice_ok.text)
	var ok_spot: Rect2 = g.notice_ok.get_global_rect()
	await _key(KEY_ESCAPE)
	_check(not g.notice_panel.visible and not g.chronicle_hud.is_open(), "one Esc closes the notice and the Chronicle together")
	_check(g.map.cards.visible, "and leaves the card for the next Esc")
	await _frames(90)
	_check(is_equal_approx(b.zoom, zoom) and (b.goal.target as Vector3).distance_to(framing.target as Vector3) < 0.5,
		"the camera is back where the player had it (zoom %.2f, was %.2f; %s, was %s)" % [b.zoom, zoom, b.goal.target, framing.target])
	# Space, with a stack of notices (the OK stays put) and a Chronicle that opened by itself
	g.chronicle_hud.open()
	g.chronicle_hud.opened_by_itself = true
	g._add_notice("Danger at Crownkeep", "An army of the Clans next to Crownkeep could take it: likely loss. Move armies in or out before you end the turn.")
	g._add_notice("Research went on by itself", "Your research carried on with the next study on its own. Open Research to choose another.")
	await _frames(10)
	_check(_same(g.notice_ok.get_global_rect(), ok_spot), "the OK is in the same place on a stack of notices: %s, was %s" % [g.notice_ok.get_global_rect(), ok_spot])
	await _key(KEY_SPACE)
	_check(not g.notice_panel.visible and not g.chronicle_hud.is_open(), "Space closes the notice and the Chronicle together")
	# newcomer round 5: Esc closes the newest first. A notice that came up over a Chronicle the player had open closes first (turn 23: the
	# Chronicle left open from the Plan closed, and "Danger at Crownkeep" stayed)...
	g.chronicle_hud.open()
	await _frames(2)
	g._add_notice("Danger at Crownkeep", "An army of the Clans next to Crownkeep could take it.")
	await _frames(10)
	await _key(KEY_ESCAPE)
	_check(not g.notice_panel.visible and g.chronicle_hud.is_open(), "a notice newer than the Chronicle the player opened closes first")
	await _key(KEY_ESCAPE)
	_check(not g.chronicle_hud.is_open() and g.map.cards.visible, "the next Esc closes the Chronicle, before the card")
	# ...and a Chronicle the player opens over the notice closes first, the notice on the next Esc, before the card
	g._add_notice("Danger at Crownkeep", "An army of the Clans next to Crownkeep could take it.")
	await _frames(2)
	g.chronicle_hud.open()
	await _frames(10)
	await _key(KEY_ESCAPE)
	_check(not g.chronicle_hud.is_open() and g.notice_panel.visible, "a Chronicle the player opened over the notice closes on its own Esc; the notice stays")
	await _key(KEY_ESCAPE)
	_check(not g.notice_panel.visible and g.map.cards.visible, "the next Esc closes the notice, before the card")
	# any notice closes on Esc, not only the turn start's (Game saved, Game loaded)
	g.show_notice("Game saved", "Saved as \"Probe\".")
	await _frames(4)
	_check(g.notice_ok.text.contains("Esc"), "Game saved's OK says its key too: %s" % g.notice_ok.text)
	await _key(KEY_ESCAPE)
	_check(not g.notice_panel.visible and not g.menu_overlay.visible and g.map.cards.visible, "Esc closes Game saved, and opens no menu")
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("TURN_START_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	g.queue_free()
	await _frames(4)
	quit()
