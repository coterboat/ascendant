extends SceneTree
## 12-31: does the board's ground keep its colour? Measures Goldacre (plains, Highnoon, turn 1, a game without fog) on the real game screen:
##   as it is; with a fog game's sight on it, in clear sight; and with the sun's shadows off, when the renderer lights it in one pass.
## All three must be the same colour. Prints the graphics card, so a software renderer and a real one can be compared. Windowed only.
##   $GODOT --path . --resolution 800x450 -s res://tools/shots/ground_light_check.gd [-- --out=DIR]
const PATCH := Rect2(1150, 285, 30, 14)  ## open Goldacre grass at the opening camera, of a 1600 x 900 picture
const NEAR := 4  ## how far apart two readings may be, of 255
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = "user://ground_light_check.cfg"  # the player's own settings are never touched
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	_run()


func _measure(label: String) -> Array:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false  # nothing is drawn in between: a software renderer is slow
	var f := img.get_width() / 1600.0
	var ch := [[], [], []]
	for y in range(int(PATCH.position.y * f), int(PATCH.end.y * f)):
		for x in range(int(PATCH.position.x * f), int(PATCH.end.x * f)):
			var c := img.get_pixel(x, y)
			ch[0].append(c.r8)
			ch[1].append(c.g8)
			ch[2].append(c.b8)
	var med := ch.map(func(v: Array): v.sort(); return v[v.size() / 2])
	print("%-22s %s" % [label, med])
	if not out.is_empty():
		img.save_png(out.path_join(label.replace(" ", "_") + ".png"))
	return med


func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	ChronicleSettings.default_auto_open = "never"
	var game: GameScreen = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": ["kingdom", "beasts"], "seed": 7, "map": "highnoon", "ai": {"beasts": "normal"}, "fog": false})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(2.5).timeout
	var wv = game.map.board.wv
	print("drawn by ", RenderingServer.get_video_adapter_name(), ", ", RenderingServer.get_current_rendering_method())
	var plain: Array = await _measure("no fog")
	var clear := {}
	for id in wv.terrain.ids:
		clear[id] = "clear"
	wv.set_vision(clear)
	var seen: Array = await _measure("fog, in clear sight")
	wv.clear_vision()
	wv.sun.shadow_enabled = false
	var one_pass: Array = await _measure("no shadows")
	var ok := true
	for other in [seen, one_pass]:
		for i in 3:
			ok = ok and absi(int(plain[i]) - int(other[i])) <= NEAR
	print("PASS: the ground keeps its colour" if ok else "FAIL: the ground's colour changes")
	quit(0 if ok else 1)
