extends SceneTree
## The live half of tests/test_plates_steady.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process, because
## the runner's tests run before the scene tree is live (no layout pass, no event routed). A whole game screen on the 3D board at 1600x900
## (newcomer round 14's window), pointed at and clicked with real events pushed through the viewport.
## Newcomer round 14 (ticket 17, items 2-4), "the board moved under my pointer":
##   * order (t27): after one of two armies at Ashgate was ordered to march, its figures gathered at the gate, its plate took a march arrow,
##     and both plates moved; the next click, aimed at the other army's plate, picked the ordered one again. The plates stay put across an
##     order, until the pointer has been over them and left, the camera moves, or an army comes or goes there;
##   * chip: hovering a "+N" chip unfolded the plates in another order each time (the lead plate is the selected army, and the unfolded
##     rows were laid out from what was left). Each army keeps its own slot in the unfolded rows, whichever army leads;
##   * watch (t20): the map's Watch marker for the battle at Fangridge stood on the player's army plate there, and a click on the plate
##     played the battle back. A Watch marker never stands on an army plate or a "+N" chip;
##   * escape (t22): Esc, pressed to drop a march forecast, closed the whole army card, so the next click (aimed at the card's Merge row,
##     two seconds later) fell through to the board, picked the Long Vigil under where the card had been, and the camera glided to it.
##     Esc with a march forecast up drops the forecast (and the armed march) and keeps the card;
##   * glide: a press on the board while the camera was still gliding snapped the camera to the end of the glide, so the click picked
##     whatever was under the pointer then. A press stops the camera where it is.
## It prints one PASS or FAIL line a check (INFO lines say what was measured) and a last line, "STEADY_PROBE OK" or "STEADY_PROBE FAILED n".
## Never touches the player's settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/plates_steady_probe.gd -- --part=order|chip|watch|escape|glide

const SCRATCH := "user://plates_steady_probe"
const SAVE := "res://tests/fixtures/saves/newcomer4_turn11.json"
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


func _info(what: String) -> void:
	print("INFO ", what)


var _shots := ""  # `-- --shots=DIR` (a real window, not --headless): a JPEG of the window at each step the captions name


func _shot(tag: String) -> void:
	if _shots.is_empty():
		return
	await _frames(6)
	var img := root.get_texture().get_image()
	if img != null:
		img.save_jpg(_shots.path_join(tag + ".jpg"), 0.85)


func _motion(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m, true)


