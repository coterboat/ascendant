extends SceneTree
## 12-22 (docs/cloud-run-1222-commanders.md): hired commanders on the real screens. Staged positions, never a game as played.
##   xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/shots/commander_shots.gd -- --out=DIR [--faction=kingdom]
## Writes DIR/<n>_<name>.png: the recruit panel with the commanders to hire, the army card saying who leads, the capital after a
## hire with two led armies, and the Muster board with a merge of two led armies planned.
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
		"independents": true, "fog": true, "land_win": true, "officers": true, "builds": {}})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	var s: GameState = game.map.state
	var f := s.find_faction(me)
	f.gold = 120
	game.map.set_state(s, me)
	game.map.select_province(f.capital)
	await create_timer(0.5).timeout
	_press("RecruitButton")
	await _shot("1_recruit_%s" % me)
	# the army card: who leads
	var mine: Array = s.armies.filter(func(a): return a.owner == me and a.ruler == null)
	game.map.select_army(mine[0].id)
	await _shot("2_army_card_%s" % me)
	# hire the dear one, end the turn, and look at the capital again
	game.map.select_province(f.capital)
	await create_timer(0.5).timeout
	_press("RecruitButton")
	await create_timer(0.5).timeout
	_press("Hire_%s" % OfficerRules.kinds(f)[2].id)
	await _shot("3_hire_queued_%s" % me)
	quit()
