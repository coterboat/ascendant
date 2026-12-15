extends SceneTree
## The live half of tests/test_plate_stack.gd. Not a test file (no "test_" prefix): the test runs it in a child Godot process, because
## the runner's tests run before the scene tree is live (no layout pass, no event routed). A real (headless) main loop with a whole game
## screen on the 3D board, loaded from newcomer round 4's turn-11 autosave (tests/fixtures/saves/newcomer4_turn11.json): five armies of
## the Clans at Stonegate on the north coast, three of the Crown's at Crownkeep. Newcomer round 4 (turns 11-12): the five plates stood
## in a column above Stonegate, out over the sea.
##   * at 1600x900 and 1280x720, every army plate is on its own province's land (its middle over it, no corner over the sea), no two
##     army plates overlap, and none covers a province's name plate;
##   * a province's three or more armies of one owner show as the lead plate (a ruler's army, or the selected one) and a "+N" chip whose
##     hover names the armies it folds;
##   * hovering the chip (a real pointer) shows every plate of the group, the chip staying put; a click on one of them selects its army;
##     the pointer leaving folds them again.
## It prints one PASS or FAIL line a check and a last line, "STACK_PROBE OK" or "STACK_PROBE FAILED n". Never touches the player's
## settings or saves (they go to a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/plate_stack_probe.gd

const SCRATCH := "user://plate_stack_probe"
const SAVE := "res://tests/fixtures/saves/newcomer4_turn11.json"
var game: GameScreen
var ov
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


func _check(ok: bool, what: String) -> void:
	results.append("%s %s" % ["PASS" if ok else "FAIL", what])
	print(results.back())


