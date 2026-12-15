extends SceneTree
## The live half of tests/test_pointer_pick.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process, because
## the runner's tests run before the scene tree is live (no layout pass, no event routed). A whole game screen on the 3D board, a game of
## three on Noonfork at 1600x900 (newcomer round 13's game and window), pointed at and clicked with real events pushed through the viewport.
## Newcomer round 13 (ticket 16, item 1), "what I pointed at is not what I got":
##   * t5, t6, t14, t25, t27: over a province's name plate, where the plate stands over a neighbour's land, the tooltip (the plate's) named
##     the plate's province while the march preview, the click and the order went to the land under the plate (Gloamwood's plate over
##     Paleford, Goldmead's over Oakenshaw, Ravenhold's over Grimtor). Hover, tooltip and click now all take the plate's province.
##   * t29: closing the Chronicle refitted the whole-map camera at once to the wider framing area, so the land jumped under the pointer
##     and the next click (aimed at an army) hit Ashgate. Closing it now leaves the camera where it is.
## It prints one PASS or FAIL line a check and a last line, "PICK_PROBE OK" or "PICK_PROBE FAILED n". Never touches the player's
## settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/pointer_pick_probe.gd [-- --part=plates|camera]

const SCRATCH := "user://pointer_pick_probe"
const MAX_SPOTS := 6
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


func _motion(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m, true)


