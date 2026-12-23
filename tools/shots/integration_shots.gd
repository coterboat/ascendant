extends SceneTree
## 12-23 (docs/cloud-run-1222-play.md): every lane's screen on the merged branch, wearing one faction's look. One game of three on
## Noonfork with the new game screen's own defaults, played from `--faction`'s seat. STAGED for the pictures: the seat starts with
## gold for a hire and a full research pool, and marches on a neighbour on turn 1 so that there is a battle to watch; the
## announcement is the game's own when one comes up, a made-up "research done" otherwise (the log line says which). Dev tool only.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/shots/integration_shots.gd -- \
##       --out=DIR --faction=kingdom|beasts|candlewake|setup
##   --faction=setup: the new game screen, as it opens and with three seats, the preview and the pace list.
## Writes DIR/<faction>_<n>_<screen>.png.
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
	GameSettings.default_path = out.path_join("settings_%s.cfg" % me)
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog", GameScreen.FIRST_WATCH_HINT]:
		GameSettings.mark_hint_seen(h)
	var gs := GameSettings.load_from()
	gs.playback_speed = 4
	gs.save()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1600, 900)
	root.gui_embed_subwindows = true
	if me == "setup":
		_setup()
	else:
		_run()


func _shot(name: String, wait: float = 1.5) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [me, name]))
	print("shot ", me, " ", name)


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


func _setup() -> void:
	await process_frame
	var ng: NewGameScreen = load("res://ui/new_game_screen.tscn").instantiate()
	root.add_child(ng)
	await process_frame
	await _shot("1_newgame_as_it_opens")
	ng.set_preview(true)
	ng.set_map("noonfork")
	ng._refresh()
	await _shot("2_newgame_three_seats")
	ng.pace_picker.show_popup()
	await _shot("3_newgame_pace_list")
	print("config ", ng.config().keys())
	quit()


func _end_turn() -> void:
	game.end_turn()
	await create_timer(0.5).timeout
	var waited := 0.0
	while game.map.board != null and game.map.board.is_playing() and waited < 90.0:
		await create_timer(0.25).timeout
		waited += 0.25
	await create_timer(0.8).timeout


func _mine() -> Array:
	return game.map.state.armies.filter(func(a): return a.owner == me)


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	HeraldSettings.default_mode = "all"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	var ai := {}
	for fid in THREE:
		if fid != me:
			ai[fid] = "normal"
	var config := {"players": THREE, "seed": 7, "map": "noonfork", "ai": ai, "land_win": true, "officers": NewGameScreen.OFFICERS_DEFAULT,
		"healing": MendData.default_rules(), "pace": PaceData.DEFAULT, "builds": {}}
	config.merge(NewGameScreen.default_systems())
	if DefenseRules.DEFAULT:
		config["defense"] = true
	game.start_game(config)
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	var truth: GameState = game.session._state
	truth.find_faction(me).research_points = 500  # staged: see the header
	truth.find_faction(me).gold = 160
	game.session._fog_cache = {}
	game.map.set_state(game.session.state_for(me), me)
	game.dismiss_turn_start()
	print("look shown: '", FactionSkin.shown(), "'")
	var f: Faction = game.map.state.find_faction(me)

	# 1: the map with a province card
	game.map.select_province(f.capital)
	await _shot("1_map_province_card")

	# 2: an army card, with whoever leads it
	var led: Array = _mine().filter(func(a): return a.commander != null)
	var plain: Array = _mine().filter(func(a): return a.ruler == null)
	var shown: Army = led[0] if not led.is_empty() else (plain[0] if not plain.is_empty() else _mine()[0])
	game.map.select_army(shown.id)
	await _shot("2_army_card")

	# 3: the Armies panel, with a march given from it
	game.map.army_view.open()
	var here: Province = game.map.state.find_province(shown.location)
	var target := ""
	for pid in here.neighbors:
		var p: Province = game.map.state.find_province(String(pid))
		if p != null and String(p.owner) != me:
			target = String(pid)
			break
	if not target.is_empty():
		game.map.army_view._march(shown.id, target)
		print("marching on ", target)
	await _shot("3_armies_panel")
	game.map.army_view.close()

	# 4: the recruit panel with the commanders to hire
	game.map.select_province(f.capital)
	await create_timer(0.5).timeout
	_press("RecruitButton")
	await _shot("4_recruit_hire_row")
	if OfficerRules.in_play(game.map.state):
		_press("Hire_%s" % OfficerRules.kinds(f)[0].id)
	await _shot("4b_recruit_hired", 0.8)
	game.map.select_province("")

	# 5: the research screen with its queue
	var hud := game.research_hud
	hud.open_panel()
	await create_timer(0.3).timeout
	if hud.panel != null:
		var open_now: Array = hud.panel.buttons.keys().filter(func(k): return hud.panel.buttons[k].is_visible_in_tree() and not hud.panel.buttons[k].disabled)
		if not open_now.is_empty():
			hud.panel.buttons[open_now[0]].pressed.emit()
			await create_timer(0.3).timeout
		if hud.preview != null and hud.preview.visible:
			print("an oath preview came up; left as it is")
		var queued := 0
		for nid in hud.panel.queue_buttons.keys():
			var qb: Button = hud.panel.queue_buttons[nid]
			if queued < 3 and is_instance_valid(qb) and qb.is_visible_in_tree() and not qb.disabled:
				qb.pressed.emit()
				queued += 1
				await create_timer(0.2).timeout
		print("research queued: ", queued)
	await _shot("5_research_queue")
	hud.close_all()

	# 6: the Plan
	game.plan_hud.open_plan()
	await _shot("6_plan")
	game.chronicle_hud.close()

	# 7: an announcement panel
	await _end_turn()
	print("after the turn: people at the table ", game.session.human_seats(), ", fallen ", game.session.fallen_order(), ", watching ", game.is_watching(), ", game over ", game.session.is_over())
	if not game.herald_hud.is_up():
		var s := game.session.state_for(me)
		game.herald_hud._ensure_panel()
		game.herald_hud._seat = me
		game.herald_hud.panel.present(Herald.build({"turn": 1, "events": [
			{"type": "captured", "factions": [me, ""], "provinces": [target], "numbers": {"fort_level": 1, "recruit_from": 3}}]}, s, me))
		print("announcement: staged (none came up by itself)")
	else:
		print("announcement: the game's own")
	await _shot("7_announcement")
	if game.herald_hud.is_up():
		game.herald_hud.panel.skip_rest()

	# 8: the turn's report in the Chronicle, then a battle
	game.chronicle_hud.open()
	await _shot("8_chronicle")
	game.chronicle_hud.close()
	var battles: Array = []
	for turn in 4:
		battles = BattleHost.watchable(BattleHost.battles_of(game._report().get("events", []), me), true)
		if not battles.is_empty():
			break
		for a in _mine():
			if a.ruler == null and game.map.orders != null:
				var at: Province = game.map.state.find_province(a.location)
				for pid in at.neighbors:
					var p2: Province = game.map.state.find_province(String(pid))
					if p2 != null and String(p2.owner) != me:
						game.map.select_army(a.id)
						game.map.queue_move(a.id, String(pid))
						break
		await _end_turn()
		if game.herald_hud.is_up():
			game.herald_hud.panel.skip_rest()
	if battles.is_empty():
		print("no battle of this seat's in four turns")
	else:
		var why: String = game.watch_battle(battles[0])
		print("battle: ", "opened" if why.is_empty() else why)
		await _shot("9_battle", 5.0)
	quit()
