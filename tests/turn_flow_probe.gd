extends SceneTree
## The live half of tests/test_turn_flow.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process, because the
## runner's tests run before the scene tree is live (no layout pass, no event routed). A real (headless) main loop with a whole game screen
## on the 3D board at 1600x900, loaded from newcomer round 5's autosaves (tests/fixtures/saves/newcomer5_turn22.json and _turn23.json: the
## Crown's capital besieged, then breached, with the Clans' host at its walls), pressed with real keys and clicks.
## Newcomer round 5:
##   * turn 22 sealed through the Plan: the Plan's seal closes the Chronicle, and no notice or card shows while the turn plays out; after it
##     (since ticket 15 the Clans lift the siege that turn) no notice comes, the capital's card does, and one Esc closes it, with a Chronicle
##     that opened by itself;
##   * Esc walks a stack of open things, one a press, newest and topmost first: the codex over the research panel, the research panel, the
##     notice, the card, the lens, then (nothing left) the menu, and Esc closes the menu;
##   * with the menu open, a click on the Research button closes the menu and opens Research (turn 19: "the first click did nothing");
##     Menu right after the Chronicle closed (where its x was) takes no click;
##   * Far Sight's Cast stays where it was when a target with a longer forecast is picked (turn 4: Cast "needed two clicks");
##   * turn 23 playing out: the capital's plate shows the turn's start, not "re-forms in 4 turns" before the storm has played; and the
##     movement phase lasts no more than Armies.MOVE_CAP at 1x.
## It prints one PASS or FAIL line a check and a last line, "TURN_FLOW_PROBE OK" or "TURN_FLOW_PROBE FAILED n". Never touches the
## player's settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/turn_flow_probe.gd

