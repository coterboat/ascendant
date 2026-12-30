extends SceneTree
## 12-30: the army cards at rest (nothing hovered) and the army setup screen, on the real game screen: a crowded capital with the ruler, two
## commanders and a garrison. Staged positions, never a game as played. Windowed only.
##   $GODOT --path . --resolution 1600x900 -s res://tools/shots/army_setup_shots.gd -- --out=DIR [--faction=kingdom]
const THREE := ["kingdom", "beasts", "candlewake"]

var out := ""
var me := "kingdom"
var game: GameScreen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--faction="):
			me = a.trim_prefix("--faction=")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run()


func _shot(name: String) -> void:
	await create_timer(2.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _press(node_name: String) -> bool:
	var found := root.find_children(node_name, "Button", true, false).filter(func(x): return x.is_visible_in_tree())
	if found.is_empty():
		print("no button ", node_name)
		return false
	var b: Button = found[0]
	if b.toggle_mode:
		b.button_pressed = true
	else:
		b.pressed.emit()
	return true


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	var ai := {}
	for fid in THREE:
		if fid != me:
			ai[fid] = "normal"
	game.start_game({"players": THREE, "seed": 7, "map": "noonfork", "ai": ai, "rulers": true, "paths": true, "magic": true, "sieges": true,
		"independents": true, "fog": true, "land_win": true, "officers": true, "led_march": true, "builds": {}})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	var s: GameState = game.session._state  # the true board: the map only shows a copy, and moves are played on this one
	var f := s.find_faction(me)
	RulerRules.ruler_army(s, me).location = f.capital
	for a in s.armies:
		if a.owner == me and a.ruler == null:
			for k in [0, 0, 0, 1, 1, 2, 0, 1]:
				a.units.append(Unit.new(f.unit_types[k], me))
			if a.commander != null and a.commander.given_name.is_empty():
				a.commander.given_name = OfficerRules.next_name(s, f, a.commander.type)
	_army(s, [0, 1, 1], 2)
	_army(s, [0, 0, 1], -1)
	_army(s, [2, 0], -1)
	game.session._fog_cache.clear()
	game.map.set_state(game.session.state_for(me), me)
	game.map.select_army(RulerRules.ruler_army(s, me).id)
	await _shot("%s_1_ruler_card" % me)
	var mine: Array = s.armies.filter(func(a): return a.owner == me and a.commander != null)
	game.map.select_army(mine[0].id)
	await _shot("%s_2_army_card" % me)
	if not "army_setup" in game.map:
		quit()
		return
	game.map.army_setup.open(f.capital)
	await _shot("%s_3_setup" % me)
	game.map.army_setup.pick_kind(mine[0].id, f.unit_types[0].id)
	await _shot("%s_4_picked" % me)
	for box in game.map.army_setup.row_nodes:
		if bool(box.row.garrison) and box.move_button.visible:
			game.map.army_setup.move_to(box.row)
			break
	await _shot("%s_5_moved" % me)
	game.map.army_setup.close()
	var loose: Array = game.session.state_for(me).armies.filter(func(a): return a.owner == me and a.commander == null and a.ruler == null \
		and OfficerRules.needs_leader(s, s.find_army(a.id)))
	if not loose.is_empty():
		game.map.select_army(loose[-1].id)
		await _shot("%s_6_nobody_leads" % me)
	quit()


func _army(s: GameState, kinds: Array, leader: int) -> void:
	var f := s.find_faction(me)
	var a := Army.new()
	a.id = s.new_army_id(me)
	a.owner = me
	a.location = f.capital
	for k in kinds:
		a.units.append(Unit.new(f.unit_types[k], me))
	if leader >= 0:
		a.commander = Unit.new(OfficerRules.kinds(f)[leader], me)
		a.commander.given_name = OfficerRules.next_name(s, f, a.commander.type)
	WickRules.light(s, a)
	s.armies.append(a)
