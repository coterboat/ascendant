extends SceneTree
## 12-30 dens (DenRules): a den's card with its raids, the same with one ordered, and what a rival sees of it, on the real game screen. Staged: the land's
## numbers and owners are set by hand, never a game as played. Windowed only.
##   $GODOT --path . --resolution 1600x900 -s res://tools/shots/den_shots.gd -- --out=DIR [--faction=beasts]
const THREE := ["kingdom", "beasts", "candlewake"]

var out := ""
var me := "beasts"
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
	RenderingServer.render_loop_enabled = false  # nothing is drawn while the camera settles: a software renderer is slow
	await create_timer(2.5).timeout
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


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
		"independents": true, "fog": true, "land_win": true, "officers": true, "led_march": true, "livelihoods": "on", "builds": {}})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	var s: GameState = game.session._state
	var i := 0
	for p in s.provinces:
		if p.is_capital:
			continue
		var by: Array = p.neighbors.map(func(id): return s.find_province(id)).filter(func(n): return n.is_capital and not n.owner.is_empty())
		if not by.is_empty() and p.owner.is_empty():
			p.owner = by[0].owner
			s.armies = s.armies.filter(func(a): return a.location != p.id)
		p.prosperity = [3, 4, 2, 4, 5, 2][i % 6]
		i += 1
	var den: Province = null
	for p in s.provinces:  # the Clans' land with the most rival or free land beside it
		if p.owner == "beasts" and not p.is_capital and (den == null or _open(s, p).size() > _open(s, den).size()):
			den = p
	den.prosperity = 1
	den.den = 1
	for id in den.neighbors:  # a full den behind it, and one the Crown only glimpses or can't see
		var q := s.find_province(id)
		if q.owner == "beasts" and not q.is_capital:
			q.prosperity = 1
			q.den = 4
	_open(s, den)[0].owner = "kingdom"
	s.armies = s.armies.filter(func(a): return a.location != den.id and a.location != _open(s, den)[0].id)
	s.current_turn = 12
	game.session._fog_cache.clear()
	game.map.set_state(game.session.state_for(me), me)
	game.map.select_province(den.id)
	await _shot("den_%s" % me)
	if me == "beasts":
		game.map.toggle_raid(den.id, _open(s, den)[0].id)
		await _shot("den_raiding")
	quit()


func _open(s: GameState, p: Province) -> Array:
	return p.neighbors.map(func(id): return s.find_province(id)).filter(func(n): return n.owner != p.owner and n.fort_level == 0)