func _click(p: Vector2) -> void:
	_motion(p)
	await _frames(3)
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
	game.start_game({"players": ["kingdom", "beasts", "candlewake"], "map": "noonfork", "seed": 777, "rulers": true, "paths": true,
		"sieges": true, "fog": true, "magic": true, "independents": true, "ai": {"beasts": "normal", "candlewake": "normal"},
		"builds": {"kingdom": RulerRules.preset_build(RulerRules.balanced_preset("kingdom"))}})
	root.size = Vector2i(1600, 900)
	root.add_child(game)
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	var board: Board3D = game.map.board
	var t0 := Time.get_ticks_msec()
	while not board.prepared and float(Time.get_ticks_msec() - t0) / 1000.0 < 180.0:
		await create_timer(0.1).timeout
	await _frames(10)
	if game.chronicle_hud.is_open():
		game.chronicle_hud.close()
	if game.map.cards != null and game.map.cards.marching:
		game.map.disarm_move()
	await _frames(20)
	var part := "all"  # `-- --part=plates` or `-- --part=camera` runs one half (tests/test_pointer_pick.gd runs each on its own)
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--part="):
			part = String(a).trim_prefix("--part=")
	if part != "camera":
		var spots := await _plate_spots(board)
		await _hover_and_click_on_plates(board, spots)
		await _march_onto_plates(board, spots)
	if part != "plates":
		await _chronicle_close_keeps_camera(board)
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("PICK_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()


## Points (global pixels) on a province's name plate where the land under the plate is another province's: [{at, plate, land}], at most one
## a plate, MAX_SPOTS in all, each one the pointer really reaches (the plate is the control under it).
func _plate_spots(board: Board3D) -> Array:
	var ov = board.overlay
	var out := []
	var to_local: Transform2D = board.get_global_transform().affine_inverse()
	for pid in ov._plates.keys():
		var plate: Control = ov._plates[pid]["root"]
		if not plate.is_visible_in_tree():
			continue
		var r := plate.get_global_rect()
		var found := Vector2(-1, -1)
		var land := ""
		var y := r.position.y + 3.0
		while y < r.end.y - 2.0 and found.x < 0.0:
			var x := r.position.x + 3.0
			while x < r.end.x - 2.0:
				var under: String = board.province_at(to_local * Vector2(x, y))
				if not under.is_empty() and under != String(pid):
					found = Vector2(x, y)
					land = under
					break
				x += 4.0
			y += 4.0
		if found.x < 0.0:
			continue
		_motion(found)
		await _frames(3)
		var hovered := root.gui_get_hovered_control()
		if hovered != plate:
			continue
		out.append({"at": found, "plate": String(pid), "land": land})
		if out.size() >= MAX_SPOTS:
			break
	_check(out.size() >= 2, "plates that stand over a neighbour's land, in the pointer's reach (round 13's case): %s" % [out.map(func(s): return "%s over %s" % [s.plate, s.land])])
	return out


## The tooltip there (the plate's own), the board's hover band and a click all name the plate's province, not the land under it.
func _hover_and_click_on_plates(board: Board3D, spots: Array) -> void:
	var map := game.map
	for s in spots:
		map.selected_army_id = ""
		map.select_province(map.state.find_faction("kingdom").capital, false)
		await _frames(4)
		_motion(Vector2(4, 450))  # off the plate first, so the hover is a fresh one
		await _frames(3)
		_motion(s.at)
		await _frames(4)
		var tip: String = board.overlay.plate_tooltip(s.plate)
		var name_of: String = map.state.find_province(s.plate).name
		_check(tip.begins_with(name_of), "over %s's plate the tooltip names %s" % [s.plate, name_of])
		_check(board.hover_id == s.plate, "over %s's plate (on %s's land) the board hovers %s (hovers %s)" % [s.plate, s.land, s.plate, board.hover_id])
		await _click(s.at)
		await _frames(6)
		_check(map.selected_province_id == s.plate, "a click on %s's plate (on %s's land) selects %s (selected %s)" % [s.plate, s.land, s.plate, map.selected_province_id])


## Round 13 t5/t25/t27: with an army picking its march, the preview over a plate and the order a click gives name the plate's province.
func _march_onto_plates(board: Board3D, spots: Array) -> void:
	var map := game.map
	var army_id := ""
	for a in map.state.armies:
		if a.owner == "kingdom":
			army_id = a.id
			break
	_check(not army_id.is_empty(), "the Crown has an army to march")
	for s in spots:
		map.select_army(army_id)
		await _frames(4)
		var btn: Control = map.cards.pinned.find_child("MarchButton", true, false) if map.cards.pinned != null else null
		if btn == null:
			_check(false, "the army card has its March button")
			return
		await _click(btn.get_global_rect().get_center())
		await _frames(4)
		_motion(Vector2(4, 450))
		await _frames(3)
		_motion(s.at)
		await _frames(4)
		var preview: String = map.preview_move(board.hover_id) if not board.hover_id.is_empty() else ""
		var plate_name: String = map.state.find_province(s.plate).name
		var land_name: String = map.state.find_province(s.land).name
		var home: bool = map.state.find_army(army_id).location == s.plate  # its own province: nothing to forecast, but never the land's
		_check(board.hover_id == s.plate and (preview.contains(plate_name) or (home and preview.is_empty())),
			"marching, the preview over %s's plate is about %s (hovers %s: %s)" % [s.plate, plate_name, board.hover_id, preview.left(80).replace("\n", " ")])
		var before: int = game.session.current_orders().size()
		await _click(s.at)
		await _frames(6)
		var to := ""
		for o in game.session.current_orders():
			if o is MoveOrder and o.army_id == army_id:
				to = o.to
		var said: String = map.cards.strip_note.text if map.cards.marching and map.cards.strip_note.visible else ""
		_check(to == s.plate or (to.is_empty() and (said.begins_with(plate_name) or (home and to != s.land))),
			"marching, a click on %s's plate orders or refuses %s, never %s (order to '%s', %d orders before, said '%s')" % [s.plate, plate_name, land_name, to, before, said.left(60)])
		if map.cards.marching:
			map.disarm_move()
		var orders: Array = game.session.current_orders()
		for i in range(orders.size() - 1, -1, -1):
			if orders[i] is MoveOrder and orders[i].army_id == army_id:
				map.cancel_order(i)
		await _frames(4)


## Round 13 t29: at the whole-map view, closing the Chronicle leaves the land where it was on screen (the pointer's aim stays good).
func _chronicle_close_keeps_camera(board: Board3D) -> void:
	var map := game.map
	map.disarm_move()
	board.fit_whole(true)
	game.chronicle_hud.open()
	await _frames(30)
	board.fit_whole(true)
	await _frames(10)
	var ids := ["crownkeep", "ashgate", "fangridge"]
	var before := {}
	for id in ids:
		before[id] = board.project(board.wv.terrain.centre_of(id))
	game.chronicle_hud.close()
	await _frames(30)
	for id in ids:
		var now: Vector2 = board.project(board.wv.terrain.centre_of(id))
		_check(now.distance_to(before[id]) < 3.0, "closing the Chronicle leaves %s where it was on screen (%s -> %s)" % [id, before[id], now])
	# F still frames the whole map in the wider area
	board.fit_whole(true)
	await _frames(4)
	var wide: Vector2 = board.project(board.wv.terrain.centre_of("fangridge"))
	_check(wide.x > (before["fangridge"] as Vector2).x + 20.0, "F then fits the whole map to the wider area (Fangridge %s -> %s)" % [before["fangridge"], wide])