func _run() -> void:
	await process_frame
	var gs := GameSettings.new(SCRATCH.path_join("settings.cfg"))
	gs.set_board("3d")
	gs.save()
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	root.size = Vector2i(1600, 900)
	root.add_child(game)
	await process_frame
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(game.load_game(save).is_empty(), "the round-4 turn-11 save loads")
	await _frames(2)
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	var board: Board3D = game.map.board
	var t0 := Time.get_ticks_msec()
	while not board.prepared and float(Time.get_ticks_msec() - t0) / 1000.0 < 120.0:
		await create_timer(0.1).timeout
	await _frames(10)
	ov = board.overlay
	var map := game.map
	var stack: Array = map.state.armies.filter(func(a): return a.location == "stonegate").map(func(a): return String(a.id))
	_check(stack.size() >= 4, "the save has its stack at Stonegate: %s" % [stack])
	map.select_province("greenglade", false)
	await _frames(12)
	_plates_on_land("1600x900")
	await _fold_and_open(map, stack)
	root.size = Vector2i(1280, 720)
	await _frames(20)
	board.fit_whole(true)
	await _frames(20)
	_plates_on_land("1280x720")
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("STACK_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()


func _shown() -> Dictionary:
	var out := {}
	for id in ov._army_plates:
		var pc: Control = ov._army_plates[id]
		if pc.is_visible_in_tree():
			out[String(id)] = Rect2(pc.position, pc.size)
	return out


func _plates_on_land(at: String) -> void:
	var shown := _shown()
	_check(not shown.is_empty(), "%s: army plates show" % at)
	for id in shown:
		var loc := String(ov._army_group[id]).get_slice("|", 0)
		var r: Rect2 = shown[id]
		_check(ov.on_province(r, loc), "%s: %s's plate is on %s's land: %s" % [at, id, loc, r])
		for other in shown:
			if String(other) > String(id):
				_check(not (shown[other] as Rect2).intersects(r), "%s: %s and %s don't overlap" % [at, id, other])
		var covered := []
		for pid in ov._plates:
			var name_label: Control = ov._plates[pid]["name"]
			if name_label.is_visible_in_tree():
				var nr := Rect2(name_label.get_global_rect().position - ov.get_global_rect().position, name_label.size)
				if nr.intersects(r):
					covered.append(pid)
		_check(covered.is_empty(), "%s: %s's plate leaves every province's name clear: %s" % [at, id, covered])
	for key in ov._stack_chips:
		var chip: Control = ov._stack_chips[key]
		if chip.is_visible_in_tree():
			_check(ov.on_province(Rect2(chip.position, chip.size), String(key).get_slice("|", 0)), "%s: %s's chip is on its land" % [at, key])


func _fold_and_open(map, stack: Array) -> void:
	var chip: Control = ov._stack_chips.get("stonegate|beasts")
	_check(chip != null and chip.is_visible_in_tree(), "Stonegate's armies fold behind a chip")
	if chip == null:
		return
	var count := (chip.find_child("Count", true, false) as Label).text
	_check(count == "+%d" % (stack.size() - 1), "it says how many more: %s" % count)
	_check(chip.find_child("StackMark", true, false) != null, "by a stack of little plates: more armies, not more fighters")
	_check(String(chip.tooltip_text).begins_with("+%d armies here" % (stack.size() - 1)), "its hover says armies: %s" % String(chip.tooltip_text).left(40))
	var shown := _shown()
	var here := stack.filter(func(id): return shown.has(id))
	_check(here.size() == 1, "one plate of the stack shows: %s" % [here])
	var lead: Army = map.state.find_army(String(here[0])) if here.size() == 1 else null
	_check(lead != null and lead.ruler != null, "the ruler's (a ruler is never folded away)")
	var tip := String(chip.tooltip_text).replace("\n", " ")
	var named := true
	for id in stack:
		var a: Army = map.state.find_army(String(id))
		if a != null and a.ruler == null:
			named = named and tip.contains(ov.plate_text(map.state, a))
	_check(named and tip.contains("Hover it to show their plates"), "its hover names what it folds: %s" % tip.left(160))
	var at := chip.get_global_rect()
	_motion(at.get_center())
	await _frames(8)
	_check(root.gui_get_hovered_control() == chip, "the pointer is on the chip (its hover shows): %s" % root.gui_get_hovered_control())
	shown = _shown()
	_check(stack.all(func(id): return shown.has(id)), "hovering the chip shows every plate of the stack: %s" % [shown.keys()])
	_check(chip.get_global_rect().grow(0.5).encloses(Rect2(at.get_center(), Vector2.ZERO)) and chip.get_global_rect().position.distance_to(at.position) < 1.5, "the chip stays put under the pointer: %s, was %s" % [chip.get_global_rect(), at])
	var pick := ""
	for id in stack:
		if id != here[0] and shown.has(id):
			pick = String(id)
			break
	_check(not pick.is_empty(), "a folded plate to click")
	if pick.is_empty():
		return
	# the pointer goes up the opened group to the plate, as a hand would, and clicks it
	var target: Vector2 = (ov._army_plates[pick] as Control).get_global_rect().get_center()
	for k in 4:
		_motion(at.get_center().lerp(target, (k + 1) / 4.0))
		await _frames(2)
	_check(_shown().has(pick), "the group stays open on the way to a plate")
	await _click(target)
	await _frames(8)
	_check(map.selected_army_id == pick, "a click on an opened plate selects its army: %s (wanted %s)" % [map.selected_army_id, pick])
	# newcomer round 5: in the opened group every click selects exactly the army under the pointer, the selected one's plate too; a click
	# on the "+N" chip itself selects nothing (it went through to the board and picked whatever figures stood under it)
	await _frames(4)
	if _shown().has(pick):
		await _click((ov._army_plates[pick] as Control).get_global_rect().get_center())
		await _frames(8)
		_check(map.selected_army_id == pick, "a second click on the selected army's opened plate keeps that army: %s (wanted %s)" % [map.selected_army_id, pick])
	var other := ""
	shown = _shown()
	for id in stack:
		if id != pick and shown.has(id):
			other = String(id)
	_check(not other.is_empty(), "the group is still open, with another plate to click: %s" % [shown.keys()])
	if not other.is_empty():
		await _click((ov._army_plates[other] as Control).get_global_rect().get_center())
		await _frames(8)
		_check(map.selected_army_id == other, "a click on another opened plate selects that one: %s (wanted %s)" % [map.selected_army_id, other])
	var chip_now: Control = ov._stack_chips.get("stonegate|beasts")
	var before := String(map.selected_army_id)
	if chip_now != null and chip_now.is_visible_in_tree():
		await _click(chip_now.get_global_rect().get_center())
		await _frames(8)
		_check(map.selected_army_id == before and map.cards.mode == "army", "a click on the +N chip selects nothing else: %s (was %s)" % [map.selected_army_id, before])
		_check(stack.all(func(id): return _shown().has(id)), "and the group shows open")
	if not other.is_empty():
		pick = other
	_motion(Vector2(root.size.x - 40, root.size.y * 0.5))
	await _frames(8)
	shown = _shown()
	_check(stack.filter(func(id): return shown.has(id)) == [pick], "the pointer gone, the stack folds again behind the selected army's plate: %s" % [shown.keys()])
	# the folded group's lead plate (the selected army's): a second click still goes on to the next army there
	var lead_spot: Control = ov._army_plates.get(pick)
	if lead_spot != null and lead_spot.is_visible_in_tree():
		_check(ov.plate_cycles(pick), "the folded group's lead plate goes round on a second click")
		await _click(lead_spot.get_global_rect().get_center())
		await _frames(8)
		_check(map.selected_army_id != pick and map.armies_sharing(pick).has(map.selected_army_id), "it selects the next army there: %s (was %s)" % [map.selected_army_id, pick])
		_motion(Vector2(root.size.x - 40, root.size.y * 0.5))
		await _frames(8)
	map.select_province("greenglade", false)
	await _frames(8)