func _press(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	e.global_position = p
	root.push_input(e, true)


func _click(p: Vector2) -> void:
	_motion(p)
	await _frames(3)
	_press(p, true)
	await _frames(2)
	_press(p, false)
	await _frames(4)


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


func _same(a: Rect2, b: Rect2, tol: float = 1.0) -> bool:
	return a.position.distance_to(b.position) <= tol and a.size.distance_to(b.size) <= tol


func _run() -> void:
	await process_frame
	var part := "order"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--part="):
			part = String(a).trim_prefix("--part=")
		if String(a).begins_with("--shots="):
			_shots = String(a).trim_prefix("--shots=")
	var gs := GameSettings.new(SCRATCH.path_join("settings.cfg"))
	gs.set_board("3d")
	gs.save()
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	if part == "chip":
		root.size = Vector2i(1600, 900)
		root.add_child(game)
		await process_frame
		var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		_check(game.load_game(save).is_empty(), "the round-4 turn-11 save loads")
		await _frames(2)
	else:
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
	match part:
		"order":
			await _plates_stay_across_an_order(board)
		"chip":
			await _chip_unfolds_the_same_way(board)
		"watch":
			await _watch_gives_way_to_plates(board)
		"escape":
			await _escape_drops_the_forecast_not_the_card(board)
		"glide":
			await _a_press_stops_the_glide(board)
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("STEADY_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()


func _plate(id: String) -> Control:
	var pc: Control = game.map.board.overlay._army_plates.get(id)
	return pc if pc != null and is_instance_valid(pc) and pc.is_visible_in_tree() else null


func _rect(id: String) -> Rect2:
	var pc := _plate(id)
	return pc.get_global_rect() if pc != null else Rect2()


## A point (global) on province `pid`'s own land that no plate, chip, token or Table piece covers: the board takes a click there.
func _land_spot(board: Board3D, pid: String) -> Vector2:
	var to_local: Transform2D = board.get_global_transform().affine_inverse()
	var c: Vector2 = board.get_global_transform() * board.project(board.wv.terrain.centre_of(pid))
	for rad in [0.0, 12.0, 24.0, 36.0, 48.0, 60.0]:
		for k in 12:
			var p: Vector2 = c + Vector2.from_angle(TAU * k / 12.0) * rad
			if board.province_at(to_local * p) != pid or not board.plate_province_at(to_local * p).is_empty():
				continue
			_motion(p)
			await _frames(2)
			if root.gui_get_hovered_control() == board:
				return p
			if rad == 0.0:
				break
	return Vector2(-1, -1)


# --- item 2: plates stay put across an order ---------------------------------------------------------------------------------------

## Round 14 t27: two armies of yours in one province, one is ordered to march: the other's plate stays where it was, so a click where the
## player saw it selects it.
func _plates_stay_across_an_order(board: Board3D) -> void:
	var map := game.map
	map.select_province("goldmead", false)
	await _frames(10)
	_motion(Vector2(1590, 450))
	await _frames(10)
	var r1 := _rect("kingdom-1")
	var r2 := _rect("kingdom-2")
	_check(r1.has_area() and r2.has_area(), "both armies at Crownkeep show their plates (%s, %s)" % [r1, r2])
	if not (r1.has_area() and r2.has_area()):
		return
	_info("before: kingdom-1 %s, kingdom-2 %s" % [r1, r2])
	await _shot("order_1_before")
	await _click(r1.get_center())
	await _frames(8)
	_check(map.selected_army_id == "kingdom-1", "a click on its plate selects the army to order (%s)" % map.selected_army_id)
	var to := await _land_spot(board, "larkhill")
	_check(to.x >= 0.0, "Larkhill's land is in the pointer's reach")
	if to.x < 0.0:
		return
	await _click(to)
	await _frames(20)
	var ordered := false
	for o in game.session.current_orders():
		if o is MoveOrder and o.army_id == "kingdom-1":
			ordered = true
	_check(ordered, "a click on Larkhill orders the march")
	var a1 := _rect("kingdom-1")
	var a2 := _rect("kingdom-2")
	_info("after the order: kingdom-1 %s, kingdom-2 %s, gathered %s" % [a1, a2, board.armies.gathered.keys()])
	_motion(Vector2(1590, 450))  # off the board's land (no tooltip over the plates in the picture)
	await _frames(4)
	await _shot("order_2_after")
	_check(_same(a2, r2), "the other army's plate stays where it was (%s, was %s)" % [a2, r2])
	_check(a1.has_point(r1.get_center()), "the ordered army's plate still holds the point it was clicked at (%s, was %s)" % [a1, r1])
	_check(board.overlay.army_plate_at(r2.get_center()) == "kingdom-2", "where the other plate was, the pointer finds it (%s)" % board.overlay.army_plate_at(r2.get_center()))
	await _click(r2.get_center())
	await _frames(8)
	_check(map.selected_army_id == "kingdom-2", "and a click there selects that army, not the one just ordered (%s)" % map.selected_army_id)
	_check(_same(_rect("kingdom-1"), a1) and _same(_rect("kingdom-2"), r2), "the plates stay put under the pointer as it selects (%s, %s)" % [_rect("kingdom-1"), _rect("kingdom-2")])
	# the pointer leaves the stack: the plates may be laid out afresh now (the march mark's width, the army at the gate)
	_motion(Vector2(1590, 450))
	await _frames(10)
	_check(_rect("kingdom-1").has_area() and _rect("kingdom-2").has_area() and not _rect("kingdom-1").intersects(_rect("kingdom-2")),
		"the pointer gone, both plates show and don't overlap (%s, %s)" % [_rect("kingdom-1"), _rect("kingdom-2")])


# --- item 2: the "+N" chip unfolds in the same order each hover --------------------------------------------------------------------

func _opened(ids: Array) -> Dictionary:
	var out := {}
	for id in ids:
		var r := _rect(String(id))
		if r.has_area():
			out[String(id)] = r
	return out


func _chip_unfolds_the_same_way(board: Board3D) -> void:
	var map := game.map
	var ov = board.overlay
	var viewer := String(map.viewing_faction_id)
	var key := ""
	var ids: Array = []
	for k in ov._stack_chips:
		if String(k).get_slice("|", 1) == viewer:
			key = String(k)
	if not key.is_empty():
		ids = map.state.armies.filter(func(a): return a.location == key.get_slice("|", 0) and a.owner == viewer).map(func(a): return String(a.id))
	_check(ids.size() >= 3, "a stack of three or more of your armies folds behind a chip (%s: %s)" % [key, ids])
	if ids.size() < 3:
		return
	map.select_province("greenglade", false)
	await _frames(12)
	var chip: Control = ov._stack_chips[key]
	var rows := []
	var leads := []
	for round in 3:
		_motion(Vector2(1590, 450))
		await _frames(10)
		chip = ov._stack_chips[key]
		_check(chip.is_visible_in_tree(), "hover %d: the chip shows" % (round + 1))
		var lead := ids.filter(func(id): return _rect(String(id)).has_area())
		_motion(chip.get_global_rect().get_center())
		await _frames(10)
		var open := _opened(ids)
		_check(open.size() == ids.size(), "hover %d: the chip unfolds every plate (%s)" % [round + 1, open.keys()])
		_info("hover %d: lead %s, chip %s, plates %s" % [round + 1, lead, chip.get_global_rect(), open])
		rows.append(open)
		await _shot("chip_hover_%d" % (round + 1))
		leads.append(lead[0] if lead.size() == 1 else "")
		# a click on an unfolded plate that isn't the lead selects it (the player picks an army out of the stack)
		var pick := ""
		for id in ids:
			if String(id) != leads.back() and String(id) != String(map.selected_army_id) and open.has(String(id)):
				pick = String(id)
				if round == 0 or pick != String(ids[0]):
					break
		var target: Vector2 = (open[pick] as Rect2).get_center()
		var from := chip.get_global_rect().get_center()
		for k in 4:
			_motion(from.lerp(target, (k + 1) / 4.0))
			await _frames(2)
		await _click(target)
		await _frames(8)
		_check(map.selected_army_id == pick, "hover %d: a click on %s's unfolded plate selects it (%s)" % [round + 1, pick, map.selected_army_id])
	# every army that shows in the unfolded rows on two hovers stands in the same place both times
	for i in range(1, rows.size()):
		for id in ids:
			if String(id) == leads[0] or String(id) == leads[i]:
				continue  # the lead plates stand in the chip's row
			var a: Rect2 = (rows[0] as Dictionary).get(String(id), Rect2())
			var b: Rect2 = (rows[i] as Dictionary).get(String(id), Rect2())
			_check(_same(a, b), "%s unfolds in the same place on hovers 1 and %d (%s, then %s; leads %s, %s)" % [id, i + 1, a, b, leads[0], leads[i]])


# --- item 3: the Watch marker gives way to army plates ------------------------------------------------------------------------------

func _watch_gives_way_to_plates(board: Board3D) -> void:
	var map := game.map
	var ov = board.overlay
	var wm: WatchMarkers = game.watch_markers
	_check(wm != null, "the game has its Watch markers layer")
	if wm == null:
		return
	map.select_province("goldmead", false)
	await _frames(10)
	var places := []
	for a in map.state.armies:
		if not places.has(a.location) and _rect(String(a.id)).has_area():
			places.append(a.location)
	_check(places.size() >= 8, "army plates show at many provinces (%d)" % places.size())
	var on_plate := []
	var shown := 0
	var event := {"kind": "battle", "province": "", "turn": 1}
	for pid in places:
		event["province"] = pid
		wm.set_battles([{"event": event.duplicate(), "province": pid, "title": "Battle of %s" % pid, "tooltip": "", "chosen": true, "why": ""}])
		await _frames(4)
		var b: Button = wm.marker(String(pid))
		if b == null or not b.is_visible_in_tree():
			continue
		shown += 1
		var mr := b.get_global_rect()
		for id in ov._army_plates:
			var pr := _rect(String(id))
			if pr.has_area() and pr.intersects(mr):
				on_plate.append("%s's Watch on %s's plate" % [pid, id])
		for k in ov._stack_chips:
			var chip: Control = ov._stack_chips[k]
			if chip.is_visible_in_tree() and chip.get_global_rect().intersects(mr):
				on_plate.append("%s's Watch on %s's chip" % [pid, k])
	if not _shots.is_empty():
		for shot_at in ["midfold", "crownkeep"]:
			event["province"] = shot_at
			wm.set_battles([{"event": event.duplicate(), "province": shot_at, "title": "Battle of %s" % shot_at, "tooltip": "", "chosen": true, "why": ""}])
			await _frames(4)
			await _shot("watch_" + shot_at)
	_check(shown == places.size(), "a Watch marker shows by every one of them (%d of %d)" % [shown, places.size()])
	_check(on_plate.is_empty(), "no Watch marker stands on an army plate or a chip (%d provinces): %s" % [places.size(), on_plate])
	# a click on an army plate by a Watch marker selects the army, never plays the battle back
	var asked := []
	wm.watch_requested.connect(func(e): asked.append(e))
	var pid := "crownkeep"
	event["province"] = pid
	wm.set_battles([{"event": event.duplicate(), "province": pid, "title": "Battle of Crownkeep", "tooltip": "", "chosen": true, "why": ""}])
	await _frames(4)
	for id in ["kingdom-1", "kingdom-2"]:
		var r := _rect(id)
		if r.has_area():
			await _click(r.get_center())
			await _frames(6)
			_check(map.selected_army_id == id and asked.is_empty(), "a click on %s's plate by the Watch marker selects it (%s, %d replays asked)" % [id, map.selected_army_id, asked.size()])
	wm.set_battles([])


# --- item 4: Esc drops the march forecast, not the card -----------------------------------------------------------------------------

## Points (global) in the lower half of the card's rect `card` with a province's land under them.
func _lands_in(board: Board3D, card: Rect2, to_local: Transform2D) -> Array:
	var out := []
	var y := card.end.y - 30.0
	while y > card.position.y + card.size.y * 0.5:
		var x := card.position.x + 30.0
		while x < card.end.x - 30.0:
			var p := Vector2(x, y)
			if not board.province_at(to_local * p).is_empty() and board.army_at(to_local * p).is_empty():
				out.append(p)
			x += 20.0
		y -= 20.0
	return out


func _rig_target() -> Vector3:
	return game.map.board.wv.rig["target"]


## Round 14 t22: an army selected (its march armed), a province hovered (the forecast in the card), Esc, then a click two seconds later
## where the card's rows are.
func _escape_drops_the_forecast_not_the_card(board: Board3D) -> void:
	var map := game.map
	board.zoom_at(board.size * 0.5, 0.07)  # the player's zoom on turn 22 (three wheel steps in, two out)
	await _frames(30)
	# the player's view on turn 22 had land under the card's column (the Long Vigil): the camera is panned east until it does
	map.select_army("kingdom-1")
	await _frames(10)
	var card0 := map.cards.get_global_rect()
	var to_local0: Transform2D = board.get_global_transform().affine_inverse()
	var land_under := Vector2(-1, -1)
	for step in 12:
		land_under = Vector2(-1, -1)
		for p in _lands_in(board, card0, to_local0):  # a province whose middle is under the card, as the Long Vigil's was
			var pid: String = board.province_at(to_local0 * p)
			if card0.has_point(board.get_global_transform() * board.project(board.wv.terrain.centre_of(pid))):
				land_under = p
				break
		if land_under.x >= 0.0 and _rect("kingdom-1").has_area() and not card0.intersects(_rect("kingdom-1")):
			break
		board._move_goal(Vector2(12.0, 0.0))
		board._snap_rig()
		await _frames(6)
	map.disarm_move()  # the pick above armed no march: a selection elsewhere orders nothing
	map.selected_army_id = ""
	map.select_province("goldmead", false)
	map.dismiss_selection_card()
	await _frames(10)
	_check(game.session.current_orders().is_empty(), "no order is given setting the view up")
	_info("land under the card's rows: %s ('%s')" % [land_under, board.province_at(to_local0 * land_under) if land_under.x >= 0.0 else ""])
	var r1 := _rect("kingdom-1")
	_check(r1.has_area(), "the army's plate shows")
	if not r1.has_area():
		return
	await _click(r1.get_center())
	await _frames(10)
	_check(map.selected_army_id == "kingdom-1" and map.cards.visible, "a click on the plate selects the army, its card up")
	var to := await _land_spot(board, "larkhill")
	_motion(to)
	await _frames(10)
	_check(map.hover_panel.visible, "over Larkhill the card shows the march forecast")
	var card := map.cards.get_global_rect()
	var goal_before: Vector3 = board.goal["target"]
	await _shot("escape_1_forecast")
	await _key(KEY_ESCAPE)
	await _frames(4)
	await _shot("escape_2_after_esc")
	_info("try 2: Esc set no camera goal: %s (goal %s, then %s)" % [goal_before.is_equal_approx(board.goal["target"]), goal_before, board.goal["target"]])
	_check(map.cards.visible and map.selected_army_id == "kingdom-1", "Esc leaves the army card up, its army selected (card %s, army '%s')" % [map.cards.visible, map.selected_army_id])
	_check(not map.hover_panel.visible, "and drops the forecast")
	_check(not map.move_armed(), "and the armed march: the next click on the land selects, it doesn't march")
	# two seconds later (the player's pace; the card's 0.7 s guard is long over) a click where the card's rows are
	await create_timer(2.0).timeout
	var to_local: Transform2D = board.get_global_transform().affine_inverse()
	var at := Vector2(-1, -1)
	for p in _lands_in(board, card, to_local):  # land under it, and no button of the card's over it (a row's text, as Merge's was)
		_motion(p)
		await _frames(2)
		if not (root.gui_get_hovered_control() is BaseButton):
			at = p
			break
	_check(at.x >= 0.0, "land lies under the card's rows, as the Long Vigil did (%s)" % at)
	if at.x < 0.0:
		return
	var under: String = board.province_at(to_local * at)
	var before := _rig_target()
	var province_before := String(map.selected_province_id)
	_motion(at)
	await _frames(3)
	_press(at, true)
	await _frames(1)
	var at_press := _rig_target()
	await _frames(1)
	_press(at, false)
	await _frames(40)
	await _shot("escape_3_after_click")
	_info("try 1: the press moved the camera %.2f (no glide was going: the click is 2 s after Esc); the land under the card there is '%s'" % [at_press.distance_to(before), under])
	_info("try 3: after the click the selected province is '%s' (was '%s'), the card %s, the camera moved %.1f" % [map.selected_province_id, province_before, map.cards.visible, _rig_target().distance_to(before)])
	_check(map.selected_province_id == province_before and map.selected_army_id == "kingdom-1", "the click where the card is lands on the card: the selection stays (%s, %s)" % [map.selected_province_id, map.selected_army_id])
	_check(_rig_target().distance_to(before) < 0.5, "and the camera stays where it was (moved %.1f)" % _rig_target().distance_to(before))


# --- item 4: a press stops a glide where it is ---------------------------------------------------------------------------------------

## The director's candidate: Board3D's press snapped the camera to the end of a glide still under way, so the click picked what was under
## the pointer after the jump. A double-click (or a selection framed in view) starts a glide; a click during it lands on what was under
## the pointer when it was pressed.
func _a_press_stops_the_glide(board: Board3D) -> void:
	var map := game.map
	map.select_province("goldmead", false)
	await _frames(10)
	board.fit_whole(true)
	await _frames(10)
	board.focus_on("ashgate")  # the glide a double-click starts
	await _frames(2)
	var to_local: Transform2D = board.get_global_transform().affine_inverse()
	var at: Vector2 = board.get_global_transform() * board.project(board.wv.terrain.centre_of("larkhill"))
	_motion(at)
	await _frames(1)
	var under := board.pick_province(to_local * at)
	var rig_before := _rig_target()
	_press(at, true)
	await _frames(1)
	var moved := _rig_target().distance_to(rig_before)
	_press(at, false)
	await _frames(6)
	_info("the press moved the camera %.1f; under the pointer at the press: '%s'; selected: '%s'" % [moved, under, map.selected_province_id])
	_check(not under.is_empty() and map.selected_province_id == under, "a click during a glide selects what was under the pointer when it was pressed (%s, got %s)" % [under, map.selected_province_id])
	_check(moved < 2.0, "the press doesn't jump the camera to the glide's end (moved %.1f)" % moved)
	# The same on an army's plate, which takes the press itself. (The check above met the plate's edge in some runs and the land in others,
	# and failed only then: the plates never stopped the glide.)
	board.fit_whole(true)
	await _frames(10)
	board.focus_on("ashgate")
	await _frames(2)
	var plate: Control = board.overlay._army_plates.get("free-larkhill")
	_check(plate != null and plate.is_visible_in_tree(), "Larkhill's army has a plate")
	if plate == null:
		return
	_motion(plate.get_global_rect().get_center())
	await _frames(1)
	at = plate.get_global_rect().get_center()  # where it is as the button goes down: it slides with the land
	rig_before = _rig_target()
	_press(at, true)
	await _frames(1)
	moved = _rig_target().distance_to(rig_before)
	_press(at, false)
	_check(moved < 0.5, "a press on an army's plate stops the glide too (moved %.1f)" % moved)
