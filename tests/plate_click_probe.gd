extends SceneTree
## The live half of tests/test_plate_click.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process, because
## the runner's tests run before the scene tree is live (no layout pass, no event routed). A real (headless) main loop with a whole game
## screen on the 3D board at 1280x720 (newcomer round 3's window), clicked with real events pushed through the viewport.
## Newcomer round 3 (turns 3, 4, 6, 13): a click on an army's plate selected the province, or ordered a march, instead of the army.
##   * a click on a plate selects its army; clicked again, the next army in that province, round and round; never the province card;
##   * with your army selected, a click on another province's army plate selects that army: no march is ordered or refused;
##   * hovering a plate forecasts no march; the plate's tooltip says what a second click does;
##   * while picking a march destination, a plate is a destination when the march can be ordered, and selects its army when it can't;
##   * a click on the land next to your selected army still orders the march (the two-click move).
## It prints one PASS or FAIL line a check and a last line, "PLATE_PROBE OK" or "PLATE_PROBE FAILED n". Never touches the player's
## settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/plate_click_probe.gd

const SCRATCH := "user://plate_click_probe"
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


func _run() -> void:
	await process_frame
	var gs := GameSettings.new(SCRATCH.path_join("settings.cfg"))
	gs.set_board("3d")
	gs.save()
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	game.start_game({"players": ["kingdom", "beasts"], "seed": 777, "rulers": true, "paths": true, "sieges": true, "fog": true, "magic": true,
		"independents": true, "ai": {"beasts": "normal"},
		"builds": {"kingdom": RulerRules.preset_build(RulerRules.balanced_preset("kingdom")), "beasts": BuildScreen.computer_build("beasts", 777, 1)}})
	root.size = Vector2i(1280, 720)
	root.add_child(game)
	await process_frame
	var board: Board3D = game.map.board
	var t0 := Time.get_ticks_msec()
	while not board.prepared and float(Time.get_ticks_msec() - t0) / 1000.0 < 120.0:
		await create_timer(0.1).timeout
	await _frames(8)
	var map := game.map
	ov = board.overlay
	await _plates_select_and_cycle(map)
	await _other_plate_with_army_selected(map)
	await _plates_while_picking(map, board)
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("PLATE_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()


var ov


func _check(ok: bool, what: String) -> void:
	results.append("%s %s" % ["PASS" if ok else "FAIL", what])
	print(results.back())


## The centre of army `id`'s plate when the pointer can reach it there (nothing over it), else Vector2(-1, -1).
func _plate_spot(id: String) -> Vector2:
	var pc: Control = ov._army_plates.get(id)
	if pc == null or not pc.is_visible_in_tree():
		return Vector2(-1, -1)
	var p := pc.get_global_rect().get_center()
	_motion(p)
	await _frames(6)
	pc = ov._army_plates.get(id)
	if pc == null or root.gui_get_hovered_control() != pc:
		return Vector2(-1, -1)
	return pc.get_global_rect().get_center()


func _plates_select_and_cycle(map) -> void:
	var here: Array = map.armies_sharing("kingdom-1")
	_check(here.size() >= 2, "two armies share the capital at the start: %s" % [here])
	map.select_province("bloodfen", false)
	await _frames(10)
	var p: Vector2 = await _plate_spot("kingdom-1")
	_check(p.x >= 0.0, "the first army's plate is in reach at 1280x720")
	var tip := String(ov._army_plates["kingdom-1"].tooltip_text).replace("\n", " ")
	_check(tip.contains("click this plate again to select the next one there"), "its tooltip says what a second click does")
	await _click(p)
	await _frames(10)
	_check(map.selected_army_id == "kingdom-1" and map.cards.mode == "army", "a click on the plate selects its army (%s, %s card)" % [map.selected_army_id, map.cards.mode])
	var seen := [map.selected_army_id]
	for i in here.size():
		await _click(p)
		await _frames(10)
		_check(map.cards.mode == "army" and not map.selected_army_id.is_empty(), "click %d on the same spot keeps an army's card (%s)" % [i + 2, map.selected_army_id])
		seen.append(map.selected_army_id)
	_check(seen[1] != seen[0] and here.has(seen[1]), "the second click picks the next army there: %s" % [seen])
	var all_seen := true
	for id in here:
		all_seen = all_seen and seen.has(id)
	_check(all_seen and seen.back() == seen[here.size()] and seen[here.size()] == seen[0], "the clicks go round every army there and back: %s" % [seen])


func _other_plate_with_army_selected(map) -> void:
	map.select_army("kingdom-1")
	await _frames(10)
	var before: int = game.session.current_orders().size()
	var tried := 0
	for id in ["free-highcrag", "free-westwatch", "free-thornvale", "free-rivermarch", "free-stonegate", "free-greenglade"]:
		map.select_army("kingdom-1")
		await _frames(10)
		var p: Vector2 = await _plate_spot(id)
		if p.x < 0.0:
			continue
		tried += 1
		_check(not map.hover_panel.visible, "hovering %s's plate forecasts no march" % id)
		var tip := String(ov._army_plates[id].tooltip_text).replace("\n", " ")
		_check(tip.contains("To march your army here, click the land around it"), "%s's plate tooltip says how to march there instead" % id)
		await _click(p)
		await _frames(10)
		_check(map.selected_army_id == id and map.cards.mode == "army", "with your army selected, a click on %s's plate selects that army (%s, %s card)" % [id, map.selected_army_id, map.cards.mode])
		_check(game.session.current_orders().size() == before and map.status_text.is_empty(), "and orders nothing, refuses nothing (%d orders, status '%s')" % [game.session.current_orders().size(), map.status_text])
	_check(tried >= 2, "at least two other plates were in reach (%d)" % tried)


func _plates_while_picking(map, board) -> void:
	var home: Province = map.state.find_province("crownkeep")
	var near := ""
	var far := ""
	for id in ["free-highcrag", "free-westwatch", "free-rivermarch", "free-thornvale", "free-greenglade", "free-stonegate"]:
		var a: Army = map.state.find_army(id)
		if a == null:
			continue
		map.select_army("kingdom-1")
		await _frames(6)
		if (await _plate_spot(id)).x < 0.0:
			continue
		if home.neighbors.has(a.location) and near.is_empty():
			near = id
		elif not home.neighbors.has(a.location) and a.location != home.id and far.is_empty():
			far = id
	_check(not near.is_empty() and not far.is_empty(), "a neighbour's plate (%s) and a far one's (%s) are in reach" % [near, far])
	# a far plate while picking: the march can't be ordered, so the click selects that army
	map.select_army("kingdom-1")
	await _frames(6)
	await _click(_centre(map.cards.pinned.find_child("MarchButton", true, false)))
	await _frames(6)
	_check(map.cards.marching, "March starts the pick")
	var before: int = game.session.current_orders().size()
	await _click(await _plate_spot(far))
	await _frames(10)
	_check(map.selected_army_id == far and not map.cards.marching and game.session.current_orders().size() == before,
		"picking, a click on a far army's plate selects that army (%s, picking %s)" % [map.selected_army_id, map.cards.marching])
	# a neighbour's plate while picking: the march is ordered there
	map.select_army("kingdom-1")
	await _frames(6)
	await _click(_centre(map.cards.pinned.find_child("MarchButton", true, false)))
	await _frames(6)
	var target: String = map.state.find_army(near).location
	await _click(await _plate_spot(near))
	await _frames(10)
	var moved := false
	for o in game.session.current_orders():
		if o is MoveOrder and o.army_id == "kingdom-1" and o.to == target:
			moved = true
	_check(moved, "picking, a click on a neighbour's army plate orders the march there")
	# the two-click move on the land still works: cancel, then click the neighbour's land with the army selected
	map.select_army("kingdom-2")
	await _frames(6)
	var land: Vector2 = await _land_of(board, target, map)
	_check(land.x >= 0.0, "%s's land is in reach" % target)
	before = game.session.current_orders().size()
	await _click(land)
	await _frames(10)
	_check(game.session.current_orders().size() == before + 1, "a click on the land next to your selected army orders the march (%d orders)" % game.session.current_orders().size())


func _centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center() if c != null else Vector2(-1, -1)


## A point on `pid`'s land with nothing over it (no plate, no army, no card), or Vector2(-1, -1).
func _land_of(board, pid: String, map) -> Vector2:
	var y := 120.0
	while y < 700.0:
		var x := 420.0
		while x < 1260.0:
			var g := Vector2(x, y)
			var l: Vector2 = g - board.global_position
			if board.province_at(l) == pid and board.army_at(l).is_empty() and ov.army_plate_at(g).is_empty():
				_motion(g)
				await _frames(2)
				if root.gui_get_hovered_control() == board:
					return g
			x += 14.0
		y += 14.0
	return Vector2(-1, -1)
