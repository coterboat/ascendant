extends SceneTree
## The Candlewake's pillar of wax on the board: standing at Wildmoor and rising at Deepwood, close to and from play height.
##   ... -s res://tools/shots/pillar_shots.gd -- --out=DIR [--models=res://a.glb,res://b.glb]   one set of pictures a model, each named for its file
## CPU: nothing is drawn between pictures (render_loop_enabled), so waits are in seconds, not frames.

const WAKE := "candlewake"
const CROWN := "kingdom"
const Models := preload("res://world3d/models.gd")
var out := "user://shots"
var models: Array = []
var game


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--models="):
			models = Array(a.trim_prefix("--models=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	RenderingServer.render_loop_enabled = false
	_run()


func _snap(name: String) -> void:
	await create_timer(1.5).timeout
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	RenderingServer.render_loop_enabled = false
	print("shot ", name)


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": [CROWN, WAKE], "seed": 7, "ai": {WAKE: "normal"}, "rulers": true, "sieges": true, "magic": true, "officers": true, "led_march": true,
		"harvest": "procession_wax"})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	var s: GameState = game.session._state
	for pid in ["wildmoor", "deepwood"]:
		s.armies.assign(s.armies.filter(func(a): return a.location != pid))
		s.find_province(pid).owner = WAKE
		s.marks[pid] = {"mark": {"faction": WAKE, "since_turn": MarkRules.end_clock(s) - 8}}
		s.find_province(pid).pillar = {"by": WAKE, "left": 0 if pid == "wildmoor" else 1}
	var board: Board3D = game.map.board
	if models.is_empty():
		models = [String(Models.building_row("wax_pillar").model)]
	for m in models:
		Models.table()["buildings"]["wax_pillar"].model = m
		board.wv.pillars_at = {"": {"left": -1}}
		for set_of in board.wv._pillar_sets.values():
			set_of.free()
		board.wv._pillar_sets.clear()
		board.wv._pillar_xfs.clear()
		game.session._fog_cache.clear()
		game.map.set_state(game.session.state_for(CROWN), CROWN)
		print("stands at ", board.wv.pillars_at.keys())
		var name := String(m).get_file().get_basename()
		for shot in [["near", 0.8, "wildmoor"], ["rising", 0.8, "deepwood"], ["play", 0.4, "wildmoor"]].slice(0, 3 if models.size() == 1 and not String(m).contains("tmp") else 1):
			board.zoom = shot[1]
			board.focus_on(shot[2], true)
			if board.wv.pillars_at.has(shot[2]):
				var o: Vector3 = board.wv.pillars_at[shot[2]].xf * (Models.building_model("wax_pillar").aabb as AABB).get_center()
				board.goal = board._framed_in(Vector2(o.x, o.z), board.zoom, Rect2(500, 110, 1050, 640))
				board._snap_rig()
			await _snap("%s_%s" % [name, shot[0]])
	quit()
