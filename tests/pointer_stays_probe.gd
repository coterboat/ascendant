extends SceneTree
## The live half of tests/test_pointer_stays.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process,
## because the runner's tests run before the scene tree is live (no layout pass, no event routed). A real (headless) main loop
## with a whole game screen in the game a new player gets (paths, magic, rulers, fog), driven with real clicks pushed through the
## viewport. Newcomer playtest (12-09): buttons a player clicks moved under the pointer between two clicks.
##   * the research panel's Close stays put after a pick on the path and on the Magic tab, and across the tabs (turns 13, 16);
##   * a card's own toggle (Fortify, on a short province card) stays put as it opens its section and closes it (turn 25's fix);
##   * End turn stays put, and so do the tray's earlier tokens, as the tray takes order after order (turn 11);
##   * the recruit rows stay put as a "Max" click fills the fort (its "full" says so under the rows, not above them) and as the picker
##     moves to another fort (newcomer round 4, t03: a reason line appeared above the rows and the next "Max" click missed);
##   * Esc with nothing open drops the menu down under the Menu button, off the board, and a click on the board then only closes it
##     (turn 33: the next map click landed on "Load game");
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


func _key(code: Key) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = true
	Input.parse_input_event(k)
	await _frames(2)
	var up := k.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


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
	await _card_buttons_stay()
	await _seal_stays()
	await _recruit_rows_stay()
	await _menu_off_the_board()
	await _hiring_keeps_the_row()
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("POINTER_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()


## Players, rounds 2 and 3 (three of six): "Clicked wrong units because the list moves as gold changes". It could not be made to
## happen (every faction, both sizes, hiring first or units first; their wheel turns may have come in late on a slow machine). This keeps it so.
func _hiring_keeps_the_row() -> void:
	game.queue_free()
	await process_frame
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	var config := {"players": ["kingdom", "beasts"], "seed": 777, "ai": {"beasts": "normal"}}
	config.merge(NewGameScreen.default_systems())
	config["officers"] = true
	game.start_game(config)
	root.add_child(game)
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	await _frames(8)
	var map := game.map
	map.select_province(String(map.state.find_faction("kingdom").capital))
	await _frames(4)
	map.cards.open_section("recruit")
	await _frames(8)
	for unit in ["Recruit_spearmen", "Hire_banneret"]:
		var b := map.cards.details.find_child(unit, true, false) as Button
		_check(b != null and not b.disabled, "%s can be bought" % unit)
		if b == null or b.disabled:
			continue
		map.cards.scroll.ensure_control_visible(b)
		await _frames(4)
		var y := b.global_position.y
		var n := game.session.current_orders().size()
		await _click(_centre(b))
		var strayed := 0.0  # not one frame off, not only at rest: a slow machine draws a frame long enough to click in
		for i in 12:
			var there := map.cards.details.find_child(unit, true, false) as Button if is_instance_valid(map.cards.details) else null
			if there == null or there.is_queued_for_deletion():
				strayed = INF
			elif absf(there.global_position.y - y) > absf(strayed):
				strayed = there.global_position.y - y
			await process_frame
		_check(absf(strayed) < 1.5, "%s never leaves the pointer while the card redraws: %s px off" % [unit, strayed])
		_check(game.session.current_orders().size() > n, "%s was bought" % unit)
		var now := map.cards.details.find_child(unit, true, false) as Button
		_check(now != null and absf(now.global_position.y - y) < 1.5, "%s stays under the pointer: %s, was %s" % [unit, now.global_position.y if now != null else -1.0, y])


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


## Turn 11: the tray and the seal were centred together, so each order slid End turn right and the click landed on the tray.
func _seal_stays() -> void:
	var map := game.map
	var hud := map.table()
	var seal := game.end_turn_button
	await _frames(4)
	var at := seal.get_global_rect()
	_check(seal.is_visible_in_tree(), "End turn is on screen: %s" % at)
	map.select_province(String(map.state.find_faction("kingdom").capital))
	await _frames(4)
	map.cards.open_section("recruit")
	await _frames(6)
	var first := Rect2()
	var before := game.session.current_orders().size()
	for i in 5:
		var buy: Button = map.cards.details.find_child("Recruit_*", true, false)
		if buy == null:
			_check(false, "a recruit button to click (order %d)" % (i + 1))
			return
		await _click(_centre(buy))
		await _frames(6)
		var tokens: Array = hud.tray_slot().tokens()
		_check(game.session.current_orders().size() == before + i + 1, "recruit %d queued (%d tokens)" % [i + 1, tokens.size()])
		if i == 0 and not tokens.is_empty():
			first = (tokens[0] as Control).get_global_rect()
		_check(_same(seal.get_global_rect(), at), "End turn stays put with %d orders: %s, was %s" % [i + 1, seal.get_global_rect(), at])
		if not tokens.is_empty():
			# Lane tray: a run of one recruit folds into one token ("×5 Knights") that grows to the right as it counts up; it stays put
			# when it starts where it did and still covers where it was, so the pointer that was on it is on it still.
			var now := (tokens[0] as Control).get_global_rect()
			_check(now.position.distance_to(first.position) < 0.5 and now.grow(0.5).encloses(first), "the first token stays put: %s, was %s" % [now, first])
	var bottom := TableLayout.bands(Vector2(root.size), hud.chronicle_open)["bottom"] as Rect2
	_check(bottom.encloses(hud.tray.get_global_rect()) and bottom.encloses(hud.seal.get_global_rect()), "the tray and the seal keep to the bottom band")
	_check(not hud.tray.get_global_rect().intersects(hud.seal.get_global_rect()), "and never overlap")


## Turn 33: Esc with nothing open opened the menu in the middle of the board, and the next click, meant for Crownkeep, hit Load game.
func _menu_off_the_board() -> void:
	var map := game.map
	var tries := 0
	while map.ui_cancel.topmost() != "menu" and tries < 8:  # close whatever is open, one Esc a thing
		await _key(KEY_ESCAPE)
		tries += 1
	_check(not game.menu_overlay.visible, "nothing open, the menu shut")
	await _key(KEY_ESCAPE)
	await _frames(4)
	_check(game.menu_overlay.visible, "Esc with nothing open opens the menu")
	var panel := game.menu_overlay.find_child("Panel", true, false) as Control
	var at := panel.get_global_rect()
	var window := Vector2(root.size)
	var menu_button := map.back_button.get_global_rect()
	_check(at.position.y >= menu_button.end.y - 0.5 and absf(at.end.x - menu_button.end.x) < 1.0, "it drops down under the Menu button: %s, the button %s" % [at, menu_button])
	_check(not at.has_point(window * 0.5) and at.position.x > window.x * 0.5, "off the middle of the board: %s" % at)
	_check(window.x >= at.end.x and window.y >= at.end.y, "inside the window")
	var load_button := game.menu_overlay.find_child("LoadGameButton", true, false) as Button
	# The click the player made next: on Crownkeep, in the board's left half.
	var crown_click := Vector2(690, 492)
	_check(not load_button.get_global_rect().has_point(crown_click), "Load game is not where that click lands")
	var selected := map.selected_province_id
	await _click(crown_click)
	await _frames(2)
	_check(not game.menu_overlay.visible, "a click off the menu closes it")
	_check(not game.load_screen.visible, "and opens nothing")
	_check(map.selected_province_id == selected, "and goes no further: nothing on the board was selected")
	await _key(KEY_ESCAPE)
	_check(game.menu_overlay.visible, "Esc opens it again")
	await _key(KEY_ESCAPE)
	_check(not game.menu_overlay.visible, "and Esc closes it")


## A short card docked at the bottom grew upward when its own Fortify toggle opened the build button, so the toggle slid up under
## the pointer. A card with action buttons takes the column's height: they stay put.
func _card_buttons_stay() -> void:
	var map := game.map
	var pid := ""
	var capital := String(map.state.find_faction("kingdom").capital)
	for n in map.state.find_province(capital).neighbors:
		if map.state.armies.filter(func(a): return a.location == String(n)).is_empty():
			pid = String(n)
	if pid.is_empty():
		pid = String(map.state.find_province(capital).neighbors[0])
	var owner_was := map.state.find_province(pid).owner
	map.state.find_province(pid).owner = "kingdom"  # a province of yours that is not the capital: it can be fortified (put back below)
	map.select_province(capital)
	await _frames(2)
	map.select_province(pid)
	await _frames(8)
	var toggle := map.cards.pinned.find_child("FortifyToggle", true, false) as Button
	_check(toggle != null and toggle.is_visible_in_tree(), "%s's card has its Fortify toggle" % pid)
	if toggle == null:
		return
	var at := toggle.get_global_rect()
	await _click(_centre(toggle))
	await _frames(6)
	toggle = map.cards.pinned.find_child("FortifyToggle", true, false) as Button
	var build := map.cards.pinned.find_child("FortifyButton", true, false) as Button
	_check(build != null and build.is_visible_in_tree(), "the toggle opens the build button")
	_check(game.session.current_orders().filter(func(o): return o is FortifyOrder).is_empty(), "and orders nothing")
	_check(_same(toggle.get_global_rect(), at), "Fortify stays put as its section opens: %s, was %s" % [toggle.get_global_rect(), at])
	await _click(_centre(toggle))
	await _frames(6)
	toggle = map.cards.pinned.find_child("FortifyToggle", true, false) as Button
	_check(_same(toggle.get_global_rect(), at), "and as it closes: %s, was %s" % [toggle.get_global_rect(), at])
	map.state.find_province(pid).owner = owner_was
	map.select_province(capital)
	await _frames(4)


func _row_rects(map: MapScreen) -> Dictionary:
	var out := {}
	for b in map.cards.details.find_children("Recruit_*", "Button", true, false):
		if (b as Control).is_visible_in_tree():
			out[String(b.name)] = (b as Control).get_global_rect()
	return out


## Newcomer round 4 (t03, turn 12): a fort that filled up mid-turn grew a red line in the picker above the recruit rows, the rows slid
## down and the next "Max" click missed. A click that fills the fort, and a click on another fort in the picker, leave every row put.
func _recruit_rows_stay() -> void:
	var map := game.map
	var capital := String(map.state.find_faction("kingdom").capital)
	# The session checks orders against the whole state and the card reads the viewer's fog view: both are staged, then put back below.
	var states: Array = [map.state, game.session._state]
	var undo := []
	var garrisons := {}  # the Free Holds garrisons step off the board meanwhile (a garrison only holds a neutral province)
	var picked := []  # two provinces beside the capital, made forts of yours: one that takes recruits, one taken last turn
	for n in map.state.find_province(capital).neighbors:
		if picked.size() < 2:
			picked.append(String(n))
	_check(picked.size() == 2, "two provinces beside the capital to make forts of")
	if picked.size() < 2:
		return
	for st in states:
		var gs := st as GameState
		var f := gs.find_faction("kingdom")
		undo.append([f, f.gold])
		f.gold = 5000
		garrisons[gs] = gs.armies.filter(func(a): return a.location in picked and a.owner != "kingdom")
		for a in garrisons[gs]:
			gs.armies.erase(a)
		for i in 2:
			var p := gs.find_province(picked[i])
			undo.append([p, p.owner, p.fort_level, p.owned_since, p.has_fort, p.walls])
			p.owner = "kingdom"
			p.fort_level = 1
			p.has_fort = true
			p.walls = SiegeRules.walls_max(1)
			p.owned_since = 0 if i == 0 else gs.current_turn
	var errs := []
	map.state.deep_copy(errs)
	_check(errs.is_empty(), "the staged forts are a legal state: %s" % [errs])
	map.select_province(capital)
	await _frames(4)
	map.cards.open_section("recruit")
	await _frames(8)
	var picker := map.cards.details.find_child("RecruitAtPicker", true, false) as Control
	_check(picker != null and picker.get_child_count() == 3, "the picker lists the capital and the two forts")
	var before := _row_rects(map)
	_check(not before.is_empty(), "the capital's recruit rows show")
	var most: Button = null
	for b in map.cards.details.find_children("RecruitMax_*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and not (b as Button).disabled:
			most = b
			break
	_check(most != null, "a Max button to click")
	if most != null:
		var n := game.session.current_orders().size()
		var label := most.text
		var where := _centre(most)
		await _click(where)
		await _frames(6)
		_check(game.session.current_orders().size() > n, "%s at %s queued them (%d orders, were %d): %s" % [label, where, game.session.current_orders().size(), n, map.status_text.left(80)])
		# newcomer round 4: "Move ordered… Cancel order on the army's card, or…": the order line fits its two lines, or says there is more
		var line := map.cards.details.find_child("StatusLabel", true, false) as Label
		_check(line != null and CardBase.status_lines(line, line.text) <= CardBase.STATUS_LINES, "the order line is two lines at most: %s" % (line.text if line != null else "none"))
		_check(line != null and line.text == map.status_text, "and whole: %s" % (line.text if line != null else "none"))
		var cap := map.cards.details.find_child("RecruitAt_%s" % capital.validate_node_name(), true, false) as Button
		_check(cap != null and cap.text.ends_with("· full"), "Max filled the capital, and its picker row says so in a word: %s" % (cap.text if cap != null else "none"))
		var reason := map.cards.details.find_child("RecruitAtReason_%s" % capital.validate_node_name(), true, false) as Control
		_check(reason != null and reason.is_visible_in_tree(), "the fort's reason shows")
		var after := _row_rects(map)
		_check(after.keys() == before.keys(), "every row is still there, greyed: %s" % [after.keys()])
		for k in before:
			_check(after.has(k) and _same(after[k], before[k]), "%s stays put as the fort fills: %s, was %s" % [k, after.get(k), before[k]])
		if reason != null:
			_check(after.values().all(func(r): return reason.get_global_rect().position.y >= (r as Rect2).end.y - 0.5), "the reason is under every row")
	var other := map.cards.details.find_child("RecruitAt_%s" % String(picked[0]).validate_node_name(), true, false) as Button
	_check(other != null and not other.disabled, "the other fort in the picker takes recruits")
	if other != null:
		# Newcomer round 13 (t26): the picker is under the recruit rows, so the player scrolls down to it first.
		map.cards.scroll.ensure_control_visible(other)
		await _frames(4)
		await _click(_centre(other))
		await _frames(8)
		_check(map.selected_province_id == String(picked[0]), "the picker moved to %s" % picked[0])
		var there := _row_rects(map)
		var shared := there.keys().filter(func(k): return before.has(k))
		_check(not shared.is_empty(), "its rows show")
		for k in shared:
			_check(_same(there[k], before[k]), "%s is where it was at the capital: %s, was %s" % [k, there[k], before[k]])
	for u in undo:
		if u[0] is Faction:
			u[0].gold = u[1]
		else:
			var p: Province = u[0]
			p.owner = u[1]
			p.fort_level = u[2]
			p.owned_since = u[3]
			p.has_fort = u[4]
			p.walls = u[5]
	for gs in garrisons:
		(gs as GameState).armies.append_array(garrisons[gs])
	map.select_province(capital)
	await _frames(4)