const SCRATCH := "user://turn_flow_probe"
const SAVE22 := "res://tests/fixtures/saves/newcomer5_turn22.json"
const SAVE23 := "res://tests/fixtures/saves/newcomer5_turn23.json"
const Armies := preload("res://world3d/armies.gd")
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
	await _menu_clicks()
	await _cast_stays()
	await _turn_23()
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("TURN_FLOW_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	if game != null:
		game.queue_free()
	await _frames(4)
	quit()


## Turn 22 sealed through the Plan; the turn start's news, after the playback; one Esc clears it.
func _turn_22() -> void:
	var b := await _load(SAVE22)
	var g := game
	g.plan_hud.set_review("always")
	await _click(g.end_turn_button.get_global_rect().get_center())
	await _frames(6)
	_check(g.plan_hud.is_showing(), "End turn opens the Plan (review before sealing)")
	await _click((g.plan_hud.page.seal_button as Control).get_global_rect().get_center())
	await _frames(20)
	_check(g.session.turn_number() == 23, "the Plan's seal ends the turn: turn %d" % g.session.turn_number())
	_check(b.is_playing(), "turn 22 plays out on the board")
	_check(not g.chronicle_hud.is_open(), "the Plan's seal closed the Chronicle: the turn plays on the whole board")
	_check(not g.notice_panel.visible, "no notice while it plays: %s" % g.notice_title.text)
	_check(not g.map.cards.visible, "and no card (the capital's read \"Walls 0 of 9\" while the board stood the turn's start)")
	await _wait_playback(b)
	# Ticket 15 (the owner's ruling, 2026-12-11) moved this replayed game at turn 13: the Crown's relief of Crownkeep now fights beside
	# the garrison and lives, so by turn 22 the capital holds about 53 behind its walls and the Clans' host leaves them for Highcrag. The
	# siege is lifted and no Danger notice comes: the capital's card comes up after the playback. 12-21: over it, the one notice that they
	# can be back in two turns (ThreatWatch), which no one said before.
	var st: GameState = g.session.state_for(g.session.current_player())
	_check(not SiegeRules.is_besieged(st, "crownkeep"), "after it, the siege of Crownkeep is lifted (the Clans left its walls)")
	_check(g.notice_up() and g.notice_title.text.contains("can reach Crownkeep in 2 turns"), "the one notice says they can be back: %s" % g.notice_title.text)
	if g.chronicle_hud.is_open():
		_check(g.chronicle_opened_by_itself(), "a Chronicle open now opened by itself")
	_check(g.map.cards.visible and g.map.selected_province_id == "crownkeep", "the capital's card comes up after the playback")
	await _key(KEY_ESCAPE)
	_check(not g.notice_up() and g.map.cards.visible, "one Esc closes the notice, the newest thing open, and leaves the card")
	await _key(KEY_ESCAPE)
	_check(not g.map.cards.visible and not g.chronicle_hud.is_open(), "the next Esc closes the card (and a Chronicle the turn opened)")


## Esc down a stack of open things: the notice again, a lens, Research, the codex over it; then the menu.
func _esc_stack() -> void:
	var g := game
	g.map.select_province("crownkeep", false)  # the capital's card, under the notice (ticket 15: turn 22 now ends with only the card up)
	await _frames(4)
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


## The menu open by mistake: a click on Research opens Research; Menu just slid under the Chronicle's x takes no click.
func _menu_clicks() -> void:
	var g := game
	g.open_menu()
	await _frames(4)
	_check(g.menu_overlay.visible, "the menu is open")
	await _click(g.research_hud.chip.get_global_rect().get_center())
	await _frames(4)
	_check(not g.menu_overlay.visible and g.research_hud.panel.visible, "one click on Research closes the menu and opens Research")
	await _key(KEY_ESCAPE)
	g.map.select_province("thornvale", false)
	await _frames(4)
	var sel: String = g.map.selected_province_id
	g.open_menu()
	await _frames(4)
	await _click(Vector2(800, 450))
	_check(not g.menu_overlay.visible and g.map.selected_province_id == sel, "a click on the board only closes the menu")
	g.chronicle_hud.open()
	await _frames(10)
	var spot: Vector2 = g.chronicle_hud.column.close_button.get_global_rect().get_center()
	await _key(KEY_ESCAPE)  # the Chronicle closes; Menu slides to where its x was
	await _frames(6)
	_check(not g.chronicle_hud.is_open(), "Esc closed the Chronicle")
	_check(g.map.back_button.get_global_rect().grow(4.0).has_point(spot), "Menu now stands where the Chronicle's x was: %s, %s" % [g.map.back_button.get_global_rect(), spot])
	await _click(spot)
	await _frames(4)
	_check(not g.menu_overlay.visible, "the click meant for the x opens no menu")
	await create_timer(4.0 * float(TableHud.MENU_SLIDE_GUARD_MS) / 1000.0 + 0.2).timeout  # the pointer has not moved: it waits longer (players, round 2)
	await _click(g.map.back_button.get_global_rect().get_center())
	await _frames(4)
	_check(g.menu_overlay.visible, "a moment later, Menu opens the menu")
	await _key(KEY_ESCAPE)


## Far Sight's Cast stays put when a target with a longer forecast is picked.
func _cast_stays() -> void:
	var g := game
	var st: GameState = g.map.state
	var caster := ""
	for a in st.armies:
		if a.owner == g.session.current_player() and not g.map.orders.cast_options(a.id).is_empty():
			for o in g.map.orders.cast_options(a.id):
				if String(o.ritual) == "far_sight" and bool(o.ok):
					caster = a.id
	_check(not caster.is_empty(), "an army of the Crown can cast Far Sight")
	if caster.is_empty():
		return
	g.map.select_army(caster)
	await _frames(4)
	g.map.open_cast_dialog(caster)
	await _frames(10)
	var d: CastDialog = g.map.cast_dialog
	_check(d.visible, "the cast dialog opens")
	var longest := ""
	var most := 0
	var first := ""
	for pid in d.target_buttons:
		if String(pid).is_empty():
			continue
		d.select_target(String(pid))
		if first.is_empty():
			first = String(pid)
		if d.shown_forecast().length() > most:
			most = d.shown_forecast().length()
			longest = String(pid)
	d.select_ritual("far_sight")  # as it opens: the first target, the panel fitted to it
	await _frames(20)
	_check(d.target != longest, "it opens on a target with a shorter forecast than %s's" % longest)
	var at := d.confirm_button.get_global_rect()
	await _click((d.target_buttons[longest] as Control).get_global_rect().get_center())
	await _frames(10)
	_check(d.target == longest, "a click on %s picks it" % longest)
	_check(d.confirm_button.get_global_rect().position.distance_to(at.position) < 1.0, "Cast stays where it was: %s, was %s" % [d.confirm_button.get_global_rect(), at])
	var before: int = g.session.current_orders().size()
	await _click(at.get_center())
	await _frames(6)
	_check(not d.visible and g.session.current_orders().size() == before + 1, "so the next click there casts")


## Turn 23 plays out: the capital's plate keeps the turn's start until the end; the movement phase is short.
func _turn_23() -> void:
	var b := await _load(SAVE23)
	var g := game
	g.end_turn()
	await _frames(8)
	_check(b.is_playing(), "turn 23 plays out")
	var move := {}
	for p in b.armies.phases():
		if p.key == "movement" and move.is_empty():
			move = p
	_check(not move.is_empty() and float(move.t1) - float(move.t0) <= Armies.MOVE_CAP + 0.01, "its movement lasts at most %.1f s at 1x: %s" % [Armies.MOVE_CAP, move])
	var pl: Dictionary = b.overlay._plates.get("crownkeep", {})
	var badge = pl.get("badge")
	_check(badge == null or not badge.visible, "Crownkeep's plate says nothing of the ruler's death while it plays: %s" % (badge.text if badge != null and badge.visible else ""))
	var cap: Province = b.shown.find_province("crownkeep")
	_check(b.overlay.has_fort_chip("crownkeep") == (cap.walls <= 0 or SiegeRules.is_besieged(b.shown, "crownkeep")), "its fort chip is the turn's start's")
	await _key(KEY_SPACE)
	await _frames(20)
	_check(not b.is_playing(), "Space ends the playback")
