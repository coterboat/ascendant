extends SceneTree
## Before/after pictures for the 12-17 ticket run (docs/cloud-run-1217-tickets.md). A real window (not --headless: it needs pixels), a whole
## game screen on the 3D board, staged through the map screen's own order API, one scene a ticket. It uses nothing a ticket added, so the
## same script runs on the commit before a ticket for the "before" picture.
##
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . --script res://tools/shots/ticket_shots.gd -- \
##       --scene=01 --scale=1.25 --out=/abs/dir --tag=after
##
## --scale: the interface size (1.0, or 1.25 for "125%"). --save=res://...json loads that save instead of the scene's default.
## Never touches the player's settings or saves (a scratch folder under user://).

const SCRATCH := "user://ticket_shots"
const SAVE_22 := "res://tests/fixtures/saves/newcomer5_turn22.json"
const SAVE_11 := "res://tests/fixtures/saves/newcomer4_turn11.json"

var game: GameScreen
var out := ""
var tag := "shot"
var scene := "01"
var scale := 1.0
var save_path := ""


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	GameSettings.default_path = SCRATCH.path_join("settings.cfg")
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(8)
	var img := root.get_texture().get_image()
	var path := out.path_join("%s_%s_%s_%d.png" % [scene, name, tag, int(round(scale * 100.0))])
	img.save_png(path)
	print("SHOT ", path)


func _motion(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m, true)


func _click(p: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	_motion(p)
	await _frames(3)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = p
		e.global_position = p
		root.push_input(e, true)
		await _frames(2)
	await _frames(4)


func _load(path: String) -> void:
	var gs := GameSettings.new(SCRATCH.path_join("settings.cfg"))
	gs.set_board("3d")
	gs.save()
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	root.size = Vector2i(1600, 900)
	root.content_scale_factor = scale
	root.add_child(game)
	await process_frame
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var why: String = game.load_game(save)
	if not why.is_empty():
		print("LOAD FAILED ", why)
	await _frames(2)
	await _ready_board()


func _start(config: Dictionary) -> void:
	var gs := GameSettings.new(SCRATCH.path_join("settings.cfg"))
	gs.set_board("3d")
	gs.save()
	game = load("res://ui/game_screen.tscn").instantiate()
	game.autosave_enabled = false
	game.save_store = SaveStore.new(SCRATCH.path_join("saves"))
	game.start_game(config)
	root.size = Vector2i(1600, 900)
	root.content_scale_factor = scale
	root.add_child(game)
	await _ready_board()


func _ready_board() -> void:
	if game.handoff.visible:
		game.handoff.ready_button.pressed.emit()
	var board: Board3D = game.map.board
	var t0 := Time.get_ticks_msec()
	while board != null and not board.prepared and float(Time.get_ticks_msec() - t0) / 1000.0 < 240.0:
		await create_timer(0.1).timeout
	await _frames(10)
	if game.chronicle_hud.is_open():
		game.chronicle_hud.close()
	if game.map.cards != null and game.map.cards.marching:
		game.map.disarm_move()
	await _frames(20)


func _key(code: Key) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await _frames(2)


func _me() -> String:
	return String(game.map.viewing_faction_id)


func _run() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--scene="):
			scene = s.trim_prefix("--scene=")
		elif s.begins_with("--scale="):
			scale = float(s.trim_prefix("--scale="))
		elif s.begins_with("--out="):
			out = s.trim_prefix("--out=")
		elif s.begins_with("--tag="):
			tag = s.trim_prefix("--tag=")
		elif s.begins_with("--save="):
			save_path = s.trim_prefix("--save=")
	DirAccess.make_dir_recursive_absolute(out)
	if has_method("_scene_" + scene):
		await call("_scene_" + scene)
	else:
		print("NO SCENE ", scene)
	game.queue_free()
	await process_frame
	quit()


# --- scenes ---------------------------------------------------------------------------------------------------------

## Ticket 01: four marches, then the second cancelled. Before: the numbers move up. After: they stay, and the tray shows the gap.
func _scene_01() -> void:
	await _load(save_path if not save_path.is_empty() else SAVE_11)
	await _key(KEY_ESCAPE)
	var st: GameState = game.map.state
	var given := 0
	for a in st.armies:
		if a.owner != _me() or given >= 4:
			continue
		var ns: Array = st.find_province(a.location).neighbors
		for k in ns.size():
			if String(game.map.queue_move(a.id, String(ns[(k + given) % ns.size()]))).is_empty():
				given += 1
				break
	print("INFO marches given: ", given)
	await _frames(30)
	await _shot("four")
	game.map.cancel_order(1)
	await _frames(30)
	await _shot("cancelled")
	var tray = game.map.table().tray_slot()
	if tray.tokens().size() > 1:
		_motion((tray.tokens()[1] as Control).get_global_rect().get_center())
		await create_timer(1.5).timeout
		await _shot("hover")


## Ticket 08: a game of three on Noonfork, the whole board in view (the three capitals, equally far from the middle).
func _scene_08() -> void:
	await _start({"players": ["kingdom", "beasts", "candlewake"], "seed": 4, "map": "noonfork", "sieges": true, "independents": true,
		"ai": {"beasts": "normal", "candlewake": "normal"}})
	await _key(KEY_ESCAPE)
	await _frames(30)
	await _shot("board")


## Up to `n` marches for the viewer's armies, each to a different neighbour where it can. Returns how many were given.
func _marches(n: int) -> int:
	var st: GameState = game.map.state
	var given := 0
	for a in st.armies:
		if a.owner != _me() or given >= n:
			continue
		var ns: Array = st.find_province(a.location).neighbors
		for k in ns.size():
			if String(game.map.queue_move(a.id, String(ns[(k + given) % ns.size()]))).is_empty():
				given += 1
				break
	return given


## Ticket 10: ten orders at 125% (four marches, six recruits of two units in turn), the pointer resting on the tray. Before: one
## token's tooltip. After: the list of every order in words.
func _scene_10() -> void:
	await _load(save_path if not save_path.is_empty() else SAVE_11)
	await _key(KEY_ESCAPE)
	var marches := await _marches(4)
	var types: Array = game.map.orders.recruitable_types()
	var recruits := 0
	for i in 8:
		if String(game.map.queue_recruit(String(types[i % mini(2, types.size())].id))).is_empty():
			recruits += 1
	print("INFO marches ", marches, " recruits ", recruits)
	await _frames(30)
	await _shot("tray")
	var tray = game.map.table().tray_slot()
	_motion((tray.tokens()[2] as Control).get_global_rect().get_center())
	await create_timer(1.6).timeout
	await _shot("hover")


## Ticket 05: a province card and an army card at rest (the "More" cue under or over the last line).
func _scene_05() -> void:
	await _load(save_path if not save_path.is_empty() else SAVE_11)
	await _key(KEY_ESCAPE)
	var st: GameState = game.map.state
	var f = st.find_faction(_me())
	game.map.select_province(f.capital)
	await _frames(30)
	await _shot("province")
	for a in st.armies:
		if a.owner == _me():
			game.map.select_army(a.id)
			break
	await _frames(30)
	await _shot("army")


## An enemy army of `n` of its first unit kind in province `pid` (for the danger and strength scenes).
func _enemy_stack(pid: String, n: int, kind_index: int = 0) -> Army:
	var st: GameState = game.map.state
	var foe := ""
	for f in st.factions:
		if f.id != _me():
			foe = f.id
			break
	var a := Army.new()
	a.id = st.new_army_id(foe)
	a.owner = foe
	a.location = pid
	var f2 = st.find_faction(foe)
	for i in n:
		a.units.append(Unit.new(f2.unit_types[mini(kind_index, f2.unit_types.size() - 1)], foe))
	st.armies.append(a)
	return a


## Ticket 07: the ruler's army with a big mixed enemy stack next door (a game without fog, so the danger is plain); the card's danger line.
func _scene_07() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 5, "rulers": true, "sieges": true, "ai": {"beasts": "normal"}})
	await _key(KEY_ESCAPE)
	var st: GameState = game.map.state
	var mine: Army = null
	for a in st.armies:
		if a.owner == _me() and a.ruler != null:
			mine = a
			break
	if mine == null:
		mine = st.find_army("kingdom-1")
	var next_door: String = String(st.find_province(mine.location).neighbors[0])
	var foe := _enemy_stack(next_door, 14, 0)
	var types = st.find_faction(foe.owner).unit_types
	for k in [1, 2, 3]:
		for i in 6:
			foe.units.append(Unit.new(types[mini(k, types.size() - 1)], foe.owner))
	game.map.set_state(st, _me())
	await _frames(20)
	game.map.select_army(mine.id)
	await _frames(40)
	await _shot("danger")


