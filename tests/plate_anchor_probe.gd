extends SceneTree
## The live half of tests/test_plate_anchors.gd (newcomer round 6, t12 and t20: on Noonfork, Paleford's army plates stood beside Gloamwood's
## name). Not a test file (no "test_" prefix): a real (headless) main loop with a whole game screen on the 3D board, because the runner's
## tests run before the scene tree is live. For every registered map (MapRegistry.ids()), seated as full as it seats, with one army in
## every province (the factions in turn) and the whole map framed at 1600x900:
##   * every army's figures stand on its own province's land;
##   * every army plate (and "+N" chip) shown is on its own province's land: the ground under its middle and under its foot (the middle
##     of its lower edge, where it points at its army) is that province's;
##   * and it reads as that province's: no other province's name plate is nearer to it than its own (BoardOverlay.reads_as).
## It prints one PASS or FAIL line a check and a last line, "ANCHOR_PROBE OK" or "ANCHOR_PROBE FAILED n". Never touches the player's
## settings or saves (a scratch folder under user://).
##
##   godot --headless --path . --script res://tests/plate_anchor_probe.gd

const SCRATCH := "user://plate_anchor_probe"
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
	for map_id in MapRegistry.ids():
		await _map(String(map_id))
	var failed := results.filter(func(r): return String(r).begins_with("FAIL"))
	print("ANCHOR_PROBE ", "OK" if failed.is_empty() else "FAILED %d" % failed.size())
	game.queue_free()
	await process_frame
	quit()


func _map(map_id: String) -> void:
	var players: Array = ["kingdom", "beasts", "candlewake"].slice(0, MapRegistry.seats(map_id))
	var ai := {}
	for fid in players.slice(1):
		ai[fid] = "normal"
	game.start_game({"players": players, "seed": 5, "map": map_id, "ai": ai})
	await _frames(4)
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	var s: GameState = game.session.state()
	var kept: Array[Army] = []
	for a in s.armies:
		if a.ruler != null:
			kept.append(a)  # the rulers stay where they are (none without rulers)
	s.armies = kept
	var k := 0
	for p in s.provinces:
		var fid: String = players[k % players.size()]
		k += 1
		var a := Army.new()
		a.id = s.new_army_id(fid)
		a.owner = fid
		a.location = p.id
		for i in 8:
			a.units.append(Unit.new(s.find_faction(fid).unit_types[0], fid))
		if WickRules.has_wick(fid):
			a.flame = 3  # a Wick faction's army burns (CW-1)
		s.armies.append(a)
	game.map.set_state(s, game.map.viewing_faction_id)
	var board: Board3D = game.map.board
	var t0 := Time.get_ticks_msec()
	while not board.prepared and float(Time.get_ticks_msec() - t0) / 1000.0 < 120.0:
		await create_timer(0.1).timeout
	await _frames(4)
	board.fit_whole(true)
	var ov = board.overlay
	await _settle(ov)
	var t = board.wv.terrain
	var shown := 0
	for a in s.armies:
		var at: Vector3 = board.armies.army_anchor(a.id)
		_check(at.x > -9999 and t.province_at(Vector2(at.x, at.z)) == a.location, "%s: %s's figures stand on %s's land" % [map_id, a.id, a.location])
	for id in ov._army_plates:
		var pc: Control = ov._army_plates[id]
		if not pc.is_visible_in_tree():
			continue
		shown += 1
		_plate(map_id, String(id), String(ov._army_group[id]).get_slice("|", 0), Rect2(pc.position, pc.size), board, ov)
	for key in ov._stack_chips:
		var chip: Control = ov._stack_chips[key]
		if chip.is_visible_in_tree():
			_plate(map_id, "the +N chip of " + String(key), String(key).get_slice("|", 0), Rect2(chip.position, chip.size), board, ov)
	_check(shown >= s.provinces.size() / 2, "%s: the plates show (%d)" % [map_id, shown])


## Waits until the plates stand still. It waited 30 frames, and a headless frame takes no fixed time: on a busy machine (the whole suite
## running beside it) the armies' far-zoom stands were still blending in when the positions were read, and the plates, which hang from
## the armies' anchors, were read in mid-move: a different plate failed each time, and never when the probe ran alone (12-23, two of
## five full runs). Now: real time passes (the blend is timed in seconds), and the positions must read the same three times running.
func _settle(ov) -> void:
	var last := ""
	var same := 0
	for i in 80:
		await create_timer(0.1).timeout
		await _frames(2)
		var now := ""
		for id in ov._army_plates:
			var pc: Control = ov._army_plates[id]
			now += "%s:%s:%s;" % [id, pc.position.round(), pc.is_visible_in_tree()]
		same = same + 1 if now == last else 0
		last = now
		if same >= 3:
			return


func _plate(map_id: String, what: String, loc: String, r: Rect2, board: Board3D, ov) -> void:
	var foot := Vector2(r.get_center().x, r.end.y - 1.0)
	_check(board.province_at(r.get_center()) == loc and board.province_at(foot) == loc, "%s: %s is on %s's land: %s (middle over %s, foot over %s)" % [
		map_id, what, loc, r, board.province_at(r.get_center()), board.province_at(foot)])
	var nearest := ""
	var gap := INF
	for pid in ov._plates:
		var nr: Rect2 = ov.name_rect(String(pid))
		if nr.size.x > 0.0 and ov._rect_gap(r, nr) < gap:
			gap = ov._rect_gap(r, nr)
			nearest = String(pid)
	_check(ov.reads_as(r, loc), "%s: %s reads as %s's: the nearest name is %s's" % [map_id, what, loc, nearest])
