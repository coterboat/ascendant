extends SceneTree
## 12-31 (docs/design-notes/candlewake-economy-1230.md): the wax economy on the real screens, on a staged position (never the game's own). Dev tool only.
##   xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/shots/wax_shots.gd -- --out=DIR
const WAKE := "candlewake"
const CROWN := "kingdom"
const LAND := "wildmoor"
const FIELD := "deepwood"

var out := ""
var game: GameScreen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run()


func _put(s: GameState, owner: String, at: String, types: Array, flame: int = 2) -> Army:
	var a := Army.new()
	a.id = s.new_army_id(owner)
	a.owner = owner
	a.location = at
	for t in types:
		a.units.append(Unit.new(TurnResolver.recruitable_type(s.find_faction(owner), String(t)), owner))
	if WickRules.carries_flame(a):
		a.flame = flame
	s.armies.append(a)
	return a


func _snap(name: String) -> void:
	RenderingServer.render_loop_enabled = false  # nothing is drawn while the camera settles: a software renderer is slow
	await create_timer(2.5).timeout
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": [WAKE, CROWN], "seed": 7, "ai": {CROWN: "normal"}, "rulers": true, "sieges": true, "magic": true, "officers": true, "led_march": true, "harvest": "procession_wax",
		"builds": {WAKE: "the_long_procession", CROWN: "warrior_king"}})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	var s: GameState = game.session.state_for(WAKE).deep_copy()
	var home := s.find_faction(WAKE).capital
	for pid in [LAND, FIELD]:
		s.armies.assign(s.armies.filter(func(a): return a.location != pid))
		s.find_province(pid).owner = WAKE
		s.marks[pid] = {"mark": {"faction": WAKE, "since_turn": MarkRules.end_clock(s) - 8}}
	s.find_faction(WAKE).gold = 162
	s.candle = 2
	s.dead[FIELD] = {"count": 14, "until": MarkRules.end_clock(s) + 2}
	var bearer := _put(s, WAKE, FIELD, ["wickwardens", "wickwardens", "wickwardens", "gleaners", "gleaners", "hundred_wick"], 3)
	bearer.bodies = 7
	bearer.hauling = true
	s.find_province(LAND).pillar = {"by": WAKE, "left": 0}
	for a in s.armies:
		if a.owner == WAKE and a.ruler != null:
			a.location = home
	WaxWords.show_for(true, root)
	game.map.set_state(s, WAKE)
	game.map.select_province(home)
	await _snap("capital")
	game.map.select_province(LAND)
	await _snap("pillar")
	game.map.select_province(FIELD)
	await _snap("field")
	game.map.select_army(bearer.id)
	await _snap("bearer")
	var c := s.deep_copy()
	var near: String = c.find_province(FIELD).neighbors.filter(func(n): return c.find_province(n).owner != WAKE)[0]
	c.find_province(near).owner = CROWN
	WaxWords.show_for(false, root)
	c.find_faction(CROWN).gold = 80
	game.map.set_state(c, CROWN)
	game.map.select_province(FIELD)
	await _snap("rival")
	quit()