## Ticket 16: one of your armies selected with three rival stacks of different kinds in view; which can you beat, without hovering?
func _scene_16() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 5, "sieges": true, "ai": {"beasts": "normal"}})
	await _key(KEY_ESCAPE)
	var st: GameState = game.map.state
	var mine: Army = st.find_army("kingdom-1")
	var near: Array = st.find_province(mine.location).neighbors
	var other: Array = st.find_province(String(near[0])).neighbors
	_enemy_stack(String(near[0]), 30, 0)
	_enemy_stack(String(near[1]) if near.size() > 1 else String(other[0]), 5, 1)
	_enemy_stack(String(other[other.size() - 1]), 1, 2)
	game.map.set_state(st, _me())
	await _frames(20)
	game.map.select_army(mine.id)
	await create_timer(6.0).timeout
	await _shot("odds")


## Ticket 06: the offer after three skipped playbacks (a notice with "Skip it from now on"), then Settings' Turn playback row.
func _scene_06() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 5, "ai": {"beasts": "normal"}})
	await _key(KEY_ESCAPE)
	GameSettings.reset_hint(GameScreen.SKIP_OFFER_HINT)
	for i in 3:
		game.note_playback(true)
	await _frames(30)
	await _shot("offer")
	game._on_notice_ok()
	game.open_settings()
	await _frames(30)
	await _shot("settings")


## Ticket 02 (the small step): the recruit panel on the turn after a turn that recruited, with "Repeat last turn: ...".
func _scene_02() -> void:
	await _start({"players": ["kingdom", "beasts"], "seed": 5, "sieges": true, "ai": {"beasts": "normal"}})
	await _key(KEY_ESCAPE)
	var f = game.map.state.find_faction(_me())
	var unit: String = f.unit_types[0].id
	game.map.queue_recruits(unit, "", 3)
	game.map.queue_recruits(String(f.unit_types[1].id), "", 2)
	game.end_turn()
	for i in 40:
		await _frames(30)
		if game.map.board.is_playing():
			game.map.board.skip_playback()
		elif i > 3:
			break
	await _frames(60)
	if game.chronicle_hud.is_open():
		game.chronicle_hud.close()
	game.close_turn_report()
	game.map.select_province(game.map.state.find_faction(_me()).capital)
	await _frames(20)
	var open := game.map.details.find_children("RecruitButton", "Button", true, false)
	if not open.is_empty():
		(open[0] as Button).button_pressed = true
	await _frames(30)
	await _shot("panel")
	var rep := game.map.details.find_children("RepeatLastRecruits", "Button", true, false)
	if not rep.is_empty():
		(rep[0] as Button).pressed.emit()
	await _frames(30)
	await _shot("repeated")
